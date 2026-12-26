import Testing
@testable import GameCore

@Suite struct LeafTests {
    @Test func theAssayOfficeSellsGoldOnlyWhileTheVillageNeedsIt() {
        var progress = Progress()
        progress.coins = 3 * Progress.leafPrice - 1
        let isEarly = progress.buyLeaf()
        #expect(!isEarly && progress.gold == 0)
        progress.repairs = [.assayOffice]
        let needed = progress.goldMissing
        while progress.buyLeaf() {}
        #expect(progress.gold == 2 && progress.coins == Progress.leafPrice - 1 && progress.goldMissing == needed - 2)

        // Only the shrine is left, and two pieces of gold are missing.
        progress.repairs = Set(Repair.allCases).subtracting([.shrine])
        (progress.gold, progress.coins) = (Repair.shrine.gold - 2, 100_000)
        while progress.buyLeaf() {}
        #expect(progress.gold == Repair.shrine.gold && !progress.isLeafForSale)
    }

    @Test func soldOnlyInTheVillage() {
        var game = Game(world: World(seed: 1))
        game.progress.repairs = [.assayOffice]
        game.progress.coins = 10_000
        game.player.position.y = 20
        let isDeep = game.buyLeaf()
        #expect(!isDeep)
    }

    /// With every tool as good as it can be made, the next workshop is what to save gold for.
    @Test func theNextWorkshopComesFirstOnceNoToolIsLeft() {
        var game = Game(world: World(seed: 1))
        game.progress.reached = [.village, .fireAndIce, .roseCity]
        game.progress.repairs = [.lanterns, .lift, .workshop, .forge]
        #expect(game.goals.contains(.mend(.stampOffice, gold: Repair.stampOffice.gold)) || game.goals.contains(.mend(.bathhouse, gold: Repair.bathhouse.gold)))
        for tool in Tool.allCases { game.progress.levels[tool] = 3 }
        #expect(game.goals == [.mend(.toolmaker, gold: Repair.toolmaker.gold)])
    }
}
