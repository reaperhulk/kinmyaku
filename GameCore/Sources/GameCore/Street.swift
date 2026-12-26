/// The street of the village. The houses stand on firm ground, and one hatch leads down into the mountain.
extension World {
    /// Columns of the hatch, under the red gate. She walks over it, drops through it and jumps up through it.
    public static let mouth = 11..<13
    /// How far she can walk. The street is longer than the mountain is wide, and past its ends the houses go on without her.
    public static let street = -39.0...79.0
    /// Where the shop stands, which is open from the start.
    public static let shop = 7.5
    /// Where the lift comes up.
    public static let liftHouse = 15.1

    /// Only a real mountain has a village on it.
    public var hasStreet: Bool { seed != 0 }

    /// Nobody digs under the houses, so row 0 stays whole.
    public func canBeDug(_ cell: Cell) -> Bool {
        self[cell.x, cell.y].material.toughness != nil && !(hasStreet && cell.y == 0)
    }

    /// Under the hatch every new mountain is the same for a few rows, so that the first trip shows what there is to win:
    /// enough copper for a better pickaxe, some silver, and gold for the first lanterns.
    static let firstSteps: [(ore: Ore, cells: [(Int, Int)])] = [
        (.copper, [(11, 2), (12, 3), (13, 3), (10, 4), (11, 4), (14, 4), (12, 5), (13, 5), (9, 5), (15, 6)]),
        (.silver, [(14, 6)]), (.gold, [(12, 4), (10, 6), (13, 6)]),
    ]

    mutating func layFirstSteps() {
        for (ore, cells) in Self.firstSteps { for (x, y) in cells { self[x, y] = Tile(.soil, ore: ore) } }
    }

    /// The rock around and just below the first ore, above every hand-made room. It hides no cave, so that nobody falls into a longer climb than the first trip should have.
    static let firstFloor = (columns: 8..<17, rows: 1..<9)

    /// Also for the pocket of a find, which is two tiles high and stands on a third.
    static func isFirstFloor(_ x: Int, _ y: Int) -> Bool { firstFloor.columns.contains(x) && y <= firstFloor.rows.upperBound }

    mutating func closeFirstSteps() {
        for y in Self.firstFloor.rows { for x in Self.firstFloor.columns where self[x, y].material == .air { self[x, y] = Tile(.soil) } }
    }

    /// True where somebody stands at least partly on the hatch.
    func isHatch(under x: Double) -> Bool {
        hasStreet && x + Player.halfWidth > Double(Self.mouth.lowerBound) && x - Player.halfWidth < Double(Self.mouth.upperBound)
    }

    /// Fills the holes that an older version let people dig in the street, and opens the way down.
    mutating func layStreet() {
        guard hasStreet else { return }
        for x in 0..<width {
            if Self.mouth.contains(x) {
                self[x, 0] = Tile(.air)
            } else if self[x, 0].material.toughness != nil || !isSolid(x, 0) {
                pushWater(outOf: Cell(x, 0))
                self[x, 0] = Tile(.soil)
            }
        }
    }
}

extension Game {
    /// For a loaded game. Whoever stood in a hole in the street stands on it afterwards.
    mutating func mendStreet() {
        guard world.hasStreet else { return }
        world.layStreet()
        if player.position.y > 0, player.position.y - Player.height < 1 - 1e-6, !World.mouth.contains(Int(player.position.x)) {
            // With her feet in the first row there is only air above, and lower down she may keep her place unless her head was in the hole.
            player.position.y = player.position.y <= 1 + 1e-6 || world.isSolid(Int(player.position.x), 1) ? 0 : max(player.position.y, 1 + Player.height)
            if player.position.y == 0 { player.velocity = .zero }
        }
    }
}
