import Foundation
import GameCore

/// The nine skies of Assets/World/skies.json. The names are also used for sounds.
public enum SkyName: String, Sendable, ByCase { case evening, dawn, day, dusk, night, rain, snow, blossom, autumn }

/// The colours of the sky and what they do to the village. Must match `SkyInks` in Print.h.
public struct SkyInks: Sendable, Equatable {
    /// Eight inks of the sky, each with its height from 0 at the top to 1 at the ground. Then the light on the street with how
    /// bright lit paper is, the light on far things, and the haze over them with how much of it there is.
    public private(set) var values: [SIMD4<Float>]

    /// What the village was drawn in, and what it looks like when no other sky is known.
    public static let evening = SkyInks(
        stops: [(0, "234a70"), (0.07, "3c6484"), (0.24, "a9b2a0"), (0.36, "dccda2"), (0.55, "d6c79e"), (0.74, "9ba59c"), (0.90, "5f7a88"), (1, "5f7a88")],
        light: "ffffff", far: "ffffff", lamps: 1, haze: ("dccda2", 0))

    init(stops: [(Float, String)], light: String, far: String, lamps: Float, haze: (String, Float)) {
        precondition((2...8).contains(stops.count))
        var sky = stops.map { Self.ink($1, $0) }
        // More stops inside the widest gap change nothing that can be seen, and give every sky the same number.
        while sky.count < 8 {
            let widest = (1..<sky.count).max { sky[$0].w - sky[$0 - 1].w < sky[$1].w - sky[$1 - 1].w }!
            sky.insert((sky[widest] + sky[widest - 1]) / 2, at: widest)
        }
        values = sky + [Self.ink(light, lamps), Self.ink(far, 0), Self.ink(haze.0, haze.1)]
    }

    private static func ink(_ hex: String, _ last: Float) -> SIMD4<Float> {
        let value = UInt32(hex, radix: 16)!
        return SIMD4(Float(value >> 16 & 255) / 255, Float(value >> 8 & 255) / 255, Float(value & 255) / 255, last)
    }

    /// The same sky while lightning brightens it. Only the sky itself, not the light on the street.
    func lit(_ share: Float) -> SkyInks {
        var inks = self
        for index in 0..<8 {
            let ink = values[index]
            inks.values[index] = SIMD4(ink.x + (0.96 - ink.x) * share, ink.y + (0.94 - ink.y) * share, ink.z + (0.86 - ink.z) * share, ink.w)
        }
        return inks
    }

    /// The same sky with one ink over it, and over the far things in front of it by another amount.
    /// Cheaper than drawing two sheets over the whole screen, and the same picture.
    public func covered(_ ink: SIMD3<Float>, sky: Float, far: Float) -> SkyInks {
        var inks = self
        let all = 1 - (1 - sky) * (1 - far)
        for index in 0..<8 { inks.values[index] += (SIMD4(ink, values[index].w) - values[index]) * all }
        inks.values[10] = SIMD4(ink, far)
        return inks
    }

    func mixed(with other: SkyInks, _ share: Float) -> SkyInks {
        var inks = self
        for index in values.indices { inks.values[index] += (other.values[index] - values[index]) * share }
        return inks
    }
}

/// What falls from a sky. Speeds are in tiles a second.
public struct Falling: Sendable, Decodable {
    public let parts: [String], right, down: Float
    /// How many there are on a screen eight tiles wide and six high.
    public let count: Int
    /// Degrees that it leans, how far it swings from side to side, and how much it turns.
    public let lean, sway: Float?, turns: Float
}

/// Everything in Assets/World/skies.json.
public struct Skies: Sendable, Decodable {
    public let inks: [SkyName: SkyInks], falling: [SkyName: Falling]

    /// Only the evening, for scenes that need no other.
    public init() { (inks, falling) = ([.evening: .evening], [:]) }

    private struct Entry: Decodable {
        struct Pair: Decodable {
            let height: Float, ink: String
            init(from decoder: any Decoder) throws {
                var list = try decoder.unkeyedContainer()
                (height, ink) = (try list.decode(Float.self), try list.decode(String.self))
            }
        }
        struct Haze: Decodable {
            let ink: String, amount: Float
            init(from decoder: any Decoder) throws {
                var list = try decoder.unkeyedContainer()
                (ink, amount) = (try list.decode(String.self), try list.decode(Float.self))
            }
        }
        let sky: [Pair], light, far: String, lamps: Float, haze: Haze
    }
    private enum Keys: String, CodingKey { case skies, falling }

    public init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: Keys.self)
        func named<Value>(_ list: [String: Value]) -> [SkyName: Value] {
            Dictionary(uniqueKeysWithValues: list.compactMap { name, value in SkyName(rawValue: name).map { ($0, value) } })
        }
        inks = named(try box.decode([String: Entry].self, forKey: .skies)).mapValues {
            SkyInks(stops: $0.sky.map { ($0.height, $0.ink) }, light: $0.light, far: $0.far, lamps: $0.lamps, haze: ($0.haze.ink, $0.haze.amount))
        }
        falling = named(try box.decode([String: Falling].self, forKey: .falling))
    }
}

/// The hour, the weather and the season that the village is in.
public struct SkyState: Sendable, Equatable {
    public enum Trees: Sendable { case pine, cherry, maple }

    /// Dawn, day, evening, dusk or night.
    public var hour: SkyName
    /// Rain, snow, blossom or autumn leaves.
    public var weather: SkyName?
    public var trees = Trees.pine

    public init(hour: SkyName = .evening, weather: SkyName? = nil, trees: Trees = .pine) { (self.hour, self.weather, self.trees) = (hour, weather, trees) }

    /// The state that shows one of the nine skies.
    public init(_ name: SkyName) {
        self = switch name {
        case .evening, .dawn, .day, .dusk, .night: SkyState(hour: name)
        case .rain, .snow: SkyState(hour: .day, weather: name)
        case .blossom: SkyState(hour: .day, weather: name, trees: .cherry)
        case .autumn: SkyState(hour: .day, weather: name, trees: .maple)
        }
    }

    /// The sky outside her own window, as it might be. The same moment always gives the same sky. Weather lasts about three hours.
    public init(at date: Date, _ calendar: Calendar = .current) {
        let now = calendar.dateComponents([.month, .day, .hour, .minute], from: date)
        let (month, day) = (now.month ?? 1, now.day ?? 1), hour = Double(now.hour ?? 12) + Double(now.minute ?? 0) / 60
        let ofYear = Double(month - 1) * 30.4 + Double(day)
        // Days are longer in June than in December.
        let winter = cos(2 * .pi * (ofYear + 10) / 365), rise = 5.9 + 0.9 * winter, set = 18.2 - 1.2 * winter
        self.hour = switch hour {
        case (rise - 0.8)..<(rise + 1): .dawn
        case (rise + 1)..<(set - 1.6): .day
        case (set - 1.6)..<(set - 0.3): .evening
        case (set - 0.3)..<(set + 0.8): .dusk
        default: .night
        }
        trees = switch month * 100 + day {
        case 320...420: .cherry
        case 1020...1205: .maple
        default: .pine
        }
        let days = Int((calendar.startOfDay(for: date).timeIntervalSince1970 / 86400).rounded(.down)), roll = scatter(days, Int(hour / 3), 71)
        weather = switch month {
        case 12, 1, 2: trees == .pine && (month * 100 + day == 1224 || month * 100 + day == 1225 || roll < 0.45) ? .snow : nil
        case 6: roll < 0.35 ? .rain : nil
        default: roll < 0.16 ? .rain : nil
        }
        if weather == nil { weather = trees == .cherry ? .blossom : trees == .maple ? .autumn : nil }
    }

    private var isWet: Bool { weather == .rain || weather == .snow }

    /// Which of the nine skies this is most like. Blossom and leaves fall at all hours, but only change the light by day.
    public var name: SkyName { isWet || hour == .day ? weather ?? hour : hour }

    func inks(_ skies: Skies) -> SkyInks {
        let own = skies.inks[hour] ?? .evening
        guard let weather, let other = skies.inks[weather], name == weather else { return own }
        // Rain at night is still night.
        return hour == .day || hour == .evening ? other : own.mixed(with: other, 0.3)
    }

    /// Whether a part of the village that comes and goes with the sky is there.
    func shows(_ look: Look) -> Bool {
        switch look {
        case .always: true
        case .pine: trees == .pine
        case .cherry: trees == .cherry
        case .maple: trees == .maple
        case .snow: weather == .snow
        case .rain: weather == .rain
        case .stars: hour == .night && !isWet
        case .moon: (hour == .night || hour == .evening) && !isWet
        case .risingSun: hour == .dawn && !isWet
        case .highSun: hour == .day && !isWet
        case .settingSun: hour == .dusk && !isWet
        case .lamplit: hour == .dusk || hour == .night
        }
    }

    /// The sets that have to be loaded near the village for this sky.
    var sets: Set<SceneName> {
        var sets: Set<SceneName> = self == SkyState() ? [] : [.weather]
        if weather == .snow { sets.insert(.villageSnow) }
        return sets
    }
}

/// What belongs to only some skies.
enum Look: Int, ByCase, Sendable { case always, pine, cherry, maple, snow, rain, stars, moon, risingSun, highSun, settingSun, lamplit }

/// The sky as it is now, on its way from one state to the next.
struct SkyShow: Sendable {
    static let changingTime: Float = 24
    private var from = SkyState(), share: Float = 1
    private(set) var state = SkyState()

    mutating func change(to next: SkyState, atOnce: Bool) {
        guard next != state else {
            if atOnce { share = 1 }
            return
        }
        // Halfway through a change, the next one starts from whichever is nearer.
        if share > 0.5 { from = state }
        (state, share) = (next, atOnce ? 1 : 0)
    }

    mutating func update(_ elapsed: Float) { share = min(1, share + elapsed / Self.changingTime) }

    /// True once the sky is most of the way to its new state.
    var isSettled: Bool { share > 0.7 }

    private var eased: Float { share * share * (3 - 2 * share) }

    func inks(_ skies: Skies) -> SkyInks { share == 1 ? state.inks(skies) : from.inks(skies).mixed(with: state.inks(skies), eased) }

    /// From 0 to 1.
    func strength(_ look: Look) -> Float {
        let (old, new): (Float, Float) = (from.shows(look) ? 1 : 0, state.shows(look) ? 1 : 0)
        return old + (new - old) * eased
    }

    /// Everything that falls now, and how much of it.
    var falling: [(name: SkyName, share: Float)] {
        if share == 1 || from.weather == state.weather { return state.weather.map { [(name: $0, share: Float(1))] } ?? [] }
        return [(from.weather, 1 - eased), (state.weather, eased)].compactMap { name, share in name.map { (name: $0, share: share) } }
    }

    var sets: Set<SceneName> { share == 1 ? state.sets : from.sets.union(state.sets) }
}
