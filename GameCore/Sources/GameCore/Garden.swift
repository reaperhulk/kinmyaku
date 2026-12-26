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
    func leansBack(_ mirror: Int) -> Bool {
        let cell = mirrors[mirror]
        return room.mark(at: Cell(cell.x - corner.x, cell.y - corner.y)) == "\\"
    }

    /// The light's way with these mirrors turned, as its corners and as all its tiles.
    fileprivate func lightWay(turned: Set<Int>, isSolid: (Cell) -> Bool) -> (corners: [Cell], tiles: [Cell]) {
        guard var cell = skylight else { return ([], []) }
        var (dx, dy) = (0, 1), corners = [cell], tiles = [cell]
        // Each mirror can be met twice at the most, once on each side, so this always ends.
        for _ in 0..<400 {
            let next = Cell(cell.x + dx, cell.y + dy)
            guard !isSolid(next) || grates.contains(next) else { break }
            cell = next
            tiles.append(cell)
            if let mirror = mirrors.firstIndex(of: cell) {
                (dx, dy) = leansBack(mirror) != turned.contains(mirror) ? (dy, dx) : (-dy, -dx)
                corners.append(cell)
            }
        }
        if corners.last != cell { corners.append(cell) }
        return (corners, tiles)
    }

    /// For each seed, every way to turn the mirrors above its hatch so that the light finds it, once the clay is gone.
    var answers: [[Set<Int>]] { Self.answers[self]! }

    private static let answers = Dictionary(uniqueKeysWithValues: allCases.map { place in (place, place.seeds.indices.map(place.solve)) })

    private func solve(_ seed: Int) -> [Set<Int>] {
        let floor = hatch(of: seed).first?.y ?? .max, near = mirrors.indices.filter { mirrors[$0].y < floor }
        let open = Set((0..<seed).flatMap(hatch))
        return (0..<(1 << near.count)).map { bits in Set(near.indices.filter { bits >> $0 & 1 == 1 }.map { near[$0] }) }.filter { turned in
            lightWay(turned: turned) { cell in
                let mark = room.mark(at: Cell(cell.x - corner.x, cell.y - corner.y))
                return mark.flatMap { Room.legend[$0] }?.material == .bedrock && !open.contains(cell)
            }.tiles.contains(seeds[seed])
        }
    }
}

/// What is over in a moment, so it is never saved: seconds that the light has rested on each seed, and when a mirror last turned and a seed grew.
public struct Daylight: Codable, Sendable, Equatable {
    var warmth: [Int: Double] = [:], turnedAt: [Int: Double] = [:], grewAt: [Int: Double] = [:], freedAt: [Int: Double] = [:]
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
        place.lightWay(turned: promises.turned[place, default: []]) { world.isSolid($0.x, $0.y) }
    }

    /// The next thing to do for somebody who asks: a mirror to knock round, or clay to dig, as the light should go for the next seed.
    var gardenStep: (mirror: Cell?, clay: Cell?)? {
        guard let place = sidePlace, let next = place.seeds.indices.first(where: { !hasGrown($0, in: place) }) else { return nil }
        let turned = promises.turned[place, default: []]
        guard let answer = place.answers[next].min(by: { $0.symmetricDifference(turned).count < $1.symmetricDifference(turned).count }) else { return nil }
        if let mirror = answer.symmetricDifference(turned).min() { return (place.mirrors[mirror], nil) }
        return (nil, place.lightWay(turned: answer) { $0 == place.seeds[next] || world[$0.x, $0.y].material == .bedrock }.tiles.first { world.isSolid($0.x, $0.y) && !place.grates.contains($0) })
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
