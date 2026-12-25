import Foundation
import Testing
@testable import GameCore

struct StashTests {
    @Test(arguments: 1...40) func everyLayerHasSome(seed: Int) {
        let world = World(seed: UInt64(seed)), finds = Set(world.hidden.map(\.cell) + world.vents.map(\.cell))
        for layer in Layer.allCases {
            let here = world.stashes.filter { Layer.at(depth: $0.cell.y) == layer }
            #expect((1...World.stashesInLayer).contains(here.count))
        }
        #expect(world.stashes.allSatisfy { world.canStand($0) && $0.ores.count == 3 && !finds.contains($0.cell) })
    }

    /// A floor with a cask on it, and the player to its left.
    private func room() -> Game {
        var world = World(width: 12, height: 8)
        for x in 0..<12 { for y in 5..<8 { world[x, y] = Tile(.clay) } }
        world.stashes = [Stash(cell: Cell(6, 4), ores: [.copper, .gold, .silver])]
        var game = Game(world: world)
        (game.player.position, game.player.grounded) = (Vec2(3.5, 5), true)
        return game
    }

    private func play(_ game: inout Game, _ input: Input, _ seconds: Double) -> [Event] {
        (0..<Int(seconds / Game.step)).flatMap { _ in game.advance(input) }
    }

    @Test func walkingIntoItBreaksItOnce() {
        var game = room()
        let gold = game.progress.pack[.gold, default: 0]
        #expect(!play(&game, Input(), 1).contains(.smashed(Cell(6, 4))))
        let events = play(&game, Input(move: Vec2(1, 0)), 1.5)
        #expect(events.filter { $0 == .smashed(Cell(6, 4)) }.count == 1)
        #expect(events.contains(.collected(.copper)) && game.progress.pack[.gold] == gold + 1)
        #expect(game.world.stashes.isEmpty && game.world.opened == [Cell(6, 4)])
    }

    @Test func itBreaksWhenItsGroundGoes() {
        var game = room()
        game.world[6, 5] = Tile(.air)
        #expect(play(&game, Input(), 0.1).contains(.smashed(Cell(6, 4))))
    }

    @Test func aFullPackSendsItBackToTheRock() {
        var game = room()
        game.progress.pack = [.copper: 1000]
        #expect(play(&game, Input(move: Vec2(1, 0)), 1.5).contains(.packFull(Cell(6, 4))))
        #expect((0..<12).flatMap { x in (0..<8).compactMap { game.world[x, $0].ore } }.sorted { $0.rawValue < $1.rawValue } == [.copper, .silver])
    }

    @Test func savesKeepThemAndOldSavesGetThem() throws {
        var world = World(seed: 9)
        world.opened = [world.stashes.removeFirst().cell]
        let data = try JSONEncoder().encode(world), again = try JSONDecoder().decode(World.self, from: data)
        #expect(again.stashes == world.stashes && again.opened == world.opened)
        var old = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        old["stashes"] = nil
        old["opened"] = nil
        let older = try JSONDecoder().decode(World.self, from: JSONSerialization.data(withJSONObject: old))
        #expect(older.stashes == World(seed: 9).stashes)
    }
}
