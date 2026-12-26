import Foundation
import Testing
@testable import GameCore

private func play(_ game: inout Game, _ seconds: Double, _ input: (Game, Int) -> Input) -> [Event] {
    var events: [Event] = []
    for i in 0..<Int(seconds / Game.step) { events += game.advance(input(game, i)) }
    return events
}

/// A shaft one tile wide, 24 deep, through soil.
private func shaft() -> Game {
    var world = World(width: 9, height: 40, fill: .soil)
    for y in 0..<24 { world[4, y] = Tile(.air) }
    var game = Game(world: world)
    game.player.position = Vec2(4.5, 24)
    return game
}

@Suite struct StreetTests {
    @Test func sheWalksTheWholeStreetAndStopsAtItsEnds() {
        for (way, end) in [(-1.0, World.street.lowerBound), (1.0, World.street.upperBound)] {
            var game = Game(world: World(seed: 7))
            for _ in 0..<(120 * 60) { _ = game.advance(Input(move: Vec2(way, 0))) }
            #expect(abs(game.player.position.x - end) < 1e-6)
            #expect(game.player.position.y == 0 && game.player.grounded)
            // The ground out there can't be dug, and she walks back as usual.
            for _ in 0..<120 { _ = game.advance(Input(move: Vec2(0, 1), swing: true)) }
            #expect(game.isAtSurface)
            for _ in 0..<120 { _ = game.advance(Input(move: Vec2(-way, 0))) }
            #expect(abs(game.player.position.x - end) > 2)
        }
    }

    // MARK: Climbing

    /// However hard somebody pushes, the walls of a shaft stay whole, and there is a way out.
    @Test(arguments: [1.0, -1.0]) func climbingNeverBreaksTheWall(side: Double) {
        var game = shaft()
        // One hop first, because on firm ground a push does dig.
        _ = play(&game, 0.1) { _, _ in Input(jump: true) }
        let events = play(&game, 20) { game, i in
            game.isAtSurface ? Input() : Input(move: Vec2(side, 0), jump: i % 40 < 30)
        }
        #expect(!events.contains { if case .broke = $0 { true } else if case .hit = $0 { true } else { false } })
        #expect(game.isAtSurface)
    }

    @Test func thePickaxeButtonDigsFromAWall() {
        var game = shaft()
        _ = play(&game, 0.1) { _, _ in Input(jump: true) }
        _ = play(&game, 1.5) { _, i in Input(move: Vec2(1, 0), jump: i % 40 < 30) }
        let events = play(&game, 1.2) { _, _ in Input(move: Vec2(1, 0), swing: true) }
        #expect(!game.player.grounded || game.player.position.x > 5)
        #expect(events.contains { if case .broke(let cell, _) = $0 { cell.x == 5 } else { false } })
    }

    @Test func pushingStillDigsFromFirmGround() {
        var game = shaft()
        let events = play(&game, 1) { _, _ in Input(move: Vec2(1, 0)) }
        #expect(events.contains { if case .broke = $0 { true } else { false } })
    }

    // MARK: The street

    @Test(arguments: 1...20) func onlyTheHatchLeadsDown(seed: Int) {
        let world = World(seed: UInt64(seed))
        for x in stride(from: 0.5, to: 40, by: 1) {
            var game = Game(world: world)
            game.player.position = Vec2(x, 0)
            _ = play(&game, 0.1) { _, _ in Input() }
            #expect(game.isAtSurface && game.player.grounded, "falls through the street at \(x)")
            _ = play(&game, 1) { _, _ in Input(move: Vec2(0, 1)) }
            #expect(game.isAtSurface == !World.mouth.contains(Int(x)), "at \(x)")
        }
    }

    @Test func sheWalksOverTheHatchAndJumpsUpThroughIt() {
        var game = Game(world: World(seed: 5))
        #expect(abs(game.player.position.x - 10.5) < 0.01)
        _ = play(&game, 1.5) { _, _ in Input(move: Vec2(1, 0)) }
        #expect(game.isAtSurface && game.player.position.x > 14)
        _ = play(&game, 4) { game, _ in Input(move: Vec2(game.player.position.x > 11.6 ? -0.5 : 0, 0)) }
        _ = play(&game, 4) { _, _ in Input(move: Vec2(0, 1)) }
        #expect(game.player.position.y > 3)
        // Back up the shaft she has dug, and out.
        _ = play(&game, 0.1) { _, _ in Input(jump: true) }
        for _ in 0..<(20 * 120) where !(game.isAtSurface && game.player.grounded) {
            _ = game.advance(Input(move: Vec2(1, 0), jump: Int(game.time * 120) % 40 < 30))
        }
        #expect(game.isAtSurface && game.player.grounded)
    }

    /// Nothing under the street can break it either, with the best pickaxe there is.
    @Test func theStreetHoldsFromBelow() {
        var world = World(seed: 3)
        for y in 1..<4 { world[20, y] = Tile(.air) }
        var game = Game(world: world)
        game.progress.repairs = Set(Repair.allCases)
        game.progress.coins = 1_000_000
        while game.progress.buy(.pickaxe) {}
        game.player.position = Vec2(20.5, 4)
        _ = play(&game, 4) { _, i in Input(move: Vec2(0, -1), jump: i % 60 < 40, swing: true) }
        for x in 0..<40 where !World.mouth.contains(x) { #expect(game.world.isSolid(x, 0)) }
    }

    /// Old saves may have holes in the street, with her in one of them.
    @Test(arguments: [1.0, 1.4, 1.9, 2.0, 5.0]) func holesOfOldSavesAreFilled(depth: Double) throws {
        var game = Game(world: World(seed: 6))
        for y in 0..<5 { game.world[25, y] = Tile(.air) }
        for x in World.mouth { game.world[x, 0] = Tile(.soil) }
        game.player.position = Vec2(25.5, depth)
        game.mendStreet()
        for x in 0..<40 { #expect(game.world.isSolid(x, 0) != World.mouth.contains(x)) }
        let start = game.player.position
        _ = play(&game, 2) { _, _ in Input() }
        #expect(game.player.grounded)
        #expect(depth < 1.8 || game.player.position.y >= start.y)
        // She is not inside anything: she can move.
        let x = game.player.position.x
        _ = play(&game, 0.5) { _, _ in Input(move: Vec2(1, 0)) }
        #expect(game.player.position.x > x)
    }

    // MARK: The pickaxe and the animals

    @Test(arguments: [CreatureKind.piglet, .newt, .scorpion, .echidna, .penguin, .puffer]) func aSwingKnocksItBack(kind: CreatureKind) {
        var game = Game.room(for: kind)
        game.player.lampLeft = 1000
        let middle = game.creatures.all[0].middle
        game.player.position = Vec2(middle.x - 1.2, kind.home == .water ? middle.y + 0.44 : 5)
        game.player.facing = 1
        let events = play(&game, 0.3) { _, _ in Input(swing: true) }
        #expect(events.contains(.swung))
        #expect(events.contains { if case .struck(kind, _) = $0 { true } else { false } })
        #expect(!events.contains(.hurt) && game.creatures.all[0].seesStars)
        // For as long as it is dizzy it hurts nobody, even when she stands in it.
        var hurt = false
        for _ in 0..<Int(1.4 / Game.step) {
            game.player.position.x = game.creatures.all[0].position.x
            if game.advance(Input()).contains(.hurt) { hurt = true }
        }
        #expect(!hurt)
        _ = play(&game, 4) { _, _ in Input() }
        #expect(game.creatures.all[0].dizzy == 0 && !game.creatures.all[0].isGone)
    }

    /// The others have done nothing.
    @Test(arguments: CreatureKind.allCases.filter { !$0.canHurt && $0 != .penguin }) func aSwingLeavesTheGentleOnesAlone(kind: CreatureKind) {
        var game = Game.room(for: kind)
        game.player.position = Vec2(game.creatures.all[0].middle.x - 0.8, game.creatures.all[0].middle.y + 0.44)
        let events = play(&game, 1) { _, _ in Input(swing: true) }
        #expect(!events.contains { if case .struck = $0 { true } else { false } })
        #expect(game.creatures.all[0].dizzy == 0)
    }

    /// Without the button, running into a dangerous animal hurts.
    @Test func runningIntoOneStillHurts() {
        var game = Game.room(for: .newt)
        game.player.lampLeft = 1000
        game.player.position = Vec2(11.6, 5)
        let events = play(&game, 6) { game, _ in Input(move: Vec2(game.creatures.all[0].isDangerous ? 1 : 0, 0)) }
        #expect(events.contains(.hurt))
    }

    // MARK: Ropes and stops

    @Test func aRopeTakesEverythingHome() {
        var game = Game(world: World(seed: 8))
        game.progress.coins = 200
        for _ in 0..<5 { game.buyRope() }
        #expect(game.progress.ropes == Progress.ropeLimit && game.progress.coins == 200 - 3 * Progress.ropePrice)
        let usedAtHome = game.climbRope()
        #expect(!usedAtHome)
        game.progress.pack = [.silver: 4, .gold: 2]
        game.player.position = Vec2(2.5, Double(LiftStop.roseHalf.floor))
        let isUp = game.climbRope()
        #expect(isUp)
        #expect(game.isAtSurface && game.progress.ropes == 2 && game.progress.pack == [.silver: 4, .gold: 2])
        _ = play(&game, 1) { _, _ in Input() }
        #expect(game.isAtSurface)
    }

    /// The lift is among the first things a player can mend, and no stop is far from the next.
    @Test func theLiftComesEarlyAndStopsOften() {
        #expect(Repair.allCases.count { $0.gold < Repair.lift.gold } <= 1)
        let floors = LiftStop.allCases.map(\.floor)
        #expect(floors == floors.sorted())
        for (above, below) in zip(floors, floors.dropFirst()) { #expect(below - above <= 40) }
        #expect(LiftStop.allCases.map(\.rawValue).sorted() == Array(0...10))
    }

    @Test(arguments: 1...40) func everyStopCanBeUsed(seed: Int) {
        var game = Game(world: World(seed: UInt64(seed)))
        game.progress.repairs.insert(.lift)
        game.progress.reached = Set(LiftStop.allCases)
        for stop in Array(LiftStop.allCases.dropFirst(1)) {
            let rode = game.rideLift(to: stop)
            #expect(rode, "\(stop)")
            _ = play(&game, 0.2) { _, _ in Input() }
            #expect(game.liftStop == stop && game.player.grounded, "\(stop)")
        }
        let isHome = game.rideLift(to: .village)
        #expect(isHome && game.isAtSurface)
        _ = play(&game, 0.2) { _, _ in Input() }
        #expect(game.isAtSurface)
    }

    /// A mountain from before gets the new stops wherever nothing hidden or made by hand is in the way.
    @Test(arguments: 1...30) func oldMountainsGetStopsToo(seed: Int) {
        var world = World(seed: UInt64(seed), plan: 3)
        let before = world
        world.addHalfwayLandings()
        for stop in Layer.allCases.map(LiftStop.init(halfway:)) where world.hasLanding(stop) {
            #expect(!world.isSolid(2, stop.row) && !world.isSolid(2, stop.row + 1))
        }
        for find in world.hidden { #expect(world[find.cell.x, find.cell.y] == before[find.cell.x, find.cell.y]) }
        for y in 0..<world.height { for x in 0..<world.width where before.isInRoom(x, y) { #expect(world[x, y] == before[x, y]) } }
    }

    // MARK: The first trip

    @Test func theFirstTripPaysForAPickaxeAndTheLanterns() {
        for seed in 1...20 {
            var game = Game(world: World(seed: UInt64(seed)))
            #expect(game.goals == [.tool(.pickaxe, price: Tool.pickaxe.prices[0]), .mend(.lanterns, gold: 3)])
            for (ore, cells) in World.firstSteps { for (x, y) in cells {
                #expect(game.world[x, y] == Tile(.soil, ore: ore))
                game.progress.pack[ore, default: 0] += 1
            } }
            #expect(game.progress.packCount <= game.progress.packCapacity + 3)
            game.rest()
            let isBetter = game.buy(.pickaxe), isMended = game.make(.lanterns)
            #expect(isBetter && isMended)
            #expect(game.goals.contains(.mend(.lift, gold: 4)))
        }
    }

    /// Digging straight down for the first ore must not end in a cave with a long climb out of it.
    @Test(arguments: 1...(ProcessInfo.processInfo.environment["SEEDS"].flatMap(Int.init) ?? 60)) func noCaveLiesUnderTheFirstOre(seed: Int) {
        let world = World(seed: UInt64(seed))
        let holes = (1..<9).flatMap { y in (8..<17).filter { !world.isSolid($0, y) }.map { Cell($0, y) } }
        let floating = world.stashes.filter { !world.canStand($0) }.map(\.cell)
        let finds = world.hidden.map(\.cell), buried = finds.filter { world.isSolid($0.x, $0.y) && $0.y < 12 }
        #expect(holes == [])
        #expect(floating == [])
        #expect(buried == [])
    }

    /// Every better pickaxe is quicker than the one before, and the last is about twice as quick as the first.
    @Test func betterPickaxesAreQuicker() {
        var progress = Progress(), intervals = [progress.digInterval]
        progress.repairs = Set(Repair.allCases)
        progress.coins = 1_000_000
        while progress.buy(.pickaxe) { intervals.append(progress.digInterval) }
        #expect(intervals.count == 6 && zip(intervals, intervals.dropFirst(1)).allSatisfy { $0 > $1 })
        #expect(intervals.first! / intervals.last! > 1.8)
    }

    // MARK: Lessons

    /// Plays the first minutes the way a beginner might, and sees each lesson when it is needed.
    @Test func theFirstTripTeachesTheMoves() {
        var game = Game(world: World(seed: 12)), lessons = Lessons(for: game), seen: [Lesson] = []
        func go(_ seconds: Double, _ input: (Game, Int) -> Input) {
            for i in 0..<Int(seconds * 120) {
                let input = input(game, i), events = game.advance(input)
                lessons.update(Game.step, game, input, events)
                if let lesson = lessons.current, seen.last != lesson { seen.append(lesson) }
            }
        }
        go(3) { _, _ in Input() }
        #expect(seen == [.walk])
        go(1) { _, _ in Input(move: Vec2(1, 0)) }
        go(4) { _, _ in Input() }
        #expect(seen == [.walk, .jump])
        go(4) { _, i in Input(jump: i < 20) }
        #expect(seen == [.walk, .jump, .hatch])
        go(3) { game, _ in Input(move: Vec2(game.player.position.x > 11.6 ? -0.5 : 0, 0)) }
        go(6) { game, _ in Input(move: Vec2(0, game.player.position.y > 3.5 ? 0 : 1)) }
        // Whoever digs at once needs no telling.
        #expect(lessons.learned.isSuperset(of: [.hatch, .digDown]))
        go(3) { _, _ in Input(move: Vec2(1, 0)) }
        #expect(lessons.learned.contains(.digAside))
        #expect(seen.last == .pickaxe)
        go(3) { game, _ in Input(move: Vec2(0, 1), swing: true) }
        #expect(lessons.learned.contains(.pickaxe))
        game.progress.pack[.copper] = game.progress.packCapacity
        go(8) { _, _ in Input() }
        #expect(seen.contains(.climb))
    }

    @Test func aLessonComesOnceAndNeverNags() {
        var game = Game(world: World(seed: 12)), lessons = Lessons(for: game), shown = 0.0
        for _ in 0..<(600 * 30) {
            _ = game.advance(Input())
            lessons.update(1 / 30.0, game, Input(), [])
            if lessons.current != nil { shown += 1 / 30.0 }
        }
        #expect(shown < Lessons.enough * 3 + 10)
        for lesson in Lesson.allCases { #expect(lesson.text.count <= 76, "\(lesson)") }
    }

    // MARK: The first minutes

    /// The pickaxe digs to the side she faces from anywhere in a shaft, without a direction held.
    @Test(arguments: [1.0, -1.0]) func aSwingDigsTheWayTheyFace(side: Double) {
        var game = shaft()
        // Against the other wall first, and then only a glance back.
        _ = play(&game, 0.1) { _, _ in Input(move: Vec2(-side * 0.4, 0)) }
        _ = play(&game, 0.02) { _, _ in Input(move: Vec2(side * 0.3, 0)) }
        let events = play(&game, 1.5) { _, _ in Input(swing: true) }
        let broken = events.compactMap { if case .broke(let cell, _) = $0 { cell } else { nil } }
        #expect(broken.first == Cell(4 + Int(side), 23))
    }

    /// Gold takes no room, so the count is never more than the pack holds.
    @Test func aFullPackNeverShowsMoreThanItHolds() {
        var game = Game(world: World(width: 9, height: 10, fill: .soil)), events: [Event] = []
        for _ in 0..<3 { game.take(.gold, from: Cell(7, 5), &events) }
        #expect(game.progress.packLoad == 0)
        for _ in 0..<20 { game.take(.copper, from: Cell(7, 5), &events) }
        #expect(game.progress.pack[.copper] == game.progress.packCapacity && game.progress.packLoad == game.progress.packCapacity)
        game.take(.gold, from: Cell(7, 5), &events)
        #expect(game.progress.pack[.gold] == 4 && game.progress.packLoad == game.progress.packCapacity)
    }

    /// From the first ore to the lift: a sign stands over each place, and gold is at hand without a stop at the shop.
    @Test func signsLeadToTheShopAndTheLift() {
        var game = Game(world: World(seed: 12)), lessons = Lessons(for: game)
        #expect(game.signpost == .hatch)
        game.progress.pack = [.copper: 8, .gold: 5]
        let events = game.advance(Input())
        lessons.update(Game.step, game, Input(), events)
        #expect(game.progress.gold == 5 && game.progress.pack == [.copper: 8])
        #expect(game.signpost == .sell && !lessons.learned.contains(.sell))
        game.rest()
        lessons.update(Game.step, game, Input(), [])
        #expect(lessons.learned.contains(.sell) && game.signpost == .tools)
        let hasBought = game.buy(.pickaxe)
        #expect(hasBought && game.signpost == .lift)
        let hasMended = game.make(.lift)
        #expect(hasMended && game.signpost == nil)
    }

    /// A lesson that nobody can see does not run out, and danger does not wait.
    @Test func aHiddenLessonWaits() {
        var game = Game(world: World(seed: 12)), lessons = Lessons(for: game)
        for _ in 0..<120 { _ = game.advance(Input()); lessons.update(Game.step, game, Input(), []) }
        #expect(lessons.current == .walk)
        for _ in 0..<(120 * 30) { lessons.update(Game.step, game, Input(), [], isHidden: true) }
        #expect(lessons.current == .walk)
        for _ in 0..<(120 * 10) { lessons.update(Game.step, game, Input(), []) }
        #expect(lessons.current == nil)
    }
}
