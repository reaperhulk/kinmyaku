import GameCore

/// Everybody who has come back to the village. Give it the repairs, and draw the figures it returns.
public struct VillagerCast: Sendable {
    /// Who can be seen, farthest first. Draw them in front of the buildings and behind Elara and the miner.
    public private(set) var figures: [Cast.Figure] = []
    /// Everyone who is here, in the order in which their buildings are listed.
    public private(set) var villagers: [Villager] = []
    private var isSet = false

    public init() {}

    /// - Parameters:
    ///   - position: where the miner is drawn.
    ///   - reach: how many tiles can be seen from the miner to each side and up or down.
    public mutating func update(_ dt: Double, _ game: Game, position: Vec2, reach: Vec2) {
        update(dt, repairs: game.progress.repairs, position: position, reach: reach) { game.world.isSolid($0, 0) }
    }

    /// - Parameter isGround: whether there is firm ground in this column of the top row.
    public mutating func update(_ dt: Double, repairs: Set<Repair>, position: Vec2, reach: Vec2, isGround: (Int) -> Bool) {
        villagers.removeAll { !repairs.contains($0.repair) }
        for (i, repair) in Repair.allCases.enumerated() where repairs.contains(repair) && !villagers.contains(where: { $0.repair == repair }) {
            // Those who are here when the game opens are at work already.
            let place = villagers.firstIndex { Repair.allCases.firstIndex(of: $0.repair)! > i } ?? villagers.count
            villagers.insert(Villager(repair, arrives: isSet), at: place)
        }
        isSet = true

        var used = 0
        // Down in the mountain nobody can see them, so they wait.
        if position.y - reach.y < 1 {
            for i in villagers.indices where abs(villagers[i].position.x - position.x) < reach.x * 2 + 2 {
                villagers[i].update(dt, miner: position, isGround: isGround)
                guard villagers[i].opacity > 0 else { continue }
                if used == figures.count { figures.append(Cast.Figure()) }
                villagers[i].draw(into: &figures[used].mesh)
                figures[used].opacity = Float(villagers[i].opacity)
                used += 1
            }
        }
        figures.removeLast(figures.count - used)
    }

    /// The one to talk to: the nearest within reach of a few steps.
    public func neighbour(of position: Vec2) -> Villager? {
        villagers.filter { abs($0.position.x - position.x) < 0.8 && $0.opacity == 1 }.min { abs($0.position.x - position.x) < abs($1.position.x - position.x) }
    }

    /// Moves somebody's mouth while their words are shown.
    public mutating func speak(_ repair: Repair, for seconds: Double) {
        guard let i = villagers.firstIndex(where: { $0.repair == repair }) else { return }
        villagers[i].speak(for: seconds)
    }

    /// Everybody waves, for the festival at the end.
    public mutating func celebrate() { for i in villagers.indices { villagers[i].greet() } }
}
