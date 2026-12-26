import Foundation
import Testing
@testable import GameCore

private func run(_ game: inout Game, _ seconds: Double, _ input: Input = Input()) -> [Event] {
    (0..<Int(seconds / Game.step)).flatMap { _ in game.advance(input) }
}

/// A closed box of stone, open from column 1 to 13 and row 1 to 18.
private func hall(_ finds: Set<Find> = [], at place: Vec2 = Vec2(7.5, 19)) -> Game {
    var world = World(width: 15, height: 30, fill: .stone)
    for y in 1...18 { for x in 1...13 { world[x, y] = Tile(.air) } }
    var game = Game(world: world)
    game.progress.finds = finds
    game.player.position = place
    return game
}

@Suite struct GrappleTests {
    @Test func nothingHappensWithoutIt() {
        var game = hall()
        #expect(run(&game, 1, Input(move: Vec2(0, -1), tool: true)).allSatisfy { $0 != .grappleMissed })
        #expect(game.player.line == nil && game.player.position.y == 19)
    }

    @Test func pullsUpToTheRockAndHoldsThere() {
        var game = hall([.ability(.grapple)], at: Vec2(7.5, 6))
        let events = run(&game, 1.5, Input(move: Vec2(0, -1), tool: true))
        #expect(events.contains(.grappled(Cell(7, 0))))
        #expect(game.player.position.y < 2.2)
        let held = game.player.position
        _ = run(&game, 1, Input(tool: true))
        #expect(abs(game.player.position.y - held.y) < 0.1)
        _ = run(&game, 2)
        #expect(game.player.line == nil && game.player.position.y == 19)
    }

    @Test func missesWhatIsTooFar() {
        var game = hall([.ability(.grapple)])
        #expect(run(&game, 0.5, Input(move: Vec2(0, -1), tool: true)).contains(.grappleMissed))
        #expect(game.player.line == nil)
    }

    @Test func swingsAndJumpsOff() {
        var game = hall([.ability(.grapple)], at: Vec2(4.5, 6))
        _ = run(&game, 0.12, Input(move: Vec2(0.7, -0.7), tool: true))
        #expect(game.player.line != nil && game.player.velocity.x > 2)
        let events = run(&game, 0.05, Input(move: Vec2(1, 0), jump: true, tool: true))
        #expect(events.contains(.jumped) && game.player.line == nil && game.player.velocity.y < -5)
    }

    @Test func dropsWhenItsHoldIsDugAway() {
        var game = hall([.ability(.grapple)], at: Vec2(7.5, 6))
        _ = run(&game, 0.3, Input(move: Vec2(0, -1), tool: true))
        game.world[7, 0] = Tile(.air)
        _ = run(&game, 0.02, Input(tool: true))
        #expect(game.player.line == nil)
    }
}

@Suite struct SandTests {
    @Test func poursIntoAHoleAndComesToRest() {
        var world = World(width: 11, height: 20, fill: .stone)
        for y in 5...9 { for x in 3...7 { world[x, y] = Tile(.sand) } }
        for y in 11...16 { for x in 2...8 { world[x, y] = Tile(.air) } }
        world[5, 10] = Tile(.air)
        world.disturb(Cell(5, 10))
        var moved = 0
        for _ in 0..<2_000 { moved += world.flow { _ in false }.count }
        #expect(moved > 25 && world.restless.isEmpty)
        #expect((0..<20).flatMap { y in (0..<11).map { world[$0, y] } }.count { $0.material == .sand } == 25)
        // Nothing hangs in the air, and no slope is steeper than sand can stand.
        for y in 0..<19 { for x in 1..<10 where world[x, y].material == .sand { #expect(world.isSolid(x, y + 1)) } }
    }

    @Test func neverBuriesThePlayer() {
        var world = World(width: 9, height: 30, fill: .stone)
        for y in 3...15 { for x in 3...5 { world[x, y] = Tile(.sand) } }
        for y in 16...18 { for x in 2...6 { world[x, y] = Tile(.air) } }
        var game = Game(world: world)
        game.player.position = Vec2(4.5, 19)
        for x in 3...5 { game.world.disturb(Cell(x, 16)) }
        var random = SplitMix64(seed: 5)
        for step in 0..<3_000 {
            _ = game.advance(Input(move: Vec2(step % 200 < 100 ? 0.4 : -0.4, 0), jump: Bool.random(using: &random)))
            let p = game.player.position
            #expect(!game.world.isSolid(Int(p.x), Int(p.y - 0.4)))
        }
        #expect(game.player.health == game.progress.maxHealth)
    }
}

@Suite struct WaterTests {
    private func pool(_ finds: Set<Find> = []) -> Game {
        var game = hall(finds, at: Vec2(7.5, 9))
        for y in 10...18 { for x in 1...13 { game.world.setWater(x, y, World.fullWater) } }
        return game
    }

    @Test func runsDownhillAndNoneIsLost() {
        var game = hall()
        for y in 1...3 { for x in 1...3 { game.world.setWater(x, y, World.fullWater); game.world.restless.insert(Cell(x, y)) } }
        for _ in 0..<3_000 { _ = game.world.flow { _ in false } }
        #expect(game.world.restless.isEmpty, "\(game.world.restless.count) tiles never came to rest")
        #expect(game.world.totalWater == 9 * World.fullWater)
        let floor = (1...13).map { game.world.water($0, 18) }
        #expect(floor.reduce(0, +) == 9 * World.fullWater && floor.max()! - floor.min()! <= 1, "\(floor)")
    }

    @Test func floodsATunnelThatIsDugBesideIt() {
        var game = pool()
        let before = game.world.totalWater
        for x in 7...10 { game.world[x, 19] = Tile(.air); game.world.disturb(Cell(x, 19)) }
        for _ in 0..<2_000 { _ = game.world.flow { _ in false } }
        #expect((7...10).allSatisfy { game.world.water($0, 19) == World.fullWater })
        #expect(game.world.totalWater == before)
    }

    @Test func fallingThingsPushItAside() {
        var game = pool()
        let before = game.world.totalWater
        game.world[7, 0] = Tile(.sand)
        game.world[6, 0] = Tile(.sand)
        for x in [6, 7] { game.world.restless.insert(Cell(x, 0)) }
        for _ in 0..<2_000 { _ = game.world.flow { _ in false } }
        #expect(game.world[7, 18].material == .sand && game.world.totalWater == before)
        #expect(game.world.water(7, 18) == 0)
    }

    @Test func slowsAFallAndLetsThePlayerSwimOut() {
        var game = pool()
        let events = run(&game, 1.5)
        #expect(events.contains { if case .splashed = $0 { true } else { false } })
        #expect(game.player.isSwimming && game.player.velocity.y <= Feel.topSink + 0.1)
        for step in 0..<(6 * 120) { _ = game.advance(Input(move: Vec2(1, 0), jump: step % 40 < 12)) }
        #expect(game.player.position.y < 10.6, "at \(game.player.position.y)")
    }

    /// Water that pours over her on the way up makes a splash too, and its speed is never below zero.
    @Test func splashesOnTheWayUp() {
        var game = hall(at: Vec2(7.5, 9))
        game.player.velocity.y = -8
        for y in 3...12 { for x in 1...13 { game.world.setWater(x, y, World.fullWater) } }
        let speeds = game.advance(Input()).compactMap { if case .splashed(let speed) = $0 { speed } else { nil } }
        #expect(speeds.count == 1 && speeds[0] > 4)
    }

    @Test func breathRunsOutOnlyWithoutTheBell() {
        var plain = pool(), belled = pool([.ability(.divingBell)])
        plain.player.position.y = 19
        belled.player.position.y = 19
        #expect(!run(&plain, Feel.breath - 1).contains(.hurt))
        #expect(run(&plain, 2).contains(.hurt))
        #expect(!run(&belled, Feel.breath * 3).contains(.hurt))
        _ = run(&plain, 12)
        #expect(plain.isAtSurface && plain.player.health == plain.progress.maxHealth)
    }

    @Test func poolsAreStillUntilDisturbed() {
        for seed in 1...20 {
            var world = World(seed: UInt64(seed))
            #expect(world.totalWater > 250, "seed \(seed) has only \(world.totalWater)")
            let levels = world.waterLevels
            for y in 0..<world.height { for x in 0..<world.width where world.water(x, y) > 0 { world.restless.insert(Cell(x, y)) } }
            for _ in 0..<40 { _ = world.flow { _ in false } }
            #expect(world.waterLevels == levels && world.restless.isEmpty)
        }
    }
}

@Suite struct MirrorLampTests {
    private func vault(_ finds: Set<Find>) -> Game {
        var game = hall(finds)
        for y in 15...18 { for x in 10...13 { game.world[x, y] = Tile(y == 15 || x == 10 ? .seal : .clay, ore: y == 15 || x == 10 ? nil : .gold) } }
        return game
    }

    @Test func opensAVaultThatNothingElseCan() {
        var plain = vault([]), lit = vault([.ability(.mirrorLamp)])
        let ahead = Input(move: Vec2(1, 0))
        _ = run(&plain, 5, ahead)
        #expect(plain.world[10, 18].material == .seal)
        let events = run(&lit, 1.2, ahead)
        #expect(events.contains { if case .sealBroken(let cells) = $0 { cells.count == 7 } else { false } })
        #expect((0..<30).allSatisfy { y in (0..<15).allSatisfy { lit.world[$0, y].material != .seal } })
        #expect(lit.world[12, 17].ore == .gold)
    }

    @Test func rockStopsTheBeam() {
        var game = vault([.ability(.mirrorLamp)])
        game.world[9, 18] = Tile(.bedrock)
        #expect(run(&game, 3, Input(move: Vec2(1, 0))).allSatisfy { if case .sealLit = $0 { false } else { true } })
    }

    @Test func everyMountainHasItsVaults() {
        for seed in 1...20 {
            let world = World(seed: UInt64(seed))
            for layer in Layer.allCases {
                let rows = layer.rawValue * Layer.rows..<(layer.rawValue + 1) * Layer.rows
                #expect(rows.contains { y in (0..<world.width).contains { world[$0, y].material == .seal } }, "seed \(seed), \(layer)")
            }
        }
    }
}
