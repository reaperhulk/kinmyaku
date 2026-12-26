import Testing
@testable import GameCore

/// What the shop promises about the next level of a tool has to be what the player gets.
@Suite struct BetterToolTests {
    @Test(arguments: Tool.allCases) func promiseIsWhatBuyingGives(tool: Tool) {
        var progress = Progress()
        progress.repairs = [.workshop, .forge, .toolmaker, .glassworks]
        for _ in tool.prices {
            let promised = progress.better(tool)
            progress.coins = 10_000
            let isBought = progress.buy(tool)
            #expect(isBought)
            progress.coins = 0
            #expect(promised == progress)
        }
        #expect(progress.better(tool) == nil)
    }

    @Test func blowsAreWhatDiggingTakes() {
        for material in Material.allCases {
            var world = World(width: 9, height: 9)
            for x in 0..<9 { world[x, 4] = Tile(material) }
            var game = Game(world: world)
            game.player.position = Vec2(4.5, 4)
            game.player.grounded = true
            var hits = 0
            for _ in 0..<Int(5 / Game.step) where hits == 0 || game.world.isSolid(4, 4) {
                for event in game.advance(Input(move: Vec2(0, 1))) {
                    if case .hit(Cell(4, 4), _) = event { hits += 1 }
                    if case .broke(Cell(4, 4), _) = event { hits += 1 }
                }
            }
            #expect(hits == (material == .air ? 0 : game.progress.blows(toBreak: material) ?? 0), "\(material)")
        }
    }

    @Test func jumpHeightIsHowHighSheRises() {
        var game = Game(world: World(width: 9, height: 20))
        game.player.position = Vec2(4.5, 20)
        for _ in 0..<60 { _ = game.advance(Input()) }
        var top = game.player.position.y
        for _ in 0..<120 {
            _ = game.advance(Input(jump: true))
            top = min(top, game.player.position.y)
        }
        #expect(abs((20 - top) - game.progress.jumpHeight) < 0.1)
    }
}
