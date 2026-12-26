/// Places the lift can stop, from the top down. Each opens once the player has been as deep on foot.
/// Saves hold the numbers, so they stay as they are.
public enum LiftStop: Int, Codable, Sendable, CaseIterable, Hashable {
    case village = 0, cedarHalf = 6, fireAndIce = 1, iceHalf = 7, roseCity = 2, roseHalf = 8
    case redEarth = 3, redHalf = 9, edgeOfTheSea = 4, seaHalf = 10, seam = 5

    /// The stop at the top of a layer. The first layer starts at the village.
    public init(_ layer: Layer) { self = Self(rawValue: layer.rawValue)! }
    /// The stop halfway down a layer.
    public init(halfway layer: Layer) { self = Self(rawValue: layer.rawValue + 6)! }

    public var isHalfway: Bool { rawValue > 5 }
    /// Where it is, or nil below the last layer.
    public var layer: Layer? { Layer(rawValue: isHalfway ? rawValue - 6 : rawValue) }

    /// Highest row that belongs to this stop. The ones halfway lie between the rows of Finn's room and those of the vaults.
    public var row: Int { isHalfway ? (rawValue - 6) * Layer.rows + 28 : rawValue * Layer.rows }

    /// Row the player's feet rest on.
    public var floor: Int {
        switch self {
        case .village: 0
        case .seam: row + World.seamHeight
        default: row + 2
        }
    }
}

extension Game {
    /// The stop the player is standing at, if any.
    public var liftStop: LiftStop? {
        if isAtSurface { return .village }
        guard player.grounded else { return nil }
        return LiftStop.allCases.dropFirst().first { stop in
            abs(player.position.y - Double(stop.floor)) < 0.01 && World.landing.contains(Int(player.position.x)) && world.hasLanding(stop)
        }
    }

    /// Where the lift can go from here. The Seam always offers the way home, even before the lift is mended.
    public var liftDestinations: [LiftStop] {
        guard let here = liftStop else { return [] }
        guard progress.repairs.contains(.lift) else { return here == .seam ? [.village] : [] }
        return LiftStop.allCases.filter { $0 != here && progress.reached.contains($0) && world.hasLanding($0) }
    }

    @discardableResult
    public mutating func rideLift(to stop: LiftStop) -> Bool {
        guard liftDestinations.contains(stop) else { return false }
        player.velocity = .zero
        player.line = nil
        if stop == .village {
            player.position = world.hasStreet ? Vec2(World.liftHouse, 0) : villageSpot
        } else {
            player.position = Vec2(Double(World.landing.lowerBound) + 1.5, Double(stop.floor))
        }
        player.grounded = true
        return true
    }

    /// In front of the shrine, between the shop and the way down. In a world made by hand, the nearest firm ground to its middle.
    public var villageSpot: Vec2 {
        let middle = world.hasStreet ? World.shrineGround.upperBound - 1 : world.width / 2
        let column = (0..<world.width).filter { world.isSolid($0, 0) }.min { abs($0 - middle) < abs($1 - middle) }
        return Vec2(Double(column ?? middle) + 0.5, 0)
    }

    mutating func noticeArrival(_ events: inout [Event]) {
        for stop in LiftStop.allCases
        where sidePlace == nil && player.position.y > Double(stop.row) + 0.5 && !progress.reached.contains(stop) && world.hasLanding(stop) {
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
        for layer in Layer.allCases {
            if layer != .cedarRoots { carveLanding(LiftStop(layer)) }
            if plan >= 4 { carveLanding(LiftStop(halfway: layer)) }
        }
    }

    /// For a mountain from before there were stops halfway. Where a hand-made room is in the way, that stop is left out.
    mutating func addHalfwayLandings() {
        for stop in Layer.allCases.map(LiftStop.init(halfway:)) where !hasLanding(stop) {
            let cells = (stop.row - 1...stop.floor).flatMap { y in (Self.landing.lowerBound...Self.landing.upperBound).map { Cell($0, y) } }
            guard cells.allSatisfy({ cell in
                !isInRoom(cell.x, cell.y, margin: 1) && self[cell.x, cell.y].material != .seal && !hidden.contains { $0.cell == cell }
                    && !stashes.contains { $0.cell == cell } && !vents.contains { $0.cell == cell }
            }) else { continue }
            for cell in cells { pushWater(outOf: cell) }
            carveLanding(stop)
        }
    }

    /// True for the village, the Seam, and wherever there is a floor for the lift to stop at.
    public func hasLanding(_ stop: LiftStop) -> Bool {
        stop == .village || stop == .seam || !hasStreet || Self.landing.allSatisfy {
            self[$0, stop.floor].material == .bedrock && self[$0, stop.row - 1].material == .bedrock && !isSolid($0, stop.row) && !isSolid($0, stop.row + 1)
        }
    }

    private mutating func carveLanding(_ stop: LiftStop) {
        for x in Self.landing {
            self[x, stop.row - 1] = Tile(.bedrock)
            self[x, stop.row] = Tile(.air)
            self[x, stop.row + 1] = Tile(.air)
            self[x, stop.floor] = Tile(.bedrock)
        }
        for y in stop.row..<stop.floor { self[Self.landing.upperBound, y] = Tile(.clay) }
    }
}
