import Foundation
import Testing
@testable import GameCore

private func run(_ game: inout Game, _ seconds: Double, _ input: Input = Input()) -> [Event] {
    (0..<Int(seconds / Game.step)).flatMap { _ in game.advance(input) }
}

private func assist(_ change: (inout Assist) -> Void) -> Assist {
    var assist = Assist()
    change(&assist)
    return assist
}

@Suite struct AssistTests {
    /// Below ground, on firm rock.
    private func cave(_ choices: Assist = Assist()) -> Game {
        var world = World(width: 15, height: 30, fill: .stone)
        for y in 10...18 { for x in 1...13 { world[x, y] = Tile(.air) } }
        var game = Game(world: world)
        game.player.position = Vec2(7.5, 19)
        game.setAssist(choices)
        return game
    }

    @Test func everythingStartsSwitchedOff() {
        let progress = Progress()
        #expect(!progress.assist.isOn && progress.savedAssist == nil)
        #expect(progress.maxHealth == 3 && progress.pickPower == 1 && progress.lampSeconds == 130 && !progress.showsHidden)
    }

    @Test func moreHeartsAreThereAtOnce() {
        var game = cave()
        game.player.health = 1
        game.setAssist(assist { $0.moreHearts = true })
        #expect(game.progress.maxHealth == 6 && game.player.health == 4)
        game.setAssist(Assist())
        #expect(game.progress.maxHealth == 3 && game.player.health == 3)
        // Switching to and fro never leaves her without a heart.
        game.player.health = 1
        game.setAssist(assist { $0.hints = true })
        #expect(game.player.health == 1)
    }

    @Test func nothingHurtsWhoeverStaysWell() {
        // An animal, for as long as it likes.
        for kind in CreatureKind.allCases where kind.canHurt {
            var game = Game.room(for: kind)
            game.setAssist(assist { $0.staysWell = true })
            game.player.position = Vec2(12.2, kind.home == .water ? 3 : 5)
            let events = run(&game, 20)
            #expect(!events.contains(.hurt) && game.player.health == game.progress.maxHealth, "\(kind)")
            #expect(!events.contains(.fainted), "\(kind)")
        }
        // A falling boulder, which still never traps anyone.
        var world = World(width: 9, height: 12, fill: .soil)
        world[4, 2] = Tile(.boulder)
        world[4, 4] = Tile(.air)
        var game = Game(world: world)
        game.setAssist(assist { $0.staysWell = true })
        game.player.position = Vec2(4.5, 5)
        var events: [Event] = []
        for _ in 0..<480 { events += game.advance(Input(move: Vec2(0, game.world.isSolid(4, 3) ? -1 : 0))) }
        #expect(events.contains(.boulderLoosened(Cell(4, 2))) && !events.contains(.hurt))
        #expect(!game.world.isSolid(4, 4))
    }

    @Test func aLongLampBurnsTwiceAsLongFromWhereItIs() {
        var game = cave()
        game.player.lampLeft = 40
        game.setAssist(assist { $0.lamp = .long })
        #expect(game.progress.lampSeconds == 260 && game.player.lampLeft == 80)
        game.setAssist(Assist())
        #expect(game.player.lampLeft == 40)
    }

    @Test func anEndlessLampNeverGoesOutAndStillEarnsTheWalkInTheDark() {
        var game = cave()
        game.player.lampLeft = 0
        game.setAssist(assist { $0.lamp = .endless })
        #expect(game.player.lampLeft == 130)
        #expect(!run(&game, 140).contains(.lampOut) && game.player.lampLeft == 130)
        game.player.position = Vec2(7.5, 0)
        _ = run(&game, 0.3)
        #expect(game.deeds.earned.contains(.darkHome))
        game.rest()
        #expect(game.progress.assist.spared == 0)
        // A short trip is not one in the dark.
        var short = cave(assist { $0.lamp = .endless })
        _ = run(&short, 5)
        short.player.position = Vec2(7.5, 0)
        _ = run(&short, 0.3)
        #expect(!short.deeds.earned.contains(.darkHome))
    }

    @Test func oreStaysInThePack() {
        var game = cave(assist { $0.keepsOre = true })
        game.progress.pack = [.copper: 5, .silver: 1]
        let coins = 5 * game.progress.value(of: .copper) + game.progress.value(of: .silver)
        game.giveUp()
        #expect(game.isAtSurface && game.progress.coins == coins)
    }

    @Test func strongArmsDigFasterButNothingNew() {
        func blows(_ choices: Assist) -> Int { cave(choices).progress.blows(toBreak: .clay)! }
        #expect(blows(Assist()) == 3 && blows(assist { $0.strongArms = true }) == 2)
        #expect(cave(assist { $0.strongArms = true }).progress.blows(toBreak: .hardRock) == nil)
    }

    @Test func climbingNeedsNoTiming() {
        func highest(_ choices: Assist) -> Double {
            var world = World(width: 9, height: 40, fill: .soil)
            for y in 0..<30 { world[4, y] = Tile(.air) }
            var game = Game(world: world)
            game.setAssist(choices)
            game.player.position = Vec2(4.5, 30)
            var highest = 30.0
            for _ in 0..<Int(20 / Game.step) {
                _ = game.advance(Input(move: Vec2(1, 0), jump: true))
                highest = min(highest, game.player.position.y)
            }
            return highest
        }
        #expect(highest(Assist()) > 20)
        #expect(highest(assist { $0.easyClimb = true }) <= 0)
    }

    @Test func thereIsAlwaysARopeHome() {
        var game = cave()
        #expect(!game.canClimbRope && !game.climbRope())
        game.setAssist(assist { $0.freeRopes = true })
        game.progress.ropes = 2
        #expect(game.canClimbRope && game.climbRope() && game.isAtSurface)
        #expect(game.progress.ropes == 2 && !game.canClimbRope)
    }

    // MARK: Hints

    @Test func everyRoomWithSomethingToSolveHasAHint() {
        for room in Room.all where room.kind != .quiet && room.kind != .secret { #expect(Room.hints[room.name] != nil, "\(room.name)") }
        for name in Room.hints.keys { #expect(Room.named(name) != nil, "\(name)") }
    }

    @Test func aRoomHelpsUntilItsPrizeIsFound() throws {
        var game = try #require(Warp.room("fox_shrine").game())
        #expect(game.roomHint == nil)
        game.setAssist(assist { $0.hints = true })
        #expect(game.roomHint == Room.hints["fox_shrine"] && game.progress.showsHidden)
        game.world.hidden.removeAll()
        #expect(game.roomHint == nil)
    }

    @Test func aRoomSaysWhatIsMissing() throws {
        var game = try #require(Warp.room("riad").game())
        game.setAssist(assist { $0.hints = true })
        #expect(game.roomHint == Room.hints["riad"])
        game.progress.finds.remove(.ability(.grapple))
        #expect(try #require(game.roomHint).contains("the grapple line"))
        // A treasure that is only ore counts too.
        var puzzle = try #require(Warp.room("rope_well").game())
        puzzle.setAssist(assist { $0.hints = true })
        #expect(puzzle.roomHint == Room.hints["rope_well"])
    }

    // MARK: The offer

    private func faint(_ game: inout Game) {
        game.player.position = Vec2(7.5, 19)
        (game.player.health, game.player.invulnerable) = (1, 0)
        var events: [Event] = []
        game.hurt(&events)
        #expect(events.contains(.fainted))
        game.countFaints(events)
    }

    @Test func helpIsOfferedOnceAfterAFewFaints() {
        var game = cave()
        for _ in 0..<2 { faint(&game); #expect(!game.shouldOfferAssist) }
        faint(&game)
        #expect(game.shouldOfferAssist)
        game.didOfferAssist()
        for _ in 0..<5 { faint(&game) }
        #expect(!game.shouldOfferAssist)
    }

    @Test func whoeverGetsOnOrHasHelpIsNotAsked() {
        var game = cave()
        for _ in 0..<2 { faint(&game) }
        game.countFaints([.reached(.cedarHalf)])
        for _ in 0..<2 { faint(&game) }
        #expect(!game.shouldOfferAssist)
        game.setAssist(assist { $0.moreHearts = true })
        for _ in 0..<5 { faint(&game) }
        #expect(!game.shouldOfferAssist)
    }

    @Test func lightingALanternIsGettingFurther() {
        var game = cave()
        for _ in 0..<2 { faint(&game) }
        game.countFaints([.lit(Cell(3, 3), left: 2)])
        faint(&game)
        #expect(!game.shouldOfferAssist)
    }

    @Test func hintsLeadFromOneDarkLanternToTheNext() throws {
        let place = SidePlace.lanternPath
        var game = Game(world: World(seed: 3))
        game.stand(in: place)
        #expect(game.roomHint == nil)
        game.setAssist(assist { $0.hints = true })
        #expect(try #require(game.roomHint).hasPrefix("The nearest dark lantern is "))
        for lantern in place.lanterns {
            #expect(game.roomHint != nil)
            game.player.position = Vec2(Double(lantern.x) + 0.5, Double(lantern.y + 1))
            #expect(game.isLit(lantern, in: place) || game.roomHint == "The nearest dark lantern is right here")
            var events: [Event] = []
            game.lightLanterns(&events)
        }
        #expect(game.isGateOpen(in: place) && game.roomHint == nil)
    }

    /// In a real mountain, at every door and at the prize of every room: a hint for as long as the prize is there, and none afterwards.
    @Test(arguments: 1...20) func everyRoomHasItsHintUntilItsPrizeIsTaken(seed: Int) throws {
        var game = Game(world: World(seed: UInt64(seed)))
        game.setAssist(assist { $0.hints = true })
        let world = game.world
        for placed in world.rooms {
            guard let room = Room.named(placed.name), let line = Room.hints[room.name] else { continue }
            let prize = try #require(room.cells(["*"]).first, "\(room.name)")
            game.world = world
            // Some rooms hold nothing but a broken treasure, and not in every mountain.
            let hasOre = (-2...2).contains { y in (-3...3).contains { x in room.mark(at: Cell(prize.x + x, prize.y + y)).flatMap { Room.legend[$0]?.ore } != nil } }
            guard hasOre || world.hidden.contains(where: { placed.contains($0.cell.x, $0.cell.y) }) else {
                game.player.position = Vec2(Double(placed.corner.x + prize.x) + 0.5, Double(placed.corner.y + prize.y + 1))
                #expect(game.roomHint == nil, "\(room.name)")
                continue
            }
            for spot in room.doors + [prize] {
                game.player.position = Vec2(Double(placed.corner.x + spot.x) + 0.5, Double(placed.corner.y + spot.y + 1))
                game.progress.finds = Set(room.needs.map(Find.ability))
                #expect(game.roomHint == line, "\(room.name) at \(spot)")
                game.progress.finds = []
                #expect(room.needs.isEmpty || game.roomHint?.hasPrefix("This one needs") == true, "\(room.name) at \(spot)")
            }
            game.world.hidden.removeAll { placed.contains($0.cell.x, $0.cell.y) }
            for y in 0..<room.height { for x in 0..<room.width where game.world[placed.corner.x + x, placed.corner.y + y].ore != nil { game.world[placed.corner.x + x, placed.corner.y + y] = Tile(.air) } }
            #expect(game.roomHint == nil, "\(room.name)")
        }
    }

    @Test func hintsLeadToTheClayInTheOtherPlaces() {
        var game = Game(world: World(seed: 3))
        game.setAssist(assist { $0.hints = true })
        game.stand(in: .hotSpring)
        #expect(game.roomHint?.hasPrefix("The nearest plug of clay is") == true)
        for cell in SidePlace.hotSpring.plugs { game.world[cell.x, cell.y] = Tile(.air) }
        #expect(game.roomHint?.hasPrefix("The water is on its way") == true)
        game.promises.springs = [.hotSpring]
        #expect(game.roomHint == nil)
        game.stand(in: .climbingKiln)
        #expect(game.roomHint?.hasPrefix("The lowest hearth is") == true)
        game.promises.lit[.climbingKiln] = [3]
        #expect(game.roomHint?.hasPrefix("The nearest shut door is") == true)
        for cell in SidePlace.climbingKiln.plugs { game.world[cell.x, cell.y] = Tile(.air) }
        #expect(game.roomHint == "Every door is open. Now the fire finds its own way")
    }

    // MARK: Saving

    @Test func choicesStayWithTheirSavedGame() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = SaveStore(directory: folder)
        var game = Game(world: World(seed: 3))
        let choices = assist { ($0.moreHearts, $0.lamp, $0.pace, $0.hints) = (true, .long, .slower, true) }
        game.setAssist(choices)
        try store.save(game)
        #expect(try #require(store.load()).progress.assist == choices)
    }

    @Test func unknownChoicesDoNotLoseASave() throws {
        let odd = Data(#"{"moreHearts": true, "lamp": "moonlight", "somethingNew": 4}"#.utf8)
        let read = try JSONDecoder().decode(Assist.self, from: odd)
        #expect(read.moreHearts && read.lamp == .usual && read.isOn)
    }
}
