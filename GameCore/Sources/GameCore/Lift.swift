/// Places the lift can stop. Each opens once the player has reached it on foot.
public enum LiftStop: Int, Codable, Sendable, CaseIterable, Hashable {
    case village, fireAndIce, roseCity, redEarth, edgeOfTheSea, seam

    /// The stop at the top of a layer. The first layer starts at the village.
    public init(_ layer: Layer) { self = Self(rawValue: layer.rawValue)! }

    /// Highest row that belongs to this stop.
    var row: Int { rawValue * Layer.rows }

    /// Row the player's feet rest on.
    public var floor: Int {
        switch self {
        case .village: 0
        case .fireAndIce, .roseCity, .redEarth, .edgeOfTheSea: row + 2
        case .seam: row + World.seamHeight
        }
    }
}

extension Game {
    /// The stop the player is standing at, if any.
    public var liftStop: LiftStop? {
        if isAtSurface { return .village }
        guard player.grounded else { return nil }
        return LiftStop.allCases.dropFirst().first { stop in
            abs(player.position.y - Double(stop.floor)) < 0.01 && World.landing.contains(Int(player.position.x))
        }
    }

    /// Where the lift can go from here. The Seam always offers the way home, even before the lift is mended.
    public var liftDestinations: [LiftStop] {
        guard let here = liftStop else { return [] }
        guard progress.repairs.contains(.lift) else { return here == .seam ? [.village] : [] }
        return LiftStop.allCases.filter { $0 != here && progress.reached.contains($0) }
    }

    @discardableResult
    public mutating func rideLift(to stop: LiftStop) -> Bool {
        guard liftDestinations.contains(stop) else { return false }
        player.velocity = .zero
        player.line = nil
        if stop == .village {
            player.position = villageSpot
        } else {
            player.position = Vec2(Double(World.landing.lowerBound) + 1.5, Double(stop.floor))
        }
        player.grounded = true
        return true
    }

    /// The nearest place to the middle of the village that has not been dug away.
    var villageSpot: Vec2 {
        let middle = world.width / 2
        let column = (0..<world.width).filter { world.isSolid($0, 0) }.min { abs($0 - middle) < abs($1 - middle) }
        return Vec2(Double(column ?? middle) + 0.5, 0)
    }

    mutating func noticeArrival(_ events: inout [Event]) {
        for stop in LiftStop.allCases
        where player.position.y > Double(stop.row) + 0.5 && !progress.reached.contains(stop) {
            progress.reached.insert(stop)
            events.append(.reached(stop))
        }
    }
}

extension World {
    /// Columns the lift stops in.
    public static let landing = 1..<4
    /// Columns under the village shrine, which cannot be dug, so the village always has ground to stand on.
    static let shrineGround = 9..<11
    /// Open rows in the Seam, the hall below the last layer.
    public static let seamHeight = 8

    /// Small rooms that cannot be dug away, with a soft wall leading out.
    mutating func carveLandings() {
        for stop in Layer.allCases.dropFirst().map(LiftStop.init) {
            for x in Self.landing {
                self[x, stop.row - 1] = Tile(.bedrock)
                self[x, stop.row] = Tile(.air)
                self[x, stop.row + 1] = Tile(.air)
                self[x, stop.floor] = Tile(.bedrock)
            }
            for y in stop.row..<stop.floor { self[Self.landing.upperBound, y] = Tile(.clay) }
        }
    }
}
