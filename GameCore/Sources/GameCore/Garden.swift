/// An old garden inside the mountain that has been waiting for daylight. The light falls in through a crack and goes straight on until
/// rock stops it. Bronze mirrors send it round corners, and a knock with the pickaxe turns one. Every seed that the light reaches grows for good,
/// and its roots push open the way to the next court.
/// It cannot go wrong: a mirror can always be turned back, nothing that has grown withers, and no way ever shuts.
extension SidePlace {
    /// Where the daylight comes in, always falling straight down.
    public var skylight: Cell? { Self.skylights[self]! }
    /// The mirrors, from the top row down.
    public var mirrors: [Cell] { Self.mirrors[self]! }
    /// The seeds, in the order in which the light can reach them.
    public var seeds: [Cell] { Self.seeds[self]! }
    /// Stone that light falls through but nobody else does.
    public var grates: [Cell] { Self.grates[self]! }
    /// What the roots of each seed push open. The last seed has nothing left to open.
    public func hatch(of seed: Int) -> [Cell] { Self.hatches[self]![seed] }

    private static let skylights = Dictionary(uniqueKeysWithValues: allCases.map { ($0, $0.cells(["U"]).first) })
    private static let mirrors = Dictionary(uniqueKeysWithValues: allCases.map { ($0, $0.cells(["/", "\\"])) })
    private static let grates = Dictionary(uniqueKeysWithValues: allCases.map { ($0, $0.cells(["="])) })
    private static let seeds = Dictionary(uniqueKeysWithValues: allCases.map { place in (place, "6789".flatMap { place.cells([$0]) }) })
    private static let hatches = Dictionary(uniqueKeysWithValues: allCases.map { place in (place, "xyz_".map { place.cells([$0]) }) })

    /// True for a mirror that leans like a backslash as long as nobody has turned it.
    fileprivate func leansBack(_ mirror: Int) -> Bool {
        let cell = mirrors[mirror]
        return room.mark(at: Cell(cell.x - corner.x, cell.y - corner.y)) == "\\"
    }
}

/// What is over in a moment, so it is never saved: seconds that the light has rested on each seed, and when a mirror last turned and a seed grew.
public struct Daylight: Codable, Sendable, Equatable {
    var warmth: [Int: Double] = [:], turnedAt: [Int: Double] = [:], grewAt: [Int: Double] = [:]
}

extension KeyedDecodingContainer {
    func decode(_: Daylight.Type, forKey key: Key) throws -> Daylight { Daylight() }
}
extension KeyedEncodingContainer {
    mutating func encode(_: Daylight, forKey key: Key) throws {}
}

extension Game {
    /// How long light has to rest on a seed, in seconds, and how near she has to be to knock a mirror round, in tiles.
    static let sprouting = 0.7, mirrorReach = 1.35

    /// True for a mirror that leans like a backslash: light from above leaves it to the right. The others send it to the left.
    public func leansBack(_ mirror: Int, in place: SidePlace) -> Bool {
        place.leansBack(mirror) != promises.turned[place, default: []].contains(mirror)
    }

    /// 1 for a mirror that leans like a backslash and -1 for one that leans the other way, and between them while it swings round.
    public func lean(of mirror: Int, in place: SidePlace) -> Double {
        let end = leansBack(mirror, in: place) ? 1.0 : -1
        guard let start = daylight.turnedAt[mirror], time - start < 0.4 else { return end }
        let left = 1 - max(0, time - start) / 0.4
        return end * (1 - 2 * left * left * left)
    }

    /// From 0 for a seed that sleeps to 1 for one that has grown, a little more just before it is done.
    public func growth(of seed: Int, in place: SidePlace) -> Double {
        guard hasGrown(seed, in: place) else { return 0 }
        guard let start = daylight.grewAt[seed], time - start < 1.2 else { return 1 }
        let done = max(0, time - start) / 1.2 - 1
        return 1 + 2.4 * done * done * done + 1.4 * done * done
    }

    public func hasGrown(_ seed: Int, in place: SidePlace) -> Bool { promises.grown[place, default: []].contains(seed) }

    /// The corners of the light's way, from the crack where it comes in to the rock that stops it, in the middle of their tiles.
    public func lightPath(in place: SidePlace) -> [Cell] { lightWay(in: place).corners }

    private func lightWay(in place: SidePlace) -> (corners: [Cell], tiles: [Cell]) {
        guard var cell = place.skylight else { return ([], []) }
        var (dx, dy) = (0, 1), corners = [cell], tiles = [cell]
        // Each mirror can be met twice at the most, once on each side, so this always ends.
        for _ in 0..<400 {
            let next = Cell(cell.x + dx, cell.y + dy)
            guard !world.isSolid(next.x, next.y) || place.grates.contains(next) else { break }
            cell = next
            tiles.append(cell)
            if let mirror = place.mirrors.firstIndex(of: cell) {
                (dx, dy) = leansBack(mirror, in: place) ? (dy, dx) : (-dy, -dx)
                corners.append(cell)
            }
        }
        if corners.last != cell { corners.append(cell) }
        return (corners, tiles)
    }

    /// The mirror that a knock would turn, or nil when none is near enough.
    public var nearMirror: Int? {
        guard let place = sidePlace, !place.mirrors.isEmpty else { return nil }
        let p = player.position
        func gap(_ cell: Cell) -> Double { abs(p.x - Double(cell.x) - 0.5) }
        return place.mirrors.indices.filter { gap(place.mirrors[$0]) < Self.mirrorReach && abs(p.y - Double(place.mirrors[$0].y + 1)) < 0.9 }
            .min { gap(place.mirrors[$0]) < gap(place.mirrors[$1]) }
    }

    /// One press, one turn, so that holding the button does not spin it.
    mutating func turnMirror(_ input: Input, _ events: inout [Event]) {
        guard input.swing, !swing.wasHeld, let place = sidePlace, let mirror = nearMirror else { return }
        promises.turned[place, default: []].formSymmetricDifference([mirror])
        daylight.turnedAt[mirror] = time
        events.append(.turned(place.mirrors[mirror]))
    }

    /// Lets seeds grow in the light. Whoever stands in it leaves with a full lamp.
    mutating func shineDaylight(_ dt: Double, _ events: inout [Event]) {
        guard let place = sidePlace, place.skylight != nil else { return }
        // Nothing here changes faster than somebody can see.
        guard Int(time * 20) != Int((time - dt) * 20) else { return }
        let tiles = lightWay(in: place).tiles, chest = player.chest
        if tiles.contains(Cell(Int(chest.x.rounded(.down)), Int(chest.y.rounded(.down)))) { player.lampLeft = max(player.lampLeft, progress.lampSeconds) }
        for (index, seed) in place.seeds.enumerated() where !hasGrown(index, in: place) {
            guard tiles.contains(seed) else { daylight.warmth[index] = nil; continue }
            daylight.warmth[index, default: 0] += 0.05
            guard daylight.warmth[index]! >= Self.sprouting else { continue }
            daylight.warmth[index] = nil
            promises.grown[place, default: []].insert(index)
            daylight.grewAt[index] = time
            openHatches()
            events.append(.bloomed(seed, left: place.seeds.count - promises.grown[place]!.count))
            if isAwake(place) { events.append(.gateOpened(place)) }
        }
    }

    /// Also for a loaded game, whose places may just have been built again.
    mutating func openHatches() {
        for (place, seeds) in promises.grown {
            for cell in seeds.flatMap(place.hatch) { world[cell.x, cell.y] = Tile(.air) }
        }
    }
}
