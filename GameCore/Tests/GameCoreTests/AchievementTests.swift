import Foundation
import Testing
@testable import GameCore

struct AchievementTests {
    /// A flat field of clay, with sky above it.
    private func field() -> Game {
        var game = Game(world: World(width: 12, height: 12, fill: .clay))
        _ = game.advance(Input())
        return game
    }

    /// What is earned in the next moment of standing still.
    private func earned(_ game: inout Game) -> [Achievement] {
        (0..<40).flatMap { _ in game.advance(Input()) }.compactMap { if case .earned(let one) = $0 { one } else { nil } }
    }

    /// Saves and Game Center know them by these names. Add new ones, but never change or remove one that has been in a build.
    @Test func idsNeverChange() {
        #expect(Achievement.allCases.map(\.rawValue) == [
            "first_gold", "dig_1000_tiles", "open_10_stashes", "full_pack_home", "home_without_light", "ride_steam", "open_vault", "meet_all_animals",
            "reach_fire_and_ice", "reach_rose_city", "reach_red_earth", "reach_edge_of_the_sea", "reach_seam",
            "first_repair", "mend_10_buildings", "mend_whole_street", "mend_shrine",
            "one_best_tool", "all_best_tools", "find_all_abilities", "wear_3_charms",
            "first_stamp", "all_stamps", "first_elara", "all_elaras", "find_finn", "everything",
        ])
    }

    @Test func aNewGameHasNone() {
        var game = Game(world: World(seed: 7))
        #expect(earned(&game).isEmpty && game.deeds.earned.isEmpty)
        #expect(Achievement.allCases.allSatisfy { game.progress(of: $0) == 0 && game.hides($0) == $0.isSecret })
    }

    @Test func eachIsToldOnce() {
        var game = field()
        game.progress.gold = 3
        #expect(earned(&game) == [.firstGold])
        #expect(earned(&game).isEmpty)
        // What was earned stays, even when the reason for it is gone.
        game.progress.gold = 0
        #expect(earned(&game).isEmpty && game.progress(of: .firstGold) == 1)
    }

    /// Mending happens in a menu, and the news comes when play goes on.
    @Test func mendingIsNoticedWhenPlayGoesOn() {
        var game = field()
        game.progress.gold = Repair.lanterns.gold
        game.make(.lanterns)
        #expect(earned(&game) == [.firstGold, .firstRepair])
        #expect(game.progress(of: .tenRepairs) == 1 && game.progress(of: .wholeStreet) == 1)
    }

    @Test func theShrineIsNotPartOfTheStreet() {
        var game = field()
        game.progress.repairs = Set(Repair.allCases).subtracting([.lanterns])
        #expect(!earned(&game).contains(.wholeStreet))
        #expect(game.progress(of: .wholeStreet) == 19 && game.deeds.earned.contains(.shrine))
    }

    @Test func diggingIsCounted() {
        var game = field()
        game.deeds.tilesDug = 998
        for _ in 0..<600 where game.deeds.tilesDug < 1001 { _ = game.advance(Input(move: Vec2(0, 1))) }
        #expect(game.deeds.earned.contains(.manyTiles) && game.progress(of: .manyTiles) == 1000)
    }

    @Test func aFullPackCountsOnlyWhenCarriedHome() {
        var game = field()
        game.world[5, 0] = Tile(.air)
        (game.player.position, game.progress.pack) = (Vec2(5.5, 1), [.copper: 12])
        #expect(earned(&game).isEmpty)
        var fainted = game
        fainted.giveUp()
        #expect(fainted.isAtSurface)
        #expect(earned(&fainted).isEmpty)
        (game.player.position, game.player.grounded) = (Vec2(3.5, 0), true)
        #expect(earned(&game) == [.fullPack])
    }

    @Test func homeWithoutLight() {
        var game = field()
        game.world[5, 0] = Tile(.air)
        (game.player.position, game.player.lampLeft) = (Vec2(5.5, 1), 0)
        #expect(earned(&game).isEmpty)
        (game.player.position, game.player.grounded) = (Vec2(3.5, 0), true)
        #expect(earned(&game) == [.darkHome])
    }

    @Test func whatHappensUndergroundIsCounted() {
        var deeds = Deeds()
        deeds.count([.steamLift, .sealBroken([Cell(1, 1)]), .broke(Cell(1, 2), .soil), .broke(Cell(1, 3), .boulder)])
        #expect(deeds.steamRides == 1 && deeds.vaultsOpened == 1 && deeds.tilesDug == 1)
        deeds.count([.creature(.fox, .notice, at: .zero), .creature(.fox, .act, at: .zero), .creature(.bat, .act, at: .zero)])
        #expect(deeds.animalsMet == [.fox, .bat])
    }

    @Test func oneSecretLeadsToTheNext() {
        var game = field()
        #expect(game.hides(.firstElara) && game.hides(.allElaras) && game.hides(.finn))
        game.progress.finds = [.elara(.roseCity)]
        #expect(earned(&game) == [.firstElara])
        #expect(!game.hides(.firstElara) && !game.hides(.allElaras) && game.hides(.finn))
        #expect(game.progress(of: .allElaras) == 1)
    }

    @Test func nobodyIsToldThatFinnIsThere() {
        var game = field()
        #expect(Achievement.allCases.filter { !game.mentions($0) } == [.finn])
        game.progress.finds = [.finn]
        #expect(earned(&game) == [.finn] && game.mentions(.finn))
        game.progress.repairs = Set(Repair.allCases)
        game.progress.finds = Set(Place.allCases.map(Find.stamp) + Treasure.allCases.map(Find.treasure))
        #expect(game.progress.isComplete && !game.progress.isFamilyTogether)
    }

    @Test func aFinishedGameHasEverythingThatLasts() {
        var game = field()
        game.progress.repairs = Set(Repair.allCases)
        game.progress.reached = Set(LiftStop.allCases)
        game.progress.finds = Set(Place.allCases.map(Find.stamp) + Layer.allCases.map(Find.elara) + Ability.allCases.map(Find.ability) + Treasure.allCases.map(Find.treasure) + [.finn])
        game.progress.coins = 1_000_000
        for tool in Tool.allCases { while game.progress.buy(tool) {} }
        for place in Place.allCases.prefix(3) { game.toggleCharm(place) }
        _ = earned(&game)
        let moments: Set<Achievement> = [.manyTiles, .stashes, .fullPack, .darkHome, .steam, .vault, .animals]
        #expect(game.deeds.earned == Set(Achievement.allCases).subtracting(moments))
    }

    /// Nothing may ask for more than the mountain holds.
    @Test(arguments: 1...60) func everyMountainHoldsEnough(seed: Int) {
        let world = World(seed: UInt64(seed))
        #expect(world.stashes.count >= Achievement.stashes.goal && !world.vents.isEmpty)
        #expect((0..<world.height).contains { y in (0..<world.width).contains { world[$0, y].material == .seal } })
        var creatures = Creatures()
        creatures.place(in: world)
        #expect(Set(creatures.all.map(\.kind)).count >= Achievement.animals.goal)
    }

    // MARK: Saves

    private func encoded(_ game: Game, version: Int) throws -> Data {
        var text = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(game)) as? [String: Any])
        if version < 6 { text["deeds"] = nil }
        return try JSONSerialization.data(withJSONObject: ["version": version, "game": text])
    }

    @Test func anOlderSaveIsGivenWhatItHasEarned() throws {
        var game = Game(world: World(seed: 7)), dug = 0, wasOpened = false
        for y in 1..<game.world.height where dug < 1200 { for x in 0..<game.world.width where game.world.canBeDug(Cell(x, y)) && game.world[x, y].material.toughness != nil {
            game.world[x, y] = Tile(.air)
            dug += 1
        } }
        for y in 0..<game.world.height { for x in 0..<game.world.width where !wasOpened && game.world[x, y].material == .seal {
            (game.world[x, y], wasOpened) = (Tile(.air), true)
        } }
        // They would fall into her pack, with the ground gone from under them.
        game.world.stashes = []
        game.progress.gold = 7
        game.progress.reached = [.village, .fireAndIce]
        game.progress.finds = [.stamp(.japan), .elara(.cedarRoots)]
        var loaded = try SaveStore.decode(encoded(game, version: 5))
        #expect(loaded.deeds.tilesDug == dug && dug >= 1200)
        #expect(loaded.deeds.earned == [.firstGold, .manyTiles, .vault, .fireAndIce, .firstStamp, .firstElara])
        #expect(earned(&loaded).isEmpty)
    }

    @Test func deedsAreSaved() throws {
        var game = Game(world: World(seed: 7))
        game.deeds.count([.steamLift, .creature(.seal, .act, at: .zero)])
        _ = earned(&game)
        let loaded = try SaveStore.decode(encoded(game, version: SaveStore.version))
        #expect(loaded.deeds == game.deeds && loaded.deeds.earned == [.steam])
    }
}
