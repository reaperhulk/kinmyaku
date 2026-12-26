/// A high valley in the open air, where the wind does the climbing. It lifts whoever jumps into it and carries them over from ledge to ledge.
/// Two old vanes can be knocked round with the pickaxe, and each lets the wind blow one way or the other. Five kites hang in the trees up there.
/// It cannot go wrong: nobody is hurt by falling, the way back down is always open, and a vane can always be turned again.
public struct Wind: Sendable, Equatable {
    /// Where it blows, in tiles from the top left corner of the place.
    public let columns, rows: ClosedRange<Int>
    /// Where to, one step. Up is negative.
    public let way: Cell
    /// The vane that rules it, and whether that has to be turned for it to blow. Without one it always blows.
    var vane: Int?
    var needsTurn = false
    /// True for one that rests now and then.
    var breathes = false

    public var isRising: Bool { way.y < 0 }

    /// How fast it lifts and how far it carries, in tiles a second, and how slowly somebody sinks who is being carried.
    static let lift = 7.5, carry = 7.0, sink = 1.0
    /// How quickly it takes hold.
    static let grip = 130.0
    /// Seconds from one breath to the next, and how much of that it blows.
    static let breath = 5.0, blowing = 3.2

    func holds(_ x: Double, _ y: Double) -> Bool {
        x >= Double(columns.lowerBound) && x < Double(columns.upperBound + 1) && y >= Double(rows.lowerBound) && y < Double(rows.upperBound + 1)
    }

    /// From 0 to 1. A breath swells and dies down within half a second.
    func strength(at time: Double) -> Double {
        guard breathes else { return 1 }
        let beat = time.truncatingRemainder(dividingBy: Self.breath)
        return min(max(min(beat, Self.blowing - beat) * 2, 0), 1)
    }
}

extension SidePlace {
    public var winds: [Wind] {
        guard self == .windyPeak else { return [] }
        return Self.peakWinds
    }
    private static let peakWinds = [
        // From the meadow to the rock with the first vane.
        Wind(columns: 14...16, rows: 22...29, way: Cell(0, -1)),
        // Up to the ledge on the right, or across to the one on the left.
        Wind(columns: 26...28, rows: 14...29, way: Cell(0, -1), vane: 1),
        // The winds across start beside the one that lifts and stop a step before their ledge, and the lifting ones reach over them, so that neither ledge nor vane is ever out of reach.
        Wind(columns: 10...16, rows: 22...23, way: Cell(-1, 0), vane: 1, needsTurn: true),
        // Up to the nest on the right, or far across to the left.
        Wind(columns: 33...34, rows: 8...16, way: Cell(0, -1), vane: 0),
        Wind(columns: 15...28, rows: 14...17, way: Cell(-1, 0), vane: 0, needsTurn: true),
        // The last one breathes. She can stand in it and wait.
        Wind(columns: 11...13, rows: 7...17, way: Cell(0, -1), breathes: true),
    ]

    /// The vanes, from the top row down.
    public var vanes: [Cell] { Self.vanes[self]! }
    private static let vanes = Dictionary(uniqueKeysWithValues: allCases.map { ($0, $0.cells(["V"])) })
}

extension Game {
    public func isTurned(_ vane: Int, in place: SidePlace) -> Bool { promises.turned[place, default: []].contains(vane) }

    /// From 0 to 1, how strongly one of the winds blows now.
    public func strength(of wind: Wind, in place: SidePlace) -> Double {
        if let vane = wind.vane, isTurned(vane, in: place) != wind.needsTurn { return 0 }
        return wind.strength(at: time)
    }

    /// The wind that has hold of her, if any. On firm ground she stands in it as in any other wind.
    var windAround: Wind? {
        guard let place = sidePlace, !place.winds.isEmpty, !player.grounded, player.line == nil else { return nil }
        let x = player.position.x - Double(place.corner.x), y = player.position.y - Player.height / 2 - Double(place.corner.y)
        let here = place.winds.filter { $0.holds(x, y) && strength(of: $0, in: place) > 0.5 }
        // Where two of them cross, the one that lifts is stronger.
        return here.first(where: \.isRising) ?? here.first
    }

    /// Lifts or carries her. Whoever pulls the stick down sinks through it.
    mutating func rideWind(_ input: Input, _ dt: Double) {
        let wind = windAround, isLifted = wind?.isRising == true && input.move.y <= 0.5
        if let wind {
            if isLifted {
                player.velocity.y = max(player.velocity.y - Wind.grip * dt, min(player.velocity.y, -Wind.lift))
            } else if input.move.y <= 0.5 {
                player.velocity.y = min(player.velocity.y, max(Wind.sink, player.velocity.y - Wind.grip * dt))
            }
            if !wind.isRising { windPush = Double(wind.way.x) * Wind.carry }
        }
        if wind == nil || wind!.isRising { windPush = 0 }
    }

    /// The vane that a knock would turn, or nil when none is near enough.
    public var nearVane: Int? {
        guard let place = sidePlace else { return nil }
        let p = player.position
        return place.vanes.firstIndex { abs(p.x - Double($0.x) - 0.5) < Self.mirrorReach && abs(p.y - Double($0.y + 1)) < 0.9 }
    }

    /// One press, one turn.
    mutating func turnVane(_ input: Input, _ events: inout [Event]) {
        guard input.swing, !swing.wasHeld, let place = sidePlace, let vane = nearVane else { return }
        promises.turned[place, default: []].formSymmetricDifference([vane])
        daylight.turnedAt[vane] = time
        events.append(.turned(place.vanes[vane]))
    }

    /// Seconds since a kite came loose, or very long for one that has been up for a while.
    public func sinceFreed(_ kite: Int) -> Double { daylight.freedAt[kite].map { max(0, time - $0) } ?? 99 }

    /// 1 for a vane that points up and -1 for one that points to the side, and between them while it swings round.
    public func lean(ofVane vane: Int, in place: SidePlace) -> Double {
        let end = isTurned(vane, in: place) ? -1.0 : 1
        guard let start = daylight.turnedAt[vane], time - start < 0.5 else { return end }
        let left = 1 - max(0, time - start) / 0.5
        return end * (1 - 2 * left * left * left)
    }
}

/// What is over in a moment, so it is never saved.
struct Gust: Codable, Sendable, Equatable { var push = 0.0 }

extension KeyedDecodingContainer {
    func decode(_: Gust.Type, forKey key: Key) throws -> Gust { Gust() }
}
extension KeyedEncodingContainer {
    mutating func encode(_: Gust, forKey key: Key) throws {}
}
