import Foundation
import Testing
@testable import GameCore

private func run(_ game: inout Game, _ seconds: Double, _ input: Input = Input()) -> [Event] {
    (0..<Int((seconds / Game.step).rounded())).flatMap { _ in game.advance(input) }
}

/// A closed box of clay with an open hall from column 1 to 13 and row 1 to 28.
private func hall(_ finds: Set<Find> = [], at place: Vec2 = Vec2(7.5, 29), _ tools: [Tool: Int] = [:]) -> Game {
    var world = World(width: 15, height: 40, fill: .clay)
    for y in 1...28 { for x in 1...13 { world[x, y] = Tile(.air) } }
    for y in 0..<40 { (world[0, y], world[14, y]) = (Tile(.bedrock), Tile(.bedrock)) }
    var game = Game(world: world)
    game.progress.repairs = [.workshop, .forge, .toolmaker, .glassworks]
    game.progress.coins = 1_000_000
    for (tool, level) in tools { for _ in 0..<level { game.progress.buy(tool) } }
    game.progress.coins = 0
    game.progress.repairs = []
    game.progress.finds = finds
    game.player.position = place
    game.player.health = game.progress.maxHealth
    return game
}

@Suite struct UmbrellaTests {
    @Test func slowsAFallOnlyWhileJumpIsHeld() {
        var plain = hall(at: Vec2(7.5, 5)), open = hall([.ability(.umbrella)], at: Vec2(7.5, 5)), shut = open
        _ = run(&plain, 1, Input(jump: true))
        _ = run(&open, 1, Input(jump: true))
        _ = run(&shut, 1)
        #expect(open.gear.isDrifting && open.player.velocity.y == Gear.drift && open.player.position.y < 9)
        #expect(!plain.gear.isDrifting && plain.player.position.y > 11 && shut.player.position.y > 11)
    }

    /// From the same jump she comes down farther away.
    @Test func carriesHerAcrossAGap() {
        func distance(_ finds: Set<Find>) -> Double {
            var game = hall(finds, at: Vec2(1.5, 10))
            for x in 1...2 { game.world[x, 10] = Tile(.clay) }
            for _ in 0..<400 where game.player.position.y < 12 { _ = game.advance(Input(move: Vec2(1, 0), jump: true)) }
            return game.player.position.x
        }
        #expect(distance([.ability(.umbrella)]) > distance([]) + 2)
    }

    @Test func steamCarriesItHigher() {
        func top(_ finds: Set<Find>) -> Double {
            var game = hall(finds)
            game.world.vents = [Vent(cell: Cell(7, 28), offset: 0)]
            var top = 29.0
            for _ in 0..<240 { _ = game.advance(Input(jump: true)); top = min(top, game.player.position.y) }
            return top
        }
        #expect(top([.ability(.umbrella)]) < top([]) - 3)
    }
}

@Suite struct RocketTests {
    private func flyer(_ finds: Set<Find> = [], at place: Vec2 = Vec2(7.5, 29)) -> Game {
        var game = hall(finds, at: place)
        game.progress.hasRocket = true
        return game
    }

    /// A jump, a second press in mid-air, and then the button is held.
    private func fly(_ game: inout Game, _ seconds: Double) -> [Event] {
        run(&game, 0.1, Input(jump: true)) + run(&game, 0.1) + run(&game, seconds, Input(jump: true))
    }

    @Test func fliesForTwoSecondsAndFillsUpOnLanding() {
        var game = flyer()
        _ = run(&game, 0.1)
        let events = fly(&game, 1)
        #expect(events.contains(.launched) && game.gear.isFlying && game.player.position.y < 22)
        _ = run(&game, 1.5, Input(jump: true))
        #expect(game.gear.fuel == 0 && !game.gear.isFlying)
        #expect(!fly(&game, 0.2).contains(.launched))
        _ = run(&game, 4)
        #expect(game.player.grounded && game.gear.fuel == Gear.flight)
    }

    @Test func springComesFirstAndNothingHappensWithoutARocket() {
        var sprung = flyer([.ability(.springBoots)]), plain = hall()
        for index in 0..<2 {
            var game = index == 0 ? sprung : plain
            _ = run(&game, 0.1)
            #expect(!fly(&game, 0.3).contains(.launched))
            if index == 0 { sprung = game } else { plain = game }
        }
        _ = run(&sprung, 0.05)
        #expect(run(&sprung, 0.2, Input(jump: true)).contains(.launched))
    }

    @Test func soldOnlyOnceTheFestivalHallStands() {
        var progress = Progress()
        progress.coins = 20_000
        let isEarly = progress.buyRocket()
        #expect(!isEarly)
        progress.repairs = [.festivalHall]
        let isBought = progress.buyRocket()
        #expect(isBought && progress.coins == 14_000 && !progress.isRocketForSale)
    }

    /// The cup hangs over the village. Every other way up falls short of it, and the rocket does not.
    @Test func onlyTheRocketReachesTheCup() throws {
        for hasRocket in [false, true] {
            var game = Game(world: World(seed: 3)), isFound = false, top = 0.0
            game.progress.repairs = Set(Repair.allCases)
            game.progress.coins = 100_000
            for _ in 0..<5 { game.progress.buy(.boots) }
            game.progress.finds = Set(Ability.allCases.map(Find.ability) + [.stamp(.madagascar)])
            game.toggleCharm(.madagascar)
            game.progress.hasRocket = hasRocket
            let cup = try #require(game.world.hidden.first { $0.find == .treasure(.mendedCup) }).cell
            game.player.position = Vec2(Double(cup.x) + 0.5, 0)
            _ = run(&game, 0.1)
            for press in [0.42, 0.42, 2.2] {
                for event in run(&game, press, Input(jump: true, tool: true)) where event == .found(.treasure(.mendedCup)) { isFound = true }
                top = min(top, game.player.position.y)
                _ = run(&game, 0.02)
            }
            #expect(isFound == hasRocket, "rose to \(top)")
            if !hasRocket { #expect(top > Double(cup.y) + 4) }
        }
    }
}

@Suite struct CrackerTests {
    private func lit() -> Game {
        var game = hall()
        game.world[8, 28] = Tile(.boulder)
        game.world[8, 27] = Tile(.soil, ore: .silver)
        game.progress.crackers = 1
        return game
    }

    @Test func clearsABoulderAndPicksUpTheOre() {
        var game = lit()
        let isLit = game.lightCracker()
        #expect(isLit && game.progress.crackers == 0 && !game.canLightCracker)
        #expect(!run(&game, Gear.fuseTime - 0.1).contains(.exploded(Cell(7, 28))))
        let events = run(&game, 0.2)
        #expect(events.contains(.exploded(Cell(7, 28))) && events.contains(.broke(Cell(8, 28), .boulder)))
        #expect(!game.world.isSolid(8, 28) && game.progress.pack[.silver] == 1 && game.falling.isEmpty)
        #expect(game.player.health == game.progress.maxHealth && game.gear.crackers.isEmpty)
    }

    @Test func leavesWhatThePickaxeCannotCutAndSeals() {
        var game = lit()
        (game.world[6, 28], game.world[7, 27]) = (Tile(.hardRock), Tile(.seal))
        game.lightCracker()
        _ = run(&game, 1.5)
        #expect(game.world[6, 28].material == .hardRock && game.world[7, 27].material == .seal)
    }

    /// Nobody gets round a puzzle with one.
    @Test func leavesTheWallsOfPuzzlesWhole() throws {
        for room in Room.all where !room.needs.isEmpty {
            let boulders = room.cells(["O"])
            guard !boulders.isEmpty else { continue }
            var game = hall()
            game.world = World(width: room.width + 4, height: room.height + 8)
            game.world.build(room, at: Cell(2, 4))
            game.progress.crackers = 1
            let cell = Cell(boulders[0].x + 2, boulders[0].y + 4)
            game.player.position = Vec2(Double(cell.x) + 0.5, Double(cell.y))
            game.lightCracker()
            let events = run(&game, 1.5)
            #expect(!events.contains(.broke(cell, .boulder)), "\(room.name)")
        }
    }

    @Test func costsCoinsAndThereIsALimit() {
        var progress = Progress()
        progress.coins = 1000
        while progress.buyCracker() {}
        #expect(progress.crackers == Progress.crackerLimit && progress.coins == 1000 - Progress.crackerLimit * Progress.crackerPrice)
    }
}

@Suite struct BestToolTests {
    @Test func goodBootsHoldAWall() {
        for (level, holds) in [(2, false), (3, true)] {
            var game = hall(at: Vec2(1.34, 10), [.boots: level])
            _ = run(&game, 0.3, Input(move: Vec2(-1, 0)))
            let start = game.player.position.y
            _ = run(&game, 1, Input(move: Vec2(-1, 0)))
            #expect((game.player.position.y - start < 0.01) == holds)
            _ = run(&game, 1)
            #expect(game.player.position.y > start + 3)
        }
    }

    @Test func bestBootsBreakTheGroundAfterALongFall() {
        let down = Input(move: Vec2(0, 1))
        for (level, height, breaks) in [(5, 10.0, true), (4, 10, false), (5, 27, false)] {
            var game = hall(at: Vec2(7.5, height), [.boots: level]), broken: [Cell] = []
            for _ in 0..<300 where !game.player.grounded {
                for event in game.advance(down) { if case .broke(let cell, _) = event { broken.append(cell) } }
            }
            #expect((broken.count == 6) == breaks, "\(broken)")
        }
    }

    @Test func aGoodPackSwapsForSomethingBetter() {
        for level in [2, 3] {
            var game = hall([], [.pack: level]), events: [Event] = []
            let room = game.progress.packCapacity
            game.progress.pack = [.copper: 1, .silver: room - 1]
            game.take(.opal, from: Cell(7, 30), &events)
            if level == 3 {
                #expect(events == [.putBack(.copper), .collected(.opal)] && game.progress.pack == [.silver: room - 1, .opal: 1])
            } else {
                #expect(events == [.packFull(Cell(7, 30))])
            }
            #expect((0..<40).flatMap { y in (0..<15).compactMap { game.world[$0, y].ore } } == [level == 3 ? .copper : .opal])
            events = []
            game.take(.copper, from: Cell(7, 30), &events)
            #expect(events == [.packFull(Cell(7, 30))])
        }
    }

    @Test func theBestPickaxeOpensThreeTiles() {
        var game = hall([], [.pickaxe: 5])
        _ = run(&game, 0.1)
        let down = run(&game, 0.02, Input(move: Vec2(0, 1))).compactMap { if case .broke(let cell, _) = $0 { cell } else { nil } }
        #expect(Set(down).isSuperset(of: [Cell(6, 29), Cell(7, 29), Cell(8, 29)]))
        // A tunnel keeps its floor.
        game = hall([], at: Vec2(3.5, 29), [.pickaxe: 5])
        for y in 20...28 { for x in 4...13 { game.world[x, y] = Tile(.clay) } }
        _ = run(&game, 1, Input(move: Vec2(1, 0)))
        #expect((4...6).allSatisfy { x in (26...28).allSatisfy { !game.world.isSolid(x, $0) } && game.world.isSolid(x, 29) && game.world.isSolid(x, 25) })
    }
}

@Suite struct TreasureTests {
    @Test func darumaRaisesHerOnceATrip() {
        var game = hall([.treasure(.daruma)]), events: [Event] = []
        game.player.health = 1
        game.hurt(&events)
        #expect(events == [.hurt, .rose] && game.player.health == 1 && !game.isAtSurface)
        game.player.invulnerable = 0
        game.hurt(&events)
        #expect(events.last == .fainted && game.isAtSurface && !game.gear.hasRisen)
    }

    @Test func foxMaskHidesHerFromDangerOnly() {
        func isSeen(_ kind: CreatureKind, _ hasMask: Bool, from far: Double) -> Bool {
            var game = Game.room(for: kind)
            if hasMask { game.progress.finds = [.treasure(.foxMask)] }
            game.player.position.x = 13 - far
            return run(&game, 0.1).contains { if case .creature(kind, .notice, _) = $0 { true } else { false } }
        }
        #expect(isSeen(.scorpion, false, from: 1.6) && !isSeen(.scorpion, true, from: 1.6) && isSeen(.scorpion, true, from: 0.8))
        #expect(isSeen(.tanuki, true, from: 2))
    }

    @Test func hotSpringStoneNeedsAQuietMinute() {
        var game = hall([.treasure(.hotSpringStone)]), events: [Event] = []
        game.player.health = 1
        #expect(!run(&game, 40).contains(.healed))
        game.player.health = 2
        game.hurt(&events)
        #expect(!run(&game, 59).contains(.healed) && run(&game, 2).contains(.healed) && game.player.health == 2)
    }

    @Test func caravanKnotGivesOneRopeATrip() {
        var game = hall([.treasure(.caravanKnot)])
        game.progress.ropes = 1
        for left in [1, 0] {
            game.player.position = Vec2(7.5, 29)
            let isUp = game.climbRope()
            #expect(isUp && game.progress.ropes == left)
        }
        game.rest()
        game.player.position = Vec2(7.5, 29)
        #expect(game.canClimbRope)
    }

    @Test func masonsHammerTakesTheWholeVein() {
        let vein = [Cell(7, 29), Cell(8, 29), Cell(8, 30), Cell(9, 30)]
        for (finds, count) in [([], 1), ([.treasure(.masonsHammer)], 4)] as [(Set<Find>, Int)] {
            var game = hall(finds)
            for cell in vein { game.world[cell.x, cell.y] = Tile(.clay, ore: .copper) }
            game.world[6, 29] = Tile(.clay, ore: .silver)
            _ = run(&game, 0.1)
            for _ in 0..<300 where game.world.isSolid(7, 29) { _ = game.advance(Input(move: Vec2(0, 1))) }
            #expect(game.progress.pack == [.copper: count])
        }
    }

    @Test func gourdCarriesCopperAndSilver() {
        var game = hall([.treasure(.baobabGourd)]), events: [Event] = []
        game.progress.pack = [.copper: 50, .opal: game.progress.packCapacity]
        #expect(game.progress.isPackFull && game.progress.packLoad == game.progress.packCapacity)
        for ore in [Ore.silver, .copper, .opal] { game.take(ore, from: Cell(7, 30), &events) }
        #expect(events == [.collected(.silver), .collected(.copper), .packFull(Cell(7, 30))])
    }

    @Test func wickLeavesAGlow() {
        var plain = hall(), lit = hall([.treasure(.everlastingWick)])
        (plain.player.lampLeft, lit.player.lampLeft) = (0, 0)
        #expect(lit.lampRadius > plain.lampRadius && lit.lampRadius < lit.progress.lampRadius)
    }

    @Test func whistleWorksWhereTheLiftStops() {
        var game = Game(world: World(seed: 6))
        game.progress.finds = [.treasure(.stationWhistle)]
        game.player.position = Vec2(2.5, Double(LiftStop.roseCity.floor))
        game.progress.pack = [.silver: 3, .gold: 2]
        (game.player.health, game.player.lampLeft) = (1, 5)
        _ = run(&game, 0.1)
        #expect(!game.canBlowWhistle)
        game.progress.repairs = [.lift]
        let earned = game.blowWhistle()
        #expect(earned == 42 && game.progress.gold == 2 && game.progress.pack.isEmpty && game.player.health == 3 && game.player.lampLeft == 130)
        game.player.position = Vec2(8.5, 130)
        #expect(!game.canBlowWhistle)
    }

    @Test func cupAddsAStamp() {
        var progress = Progress()
        progress.repairs = [.stampOffice, .pottery]
        progress.finds = [.treasure(.mendedCup)]
        #expect(progress.charmSlots == 4)
    }

    @Test func sunstoneNeverPointsAtWhatSheCannotReach() throws {
        var game = Game(world: World(seed: 8))
        #expect(game.sunstoneTarget == nil)
        game.progress.finds = [.treasure(.sunstone)]
        for item in game.world.hidden { if case .treasure(let kind) = item.find {
            game.world.hidden = [item]
            let isLater = [.foxMask, .hotSpringStone, .masonsHammer, .everlastingWick, .mendedCup].contains(kind)
            #expect((game.sunstoneTarget == nil) == isLater, "\(kind)")
        } }
    }

    /// Those that wait for a later move really do lie where only that move leads.
    @Test func everyTreasureHasItsPlace() {
        var strays: [String: Int] = [:]
        for seed in 1...200 {
            let world = World(seed: UInt64(seed)), start = Progress()
            for item in world.hidden { if case .treasure(let kind) = item.find {
                let isLater = [.foxMask, .hotSpringStone, .masonsHammer, .everlastingWick, .mendedCup].contains(kind)
                if world.isWithinReach(item, of: start) == isLater { strays[kind.rawValue, default: 0] += 1 }
            } }
        }
        #expect(strays.isEmpty, "\(strays)")
    }

    /// A mountain from before gets them where it is, however much of it is gone.
    @Test func anOldMountainGetsThemToo() throws {
        var world = World(seed: 12, plan: 4)
        #expect(!world.hidden.contains { $0.find == .treasure(.daruma) })
        for y in 1..<200 { for x in 5..<35 where world.canBeDug(Cell(x, y)) { world[x, y] = Tile(.air) } }
        world.hideTreasures(notIn: [.treasure(.sunstone)])
        #expect(Treasure.allCases.allSatisfy { kind in world.hidden.contains { $0.find == .treasure(kind) } == (kind != .sunstone) })
        for item in world.hidden where item.cell.y > 0 { #expect(!world.isSolid(item.cell.x, item.cell.y)) }
        let before = world.hidden
        world.hideTreasures(notIn: [.treasure(.sunstone)])
        #expect(world.hidden == before)
    }
}
