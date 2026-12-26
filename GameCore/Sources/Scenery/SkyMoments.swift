import GameCore

/// The short moments of the sky over the village: lightning while it rains, a falling star on a clear night, and a rainbow when the rain is over.
struct SkyMoments: Sendable {
    enum Kind: Sendable, CaseIterable { case bolt, farBolt, star, rainbow }

    struct Moment: Sendable {
        let kind: Kind
        /// Tiles from the middle of the screen, and up from the street.
        let place: SIMD2<Float>
        let flip: Bool
        var age: Float = 0
    }

    private(set) var now: Moment?
    /// Seconds until the next one may come.
    private var wait = Float.random(in: 8...20)
    private var owesRainbow = false
    private var thunder: (left: Float, cue: SceneSounds.Cue)?
    /// What has to be heard, until the app takes it.
    var cues: [SceneSounds.Cue] = []

    static func life(_ kind: Kind) -> Float {
        switch kind {
        case .bolt, .farBolt: 0.6
        case .star: 1.2
        case .rainbow: 75
        }
    }

    private static func scale(_ kind: Kind) -> Float {
        switch kind { case .bolt: 1.15; case .farBolt: 0.55; case .star: 0.9; case .rainbow: 1.25 }
    }

    var needsWeather: Bool { owesRainbow || now != nil }

    /// Call when the sky starts to change where she could see it.
    mutating func change(from old: SkyState, to new: SkyState) {
        owesRainbow = old.weather == .rain && Self.canHaveRainbow(new)
    }

    /// Call when another sky is there at once. Nothing of the old one stays, not even thunder that is still on its way.
    mutating func clear() { (now, owesRainbow, thunder, cues) = (nil, false, nil, []) }

    private static func canHaveRainbow(_ sky: SkyState) -> Bool {
        sky.weather != .rain && sky.weather != .snow && [.dawn, .day, .evening].contains(sky.hour)
    }

    /// Picks one of some places, each with the points that should be seen when something happens there.
    typealias Chooser = ([(place: SIMD2<Float>, points: [SIMD2<Float>])]) -> SIMD2<Float>

    /// `isSeen` is false while she is below. A rainbow waits until she comes up, and so does the rest.
    mutating func update(_ sky: SkyState, isSettled: Bool, isSeen: Bool, elapsed: Float, choose: Chooser) {
        if owesRainbow, !Self.canHaveRainbow(sky) { owesRainbow = false }
        if var moment = now {
            moment.age += elapsed
            now = moment.age < Self.life(moment.kind) ? moment : nil
        }
        if var next = thunder {
            next.left -= elapsed
            thunder = next.left > 0 ? next : nil
            if next.left <= 0, isSeen { cues.append(next.cue) }
        }
        guard isSeen, isSettled, now == nil else { return }
        if owesRainbow {
            owesRainbow = false
            start(.rainbow, choose)
        }
        let isRaining = sky.weather == .rain, isStarry = sky.hour == .night && sky.weather != .rain && sky.weather != .snow
        guard now == nil, isRaining || isStarry else { return }
        wait -= elapsed
        guard wait <= 0 else { return }
        wait = isRaining ? .random(in: 14...40) : .random(in: 25...70)
        start(isRaining ? (Int.random(in: 0..<3) == 0 ? .bolt : .farBolt) : .star, choose)
    }

    mutating func start(_ kind: Kind, _ choose: Chooser) {
        let flip = kind != .rainbow && Bool.random()
        let place: SIMD2<Float> = switch kind {
        case .bolt, .farBolt:
            // All across the screen, in no order, so that places that are equally open are equally likely.
            choose((0..<24).shuffled().map { slot in
                let place = SIMD2<Float>(-3.4 + 6.8 * (Float(slot) + .random(in: 0...1)) / 24, kind == .bolt ? -4.1 : -4.3)
                // Down the middle of it, from its top to its lower end.
                return (place, [-1.1, -0.7, -0.3, 0.1, 0.5, 0.9].map { place + SIMD2(0, $0 * Self.scale(kind)) })
            })
        case .star: SIMD2(.random(in: -2.4...2.4), .random(in: -6.2 ... -4.6))
        case .rainbow: SIMD2(-0.5, -1.5)
        }
        now = Moment(kind: kind, place: place, flip: flip)
        let side = min(max(place.x / 4, -0.6), 0.6)
        // The farther the lightning, the later the thunder.
        switch kind {
        case .bolt: thunder = (0.5, .init(name: "thunder_near_\(Int.random(in: 1...2))", volume: 0.8, side: side))
        case .farBolt: thunder = (.random(in: 2...3), .init(name: "thunder_far_\(Int.random(in: 1...3))", volume: 0.8, side: side))
        case .star: cues.append(.init(name: "falling_star", volume: 0.8, side: side))
        case .rainbow: cues.append(.init(name: "rainbow", volume: 0.8, side: 0))
        }
    }

    static let files: Set<String> = Set(["falling_star", "rainbow"] + (1...2).map { "thunder_near_\($0)" } + (1...3).map { "thunder_far_\($0)" })

    /// How much the sky brightens while lightning strikes, from 0 to 1. It swells and fades once, and never flickers.
    var flash: Float {
        guard let now, now.kind == .bolt || now.kind == .farBolt else { return 0 }
        return (now.kind == .bolt ? 0.22 : 0.1) * Self.fade(now.age, 0.05, Self.life(now.kind), 0.45)
    }

    /// Up in `rise` seconds, down in the last `fall` seconds of `life`.
    private static func fade(_ age: Float, _ rise: Float, _ life: Float, _ fall: Float) -> Float { max(0, min(1, age / rise, (life - age) / fall)) }

    /// Behind everything else over the village.
    func add(to picture: inout Scenery.Picture, _ sheet: PartSheet, _ view: View) {
        guard let now else { return }
        let name = switch now.kind { case .bolt, .farBolt: "lightning"; case .star: "falling_star"; case .rainbow: "rainbow" }
        guard let part = sheet.parts[name] else { return }
        var place = SIMD2(view.camera.x + now.place.x, now.place.y), opacity: Float
        switch now.kind {
        case .bolt, .farBolt:
            opacity = Self.fade(now.age, 0.03, Self.life(now.kind), 0.4)
        case .star:
            // Along its own tail.
            place += SIMD2(now.flip ? -1 : 1, 0.4) * 4.2 * now.age
            opacity = Self.fade(now.age, 0.2, Self.life(.star), 0.6)
        case .rainbow:
            opacity = 0.85 * Self.fade(now.age, 6, Self.life(.rainbow), 22)
        }
        picture.batch(.weather) { list in
            var instance = PartInstance(part, sheet, at: place, scale: Self.scale(now.kind))
            if now.flip { (instance.axes.x, instance.axes.y) = (-instance.axes.x, -instance.axes.y) }
            instance.flags |= PartInstance.sky | PartInstance.heavenly
            instance.opacity = opacity
            list.append(instance)
        }
    }
}
