import Foundation
import Testing
@testable import GameCore

private func run(_ game: inout Game, seconds: Double, _ input: (Game, Int) -> Input) -> [Event] {
    var events: [Event] = []
    for i in 0..<Int(seconds / Game.step) { events += game.advance(input(game, i)) }
    return events
}

private let down = Input(move: Vec2(0, 1))

@Suite struct GameTests {
    @Test func sameSeedMakesTheSameMountain() {
        let (a, b, c) = (World(seed: 7), World(seed: 7), World(seed: 8))
        var differs = false
        for y in 0..<a.height { for x in 0..<a.width {
            #expect(a[x, y] == b[x, y])
            if a[x, y] != c[x, y] { differs = true }
        } }
        #expect(differs)
    }

    @Test(arguments: 1...30) func firstLayerHoldsEnoughToProgress(seed: Int) {
        let world = World(seed: UInt64(seed))
        var coins = 0
        var gold = [0, 0, 0]
        for y in 0..<world.height { for x in 0..<world.width {
            guard let ore = world[x, y].ore else { continue }
            if y < Layer.rows { coins += ore.value }
            if ore == .gold { gold[y / Layer.rows] += 1 }
        } }
        #expect(coins >= Tool.allCases.reduce(0) { $0 + $1.prices[0] })
        #expect(gold.allSatisfy { $0 >= World.minimumGoldPerLayer })
        #expect(gold.reduce(0, +) >= Repair.allCases.reduce(0) { $0 + $1.gold })
    }

    @Test func boulderNeverStartsUnsupported() {
        for seed in 1...20 {
            let world = World(seed: UInt64(seed))
            for y in 0..<(world.height - 1) { for x in 0..<world.width
                where world[x, y].material == .boulder { #expect(world.isSolid(x, y + 1)) } }
        }
    }

    @Test func diggingDownGoesDown() {
        var game = Game(world: World(width: 9, height: 40, fill: .soil))
        let events = run(&game, seconds: 6) { _, _ in down }
        #expect(game.player.position.y > 8)
        #expect(events.contains { if case .broke = $0 { true } else { false } })
    }

    @Test(arguments: [1, -1]) func diggingSidewaysMakesATunnel(direction: Int) {
        var game = Game(world: World(width: 21, height: 10, fill: .soil))
        _ = run(&game, seconds: 1.5) { _, _ in down }
        let start = game.player.position
        _ = run(&game, seconds: 5) { _, _ in Input(move: Vec2(Double(direction), 0)) }
        #expect((game.player.position.x - start.x) * Double(direction) > 5)
        #expect(game.player.position.y == start.y)
    }

    /// The way home must always exist: a one-tile shaft can be climbed with starting boots.
    @Test func shaftCanBeClimbedByWallJumping() {
        var world = World(width: 9, height: 40, fill: .soil)
        for y in 0..<30 { world[4, y] = Tile(.air) }
        var game = Game(world: world)
        game.player.position = Vec2(4.5, 30)
        var highest = 30.0
        for i in 0..<Int(20 / Game.step) {
            _ = game.advance(Input(move: Vec2(0.4, 0), jump: i % 40 < 30))
            highest = min(highest, game.player.position.y)
        }
        #expect(highest <= 0)
    }

    @Test func hardRockNeedsABetterPickaxe() {
        var game = Game(world: World(width: 9, height: 10, fill: .hardRock))
        let events = run(&game, seconds: 3) { _, _ in down }
        #expect(game.player.position.y == 0)
        #expect(events.contains(.tooHard(Cell(4, 0))))
    }

    @Test func fullPackStillTakesGold() {
        var world = World(width: 9, height: 10, fill: .soil)
        world[4, 0].ore = .silver
        world[4, 1].ore = .gold
        var game = Game(world: world)
        game.progress.pack[.copper] = game.progress.packCapacity
        let events = run(&game, seconds: 2) { _, _ in down }
        #expect(events.contains(.packFull(Cell(4, 0))))
        #expect(game.progress.pack[.silver] == nil)
        #expect(game.progress.pack[.gold] == 1)
    }

    @Test func boulderFallsAndHurtsButNeverTraps() {
        var world = World(width: 9, height: 12, fill: .soil)
        world[4, 2] = Tile(.boulder)
        world[4, 4] = Tile(.air)
        var game = Game(world: world)
        game.player.position = Vec2(4.5, 5)
        let events = run(&game, seconds: 4) { g, _ in
            Input(move: Vec2(0, g.world.isSolid(4, 3) ? -1 : 0))
        }
        #expect(events.contains(.boulderLoosened(Cell(4, 2))))
        #expect(events.contains(.hurt))
        #expect(game.player.health == game.progress.maxHealth - 1)
        #expect(!game.world.isSolid(4, 4))
    }

    @Test func stackedBouldersAllFall() {
        var world = World(width: 9, height: 12, fill: .soil)
        for y in 5..<9 { world[4, y] = Tile(.air) }
        world[4, 2] = Tile(.boulder); world[4, 3] = Tile(.boulder)
        var game = Game(world: world)
        game.player.position = Vec2(3.66, 5)
        world[3, 4] = Tile(.air); world[3, 5] = Tile(.soil)
        game.world = world
        _ = run(&game, seconds: 5) { g, _ in
            Input(move: Vec2(g.world.isSolid(4, 4) && g.world[4, 4].material == .soil ? 1 : 0, 0))
        }
        #expect(game.world[4, 8].material == .boulder)
        #expect(game.world[4, 7].material == .boulder)
        #expect(game.falling.isEmpty)
    }

    @Test func faintingKeepsGoldAndHalfTheOre() {
        var progress = Progress()
        progress.pack = [.copper: 5, .gold: 3, .silver: 1]
        progress.dropOre()
        #expect(progress.pack == [.copper: 2, .gold: 3])
    }

    @Test func villageSellsOreAndBanksGold() {
        var game = Game(world: World(width: 9, height: 9, fill: .soil))
        game.progress.pack = [.copper: 4, .silver: 2, .gold: 3]
        let earned = game.rest()
        #expect(earned == 48)
        #expect(game.progress.gold == 3)
        let purchases = [game.buy(.pickaxe), game.buy(.pickaxe)]
        #expect(purchases == [true, false])
        #expect(game.progress.coins == 8)
        let repairs = [game.make(.workshop), game.make(.workshop)]
        #expect(repairs == [true, false])
    }

    @Test func lampRunsOutUndergroundOnly() {
        var game = Game(world: World(width: 9, height: 40, fill: .soil))
        _ = run(&game, seconds: 2) { _, _ in Input() }
        #expect(game.player.lampLeft == game.progress.lampSeconds)
        _ = run(&game, seconds: 1) { _, _ in down }
        game.player.lampLeft = 0.5
        let events = run(&game, seconds: 1) { _, _ in Input() }
        #expect(events.contains(.lampOut))
        #expect(game.lampRadius < 2)
    }

    @Test func savedGameCarriesOnIdentically() throws {
        var game = Game(world: World(seed: 3))
        _ = run(&game, seconds: 5) { _, _ in down }
        var copy = try JSONDecoder().decode(Game.self, from: JSONEncoder().encode(game))
        _ = run(&game, seconds: 5) { _, i in Input(move: Vec2(1, 0), jump: i % 50 < 20) }
        _ = run(&copy, seconds: 5) { _, i in Input(move: Vec2(1, 0), jump: i % 50 < 20) }
        #expect(copy.player == game.player)
        #expect(copy.progress == game.progress)
    }

    /// Mashes the controls on many mountains and checks that the player never ends up inside rock.
    @Test(arguments: 1...12) func playerIsNeverInsideRock(seed: Int) {
        var game = Game(world: World(seed: UInt64(seed)))
        var random = SplitMix64(seed: UInt64(seed))
        var input = Input()
        for i in 0..<(60 * 120) {
            if i % 30 == 0 {
                let directions = [Vec2(1, 0), Vec2(-1, 0), Vec2(0, 1), Vec2(0, 1), Vec2(0, -1)]
                input = Input(move: directions.randomElement(using: &random)!, jump: Bool.random(using: &random))
            }
            _ = game.advance(input)
            let p = game.player.position
            #expect(!game.world.isSolid(Int(p.x.rounded(.down)), Int((p.y - 0.44).rounded(.down))))
        }
    }
}
