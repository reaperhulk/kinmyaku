/// A cask, a jar or a chest that somebody left in the caves long ago. Bumping into it breaks it open.
public struct Stash: Codable, Sendable, Equatable {
    public let cell: Cell
    public let ores: [Ore]
    /// One that only Finn notices, with something in it for him.
    public var isFinns = false

    init(cell: Cell, ores: [Ore], isFinns: Bool = false) { (self.cell, self.ores, self.isFinns) = (cell, ores, isFinns) }

    private enum Keys: String, CodingKey { case cell, ores, isFinns }

    public init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: Keys.self)
        cell = try box.decode(Cell.self, forKey: .cell)
        ores = try box.decode([Ore].self, forKey: .ores)
        isFinns = try box.decodeIfPresent(Bool.self, forKey: .isFinns) ?? false
    }

    public func encode(to encoder: any Encoder) throws {
        var box = encoder.container(keyedBy: Keys.self)
        try box.encode(cell, forKey: .cell)
        try box.encode(ores, forKey: .ores)
        if isFinns { try box.encode(true, forKey: .isFinns) }
    }
}

extension World {
    static let stashesInLayer = 5

    /// Stands a few in every layer, spread from its top to its floor, where nothing else is.
    mutating func placeStashes(_ random: inout SplitMix64) {
        let taken = Set(hidden.map(\.cell) + vents.map(\.cell))
        for layer in Layer.allCases {
            // The ground just above the Seam belongs to its gate.
            let ledges = ledges(in: layer).filter { !taken.contains($0) && water($0.x, $0.y) == 0 && $0.y < Layer.rows * Layer.allCases.count - 8 }
            for index in 0..<Self.stashesInLayer {
                let band = layer.rawValue * Layer.rows + index * Layer.rows / Self.stashesInLayer
                let free = ledges.filter { ledge in stashes.allSatisfy { abs($0.cell.x - ledge.x) + abs($0.cell.y - ledge.y) > 4 } }
                let near = free.filter { (band..<(band + Layer.rows / Self.stashesInLayer)).contains($0.y) }
                guard let cell = (near.isEmpty ? free : near).randomElement(using: &random) else { continue }
                stashes.append(Stash(cell: cell, ores: (0..<3).map { _ in Self.pickOre(layer: layer, roll: random.unit()) }))
            }
        }
    }

    /// The stashes for a mountain that was saved before there were any.
    func newStashes() -> [Stash] {
        guard seed != 0 else { return [] }
        return asNew.stashes.filter { canStand($0) }
    }

    /// False once its ground is dug away, or something has come to rest in its place.
    func canStand(_ stash: Stash) -> Bool { !isSolid(stash.cell.x, stash.cell.y) && isSolid(stash.cell.x, stash.cell.y + 1) }
}

extension Game {
    mutating func openStashes(_ input: Input, _ events: inout [Event]) {
        let p = player.position
        guard let index = world.stashes.firstIndex(where: { stash in
            let gap = Double(stash.cell.x) + 0.5 - p.x, height = Double(stash.cell.y + 1) - p.y
            guard world.canStand(stash) else { return true }
            guard abs(height) < 0.95 else { return false }
            // One swing as she walks up to it, or her feet if she drops in from above.
            return abs(gap) < 0.35 || abs(gap) < 0.85 && gap * input.move.x > 0 && abs(input.move.x) > 0.2
        }) else { return }
        let stash = world.stashes.remove(at: index)
        world.opened.append(stash.cell)
        events.append(.smashed(stash.cell))
        if stash.isFinns { takeKeepsake(&events) }
        for ore in stash.ores { take(ore, from: stash.cell, &events) }
    }
}
