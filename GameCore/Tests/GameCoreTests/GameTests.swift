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
        var gold = Layer.allCases.map { _ in 0 }
        for y in 0..<World.mountainHeight { for x in 0..<world.width {
            guard let ore = world[x, y].ore else { continue }
            if y < Layer.rows { coins += ore.value }
            if ore == .gold { gold[y / Layer.rows] += 1 }
        } }
        #expect(coins >= Tool.allCases.reduce(0) { $0 + $1.prices[0] })
        // Every layer pays for its own repairs, with enough over for the shrine and some never found.
        for layer in Layer.allCases {
            let needed = Repair.allCases.filter { $0.layer == layer }.reduce(0) { $0 + $1.gold }
            #expect(Double(gold[layer.rawValue]) >= Double(needed) * 1.5)
        }
        #expect(Double(gold.reduce(0, +)) >= Double(Repair.allCases.reduce(0) { $0 + $1.gold }) * 1.4)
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
        #expect(game.player.position.y > 7)
        #expect(events.contains { if case .broke = $0 { true } else { false } })
    }

    /// A new game starts on the line between two tiles.
    @Test(arguments: [4.0, 4.05, 4.3, 4.7, 4.95]) func diggingDownWorksAcrossTwoTiles(x: Double) {
        var game = Game(world: World(width: 9, height: 40, fill: .soil))
        game.player.position.x = x
        _ = run(&game, seconds: 6) { _, _ in down }
        #expect(game.player.position.y > 7)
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
        _ = progress.dropOre()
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
        let repairs = [game.make(.lanterns), game.make(.lanterns)]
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
        #expect(copy.world.hidden == game.world.hidden)
    }

    @Test(arguments: 1...30) func everythingIsHiddenOnceOnFirmGround(seed: Int) {
        let world = World(seed: UInt64(seed))
        #expect(world.hidden.count == Place.allCases.count + Layer.allCases.count + Ability.allCases.count + Treasure.allCases.count)
        #expect(Set(world.hidden.map(\.find)).count == world.hidden.count)
        #expect(Set(world.hidden.map(\.cell)).count == world.hidden.count)
        for item in world.hidden {
            let layer = Layer.at(depth: item.cell.y)
            switch item.find {
            case .elara(let home): #expect(home == layer)
            case .stamp(let place): #expect(place.layer == layer)
            case .ability(let ability): #expect(ability.layer == layer)
            case .treasure(.mendedCup): #expect(item.cell.y < 0); continue
            case .treasure(let treasure): #expect(treasure.layer == layer)
            case .finn, .letter: Issue.record("\(item.find) is hidden too early")
            }
            #expect(!world.isSolid(item.cell.x, item.cell.y))
            #expect(world.isSolid(item.cell.x, item.cell.y + 1))
        }
        #expect(world.vents.count >= 5)
    }

    @Test func findingEveryElaraOpensFinnsRoom() throws {
        var game = Game(world: World(seed: 5))
        var events: [Event] = []
        for layer in Layer.allCases {
            let cell = try #require(game.world.hidden.first { $0.find == .elara(layer) }).cell
            game.player.position = Vec2(Double(cell.x) + 0.5, Double(cell.y + 1))
            events += game.advance(Input())
        }
        #expect(events.filter { $0 == .nurseryOpened }.count == 1)
        let room = try #require(game.world.hidden.first { $0.find == .finn }).cell
        #expect(!game.world.isSolid(room.x, room.y))
        game.player.position = Vec2(Double(room.x) + 0.5, Double(room.y + 1))
        #expect(game.advance(Input()).contains(.found(.finn)))
    }

    @Test func steamLiftsHigherThanAJump() {
        var world = World(width: 9, height: 20, fill: .stone)
        for y in 0..<15 { for x in 3...5 { world[x, y] = Tile(.air) } }
        world.vents = [Vent(cell: Cell(4, 14), offset: 0)]
        var game = Game(world: world)
        game.player.position = Vec2(4.5, 15)
        var highest = 15.0
        for _ in 0..<240 { _ = game.advance(Input()); highest = min(highest, game.player.position.y) }
        #expect(highest < 15 - Vent.reach)
    }

    @Test func aSaveThatCannotBeReadIsPutAside() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = SaveStore(directory: folder), aside = folder.appending(path: "kinmyaku.unreadable.save"), old = Data(#"{"version":1,"game":{}}"#.utf8)
        try store.save(Game(world: World(seed: 2)))
        try store.save(Game(world: World(seed: 2)))
        #expect(!FileManager.default.fileExists(atPath: aside.path))
        try FileManager.default.removeItem(at: folder.appending(path: "kinmyaku.previous.save"))
        try old.write(to: folder.appending(path: "kinmyaku.save"))
        #expect(store.load() == nil)
        for _ in 0..<3 { try store.save(Game(world: World(seed: 3))) }
        #expect(try Data(contentsOf: aside) == old && store.load()?.world.seed == 3)
    }

    @Test func damagedSaveFallsBackToThePreviousOne() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = SaveStore(directory: folder)
        #expect(store.load()?.progress == nil)

        var game = Game(world: World(seed: 2))
        game.progress.coins = 10
        try store.save(game)
        game.progress.coins = 20
        try store.save(game)
        #expect(store.load()?.progress.coins == 20)

        let file = folder.appending(path: "kinmyaku.save")
        #expect(try Data(contentsOf: file).count < 60_000)
        try Data("broken".utf8).write(to: file)
        #expect(store.load()?.progress.coins == 10)

        // Saving over a damaged file must not replace the good copy with it.
        game.progress.coins = 30
        try store.save(game)
        try Data("broken".utf8).write(to: file)
        #expect(store.load()?.progress.coins == 10)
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

    @Test func liftGoesOnlyWhereThePlayerHasBeen() {
        var game = Game(world: World(seed: 3))
        game.progress.gold = 100
        let mended = game.make(.lift)
        #expect(mended && game.liftDestinations.isEmpty)
        game.player.position = Vec2(2.5, 62)
        #expect(game.advance(Input()).contains(.reached(.fireAndIce)))
        #expect(game.liftDestinations == [.village, .cedarHalf])
        let up = game.rideLift(to: .village)
        #expect(up && game.isAtSurface)
        _ = run(&game, seconds: 1) { _, _ in Input() }
        #expect(game.isAtSurface && game.liftDestinations == [.cedarHalf, .fireAndIce])
        let down = game.rideLift(to: .fireAndIce)
        let tooFar = game.rideLift(to: .seam)
        #expect(down && !tooFar)
        _ = run(&game, seconds: 1) { _, _ in Input() }
        #expect(game.liftStop == .fireAndIce)
    }

    @Test(arguments: 1...30) func liftRoomsHaveAWayOut(seed: Int) {
        let world = World(seed: UInt64(seed))
        for stop in Layer.allCases.dropFirst(1).map { LiftStop($0) } {
            for x in World.landing {
                #expect(!world.isSolid(x, stop.row) && !world.isSolid(x, stop.row + 1))
                #expect(world[x, stop.floor].material == .bedrock)
            }
            #expect(world[World.landing.upperBound, stop.row + 1].material.requiredPickaxe == 0)
        }
    }

    @Test func seamLeadsHomeAndUnlocksTheLastRepair() {
        var game = Game(world: World(seed: 5))
        game.progress.gold = 1000
        let tooSoon = game.make(.bathhouse)
        #expect(!tooSoon)
        game.player.position = Vec2(20, 302)
        var events = run(&game, seconds: 2) { _, _ in Input() }
        #expect(events.contains(.reached(.seam)) && events.contains(.reached(.redEarth)))
        events = run(&game, seconds: 8) { g, _ in Input(move: Vec2(g.player.position.x > 2.5 ? -1 : 0, 0)) }
        #expect(game.liftDestinations == [.village])
        let home = game.rideLift(to: .village)
        let early = game.make(.shrine)
        #expect(home && !early)
        for repair in Repair.allCases {
            let mended = game.make(repair)
            #expect(mended)
        }
        #expect(game.progress.isFinished && !game.progress.isComplete)
        #expect(game.progress.maxHealth == 7)
    }

    @Test func workshopsUnlockBetterTools() {
        var game = Game(world: World(width: 9, height: 9, fill: .soil))
        game.progress.coins = 100_000
        game.progress.gold = 1000
        var bought = [game.buy(.pickaxe), game.buy(.pickaxe)]
        #expect(bought == [true, false])
        game.progress.reached = Set(LiftStop.allCases)
        for repair in [Repair.workshop, .forge, .toolmaker, .glassworks] { game.make(repair) }
        bought = (0..<5).map { _ in game.buy(.pickaxe) }
        #expect(bought == [true, true, true, true, false])
        #expect(game.progress.price(.pickaxe) == nil)
    }

    @Test func charmsNeedStampsAndSlots() {
        var game = Game(world: World(width: 9, height: 9, fill: .soil))
        game.toggleCharm(.japan)
        #expect(game.progress.charms.isEmpty)
        game.progress.finds = Set(Place.allCases.map(Find.stamp))
        game.toggleCharm(.japan)
        #expect(game.progress.maxHealth == 4)
        game.toggleCharm(.italy)
        #expect(game.progress.charms == [.italy] && game.progress.maxHealth == 3 && game.progress.packCapacity == 20)
        game.toggleCharm(.italy)
        #expect(game.progress.charms.isEmpty)
    }

    @Test func springBootsGiveOneJumpInMidAir() {
        func highest(_ finds: Set<Find>) -> (Double, Int) {
            var game = Game(world: World(width: 9, height: 20, fill: .soil))
            game.progress.finds = finds
            _ = run(&game, seconds: 0.2) { _, _ in Input() }
            var top = 0.0, jumps = 0
            for i in 0..<70 {
                jumps += game.advance(Input(jump: i % 36 < 30)).count { $0 == .jumped }
                top = min(top, game.player.position.y)
            }
            return (top, jumps)
        }
        let (plain, one) = highest([]), (sprung, two) = highest([.ability(.springBoots)])
        #expect(one < two && sprung < plain - 1)
    }

    /// Rises for `hold` seconds with jump held, lets go or not, and returns the top and the seconds in the air.
    private func jump(hold: Double) -> (top: Double, time: Double) {
        var game = Game(world: World(width: 9, height: 20, fill: .soil))
        _ = run(&game, seconds: 0.2) { _, _ in Input() }
        var top = 0.0
        for i in 0..<1_000 {
            let landed = game.advance(Input(jump: Double(i) * Game.step < hold)).contains { if case .landed = $0 { true } else { false } }
            top = min(top, game.player.position.y)
            if landed { return (-top, Double(i) * Game.step) }
        }
        return (-top, .infinity)
    }

    @Test func holdingJumpFallsSlowerAndATapHopsLower() {
        let held = jump(hold: 9), released = jump(hold: 0.36), tapped = jump(hold: 0.05)
        #expect(abs(held.top - released.top) < 0.02)      // the same height, with a longer way down
        #expect(held.time > released.time + 0.05 && held.time < released.time * 1.3)
        #expect(tapped.top < held.top * 0.6 && tapped.time < released.time * 0.7)
    }

    @Test func pressingJumpInALongFallSlowsItWithoutAJolt() {
        var world = World(width: 9, height: 90, fill: .soil)
        for y in 0..<80 { for x in 1...7 { world[x, y] = Tile(.air) } }
        var game = Game(world: world)
        game.player.position = Vec2(4.5, 1)
        _ = run(&game, seconds: 1) { _, _ in Input() }
        #expect(game.player.velocity.y == Feel.topFall)
        var speed = game.player.velocity.y
        for _ in 0..<60 {
            _ = game.advance(Input(jump: true))
            #expect(abs(game.player.velocity.y - speed) < 1)
            speed = game.player.velocity.y
        }
        #expect(speed == Feel.topFloat)
    }

    @Test func holdingJumpDoesNotSlowASlideOrCarryOverSteam() {
        var world = World(width: 9, height: 60, fill: .stone)
        for y in 0..<50 { for x in 3...5 { world[x, y] = Tile(.air) } }
        var game = Game(world: world)
        game.player.position = Vec2(5.5, 10)
        _ = run(&game, seconds: 1) { _, _ in Input(move: Vec2(0.4, 0), jump: true) }
        #expect(game.player.velocity.y <= Feel.topSlide)

        world.vents = [Vent(cell: Cell(4, 49), offset: 0)]
        func highest(jump: Bool) -> Double {
            var game = Game(world: world), top = 50.0
            game.player.position = Vec2(4.5, 50)
            for _ in 0..<240 { _ = game.advance(Input(jump: jump)); top = min(top, game.player.position.y) }
            return top
        }
        #expect(highest(jump: false) < 50 - Vent.reach && highest(jump: true) < 50 - Vent.reach)
    }

    /// A one-tile hole in the ceiling is easy to jump into, from a little to either side.
    @Test(arguments: [4.14, 4.3, 4.5, 4.7, 4.86]) func jumpsSlipRoundCorners(x: Double) {
        var world = World(width: 9, height: 20, fill: .soil)
        for column in 1...7 { for y in 8..<10 { world[column, y] = Tile(.air) } }
        for y in 4..<8 { world[4, y] = Tile(.air) }
        var game = Game(world: world)
        game.player.position = Vec2(x, 10)
        _ = run(&game, seconds: 0.1) { _, _ in Input() }
        var top = 10.0
        for _ in 0..<60 { _ = game.advance(Input(jump: true)); top = min(top, game.player.position.y) }
        #expect(top < 8.5)
        #expect(!game.world.isSolid(Int(game.player.position.x), Int(game.player.position.y - 0.4)))
    }

    @Test func strongPickaxeStrikesThrough() {
        var game = Game(world: World(width: 9, height: 20, fill: .soil))
        game.progress.coins = 100_000
        game.progress.gold = 1000
        game.progress.reached = Set(LiftStop.allCases)
        for repair in [Repair.workshop, .forge] { game.make(repair) }
        for _ in 0..<3 { game.buy(.pickaxe) }
        _ = run(&game, seconds: 0.1) { _, _ in Input() }
        let column = Int(game.player.position.x)
        _ = game.advance(down)
        #expect(!game.world.isSolid(column, 0) && !game.world.isSolid(column, 1) && game.world.isSolid(column, 2))
    }

    @Test func storehouseSendsOneLoadHomeEachTrip() {
        var game = Game(world: World(width: 9, height: 40, fill: .soil))
        game.progress.gold = 100
        game.progress.reached = Set(LiftStop.allCases)
        game.make(.storehouse)
        _ = run(&game, seconds: 2) { _, _ in down }
        game.progress.pack = [.copper: 2]
        let first = game.sendPack()
        game.progress.pack = [.copper: 2]
        let second = game.sendPack()
        #expect(first == 10 && second == 0 && game.progress.packCount == 2)
    }

    @Test func rapaNuiCharmTurnsFallingRocksAside() {
        var world = World(width: 9, height: 12, fill: .soil)
        world[4, 2] = Tile(.boulder)
        world[4, 4] = Tile(.air)
        var game = Game(world: world)
        game.progress.finds = [.stamp(.rapaNui)]
        game.toggleCharm(.rapaNui)
        game.player.position = Vec2(4.5, 5)
        let events = run(&game, seconds: 4) { g, _ in Input(move: Vec2(0, g.world.isSolid(4, 3) ? -1 : 0)) }
        #expect(events.contains(.broke(Cell(4, 4), .boulder)) && !events.contains(.hurt))
    }

    @Test func liftNeverArrivesOverAHole() {
        var world = World(width: 9, height: 20, fill: .soil)
        for x in 3...5 { world[x, 0] = Tile(.air) }
        #expect(!world.isSolid(4, 0))
        let spot = Game(world: world).villageSpot
        #expect(world.isSolid(Int(spot.x), 0))
    }
}
