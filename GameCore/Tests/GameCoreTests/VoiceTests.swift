import Foundation
import Testing
@testable import GameCore

struct VoiceTests {
    private func stand(_ game: inout Game, _ x: Int, _ floor: Int) {
        for y in (floor - 2)..<floor { game.world[x, y] = Tile(.air) }
        game.world[x, floor] = Tile(.clay)
        game.player.position = Vec2(Double(x) + 0.5, Double(floor))
    }

    private func dig(_ game: inout Game, _ move: Vec2, for seconds: Double = 20) -> [Event] {
        var events: [Event] = []
        for _ in 0..<Int(seconds * 120) where !events.contains(.nurseryOpened) { events += game.advance(Input(move: move)) }
        return events
    }

    /// Through either wall, the ceiling or the floor. She never ends up inside the rock, and he is found by walking to him.
    @Test(arguments: [(-4, 0, 1.0, 0.0), (4, 0, -1.0, 0.0), (0, -4, 0.0, 1.0), (2, 1, 0.0, -1.0)], 1...12)
    func theWallFallsWhereverSheBreaksIn(way: (x: Int, y: Int, right: Double, down: Double), seed: Int) throws {
        var game = Game(world: World(seed: UInt64(seed)))
        let voice = try #require(game.world.voice)
        for y in 19...28 { for x in max(voice.x - 5, 0)...min(voice.x + 5, 39) { game.world[x, y] = Tile(.soil) } }
        stand(&game, voice.x + way.x, voice.y + 1 + way.y)
        if way.down < 0 { game.world[voice.x + way.x, voice.y] = Tile(.soil) }
        let events = dig(&game, Vec2(way.right, way.down))
        #expect(events.count { $0 == .nurseryOpened } == 1)
        #expect(game.world.nursery == voice && game.world.voice == nil && !game.progress.finds.contains(.finn))
        let feet = game.player.position
        for y in [feet.y - 0.01, feet.y - Player.height + 0.01] { for x in [feet.x - Player.halfWidth + 0.01, feet.x + Player.halfWidth - 0.01] {
            #expect(!game.world.isSolid(Int(x), Int(y.rounded(.down))))
        } }
        var found = false
        for _ in 0..<(8 * 120) where !found {
            let away = Double(voice.x) + 0.5 - game.player.position.x
            found = game.advance(Input(move: Vec2(away < 0 ? -1 : 1, 0))).contains(.found(.finn))
        }
        #expect(found)
    }

    /// From the place in the test menu, digging toward the voice is enough: nothing else has to be known.
    @Test func followingTheVoiceFindsHim() throws {
        var game = try #require(Warp.beforeFinn.game())
        let voice = try #require(game.world.voice), way = Double(voice.x) + 0.5 < game.player.position.x ? -1.0 : 1.0
        var ears = Voice(), heard: Double?, opened: Double?
        for step in 0..<(90 * 120) where opened == nil {
            let events = game.advance(Input(move: Vec2(heard == nil ? 0 : way, 0)))
            if step % 2 == 0, ears.update(1.0 / 60, game) != nil, heard == nil { heard = game.time }
            if events.contains(.nurseryOpened) { opened = game.time }
        }
        #expect(try #require(heard) < 4)
        #expect(try #require(opened) < 60)
    }

    @Test func nothingIsTooHardForHerThere() throws {
        var game = Game(world: World(seed: 3))
        let voice = try #require(game.world.voice)
        for y in 21...24 { for x in (voice.x - 3)...(voice.x + 3) { game.world[x, y] = Tile(.hardRock) } }
        stand(&game, voice.x - 4, voice.y + 1)
        #expect(dig(&game, Vec2(1, 0)).contains(.nurseryOpened))
    }

    /// His jars stand there only once he is found, can be reached, come in their order, and survive a save.
    @Test(arguments: 1...20) func hisJarsWaitUntilHeIsFound(seed: Int) throws {
        var game = Game(world: World(seed: UInt64(seed)))
        #expect(game.world.stashes.filter(\.isFinns).isEmpty)
        game.hideFinnsJars()
        #expect(game.world.stashes.filter(\.isFinns).isEmpty)
        let before = game.world.stashes
        game.world.openNursery()
        let finn = try #require(game.world.nursery)
        game.player.position = Vec2(Double(finn.x) + 0.5, Double(finn.y + 1))
        _ = game.advance(Input())
        let jars = game.world.stashes.filter(\.isFinns)
        #expect(jars.count == 10 && Array(game.world.stashes.prefix(before.count)) == before)
        #expect(Set(game.world.stashes.map(\.cell)).count == game.world.stashes.count)
        for layer in Layer.allCases { #expect(jars.filter { Layer.at(depth: $0.cell.y) == layer }.count == 2) }
        #expect(jars.allSatisfy { game.world.canStand($0) })
        // From the last to the first, and still in their order. Half way the game is put away.
        var found: [Keepsake] = []
        for (count, jar) in jars.reversed().enumerated() {
            game.player.position = Vec2(Double(jar.cell.x) + 0.5, Double(jar.cell.y + 1))
            for case .found(.keepsake(let keepsake)) in game.advance(Input()) { found.append(keepsake) }
            if count == 4 {
                game = try JSONDecoder().decode(Game.self, from: JSONEncoder().encode(game))
                game.settlePlaces()
                #expect(game.world.stashes.filter(\.isFinns).count == 5)
            }
        }
        #expect(found == Keepsake.allCases)
        game.settlePlaces()
        #expect(game.world.stashes.filter(\.isFinns).isEmpty)
    }

    @Test func aGameInWhichHeWasFoundLongAgoGetsHisJars() throws {
        var game = Game(world: World(seed: 5))
        game.progress.finds = [.finn]
        game.settlePlaces()
        #expect(game.world.stashes.filter(\.isFinns).count == 10)
        for keepsake in Keepsake.allCases { #expect(keepsake.title.count <= 24 && keepsake.detail.count <= 70 && !keepsake.detail.contains("—")) }
    }

    /// One comes every few minutes under the ground, one in ten is worth something, and none before he is found.
    @Test func handsHerPebbles() throws {
        #expect(Pebble.words.count == 10 && Pebble.words.allSatisfy { $0.count <= 70 && !$0.contains("—") })
        for isFound in [false, true] {
            var game = try #require(Warp.finnsJars.game())
            if !isFound { game.progress.finds.remove(.finn) }
            game.world.stashes = []
            var numbers: [Int] = [], gems = 0
            for _ in 0..<(1650 * 120) {
                game.player.lampLeft = 100
                game.player.health = game.progress.maxHealth
                for event in game.advance(Input()) {
                    if case .handedPebble(let number) = event { numbers.append(number) }
                    if case .collected = event { gems += 1 }
                }
            }
            #expect(isFound ? numbers.count == 10 && Set(numbers.map(Pebble.words(for:))).count == 10 && gems == 1 : numbers.isEmpty)
        }
    }

    @Test func theWarpStandsNextToAJar() throws {
        var game = try #require(Warp.finnsJars.game())
        let jar = try #require(game.world.stashes.filter(\.isFinns).first).cell
        var pointing = Pointing(), hasSaidIt = false, events: [Event] = []
        for _ in 0..<180 {
            hasSaidIt = pointing.update(Game.step, game, canSpeak: true) || hasSaidIt
            events += game.advance(Input(move: Vec2(Double(jar.x) + 0.5 < game.player.position.x ? -1 : 1, 0)))
        }
        #expect(hasSaidIt && events.contains(.found(.keepsake(.sock))))
    }

    @Test func pointsAtWhatIsShutAndDoesNotNag() throws {
        var game = Game(world: World(seed: 3))
        let stash = try #require(game.world.stashes.first).cell
        game.player.position = Vec2(Double(stash.x) + 1.5, Double(stash.y + 1))
        func watch(_ pointing: inout Pointing, canSpeak: Bool = true) -> Int { (0..<(60 * 60)).count { _ in pointing.update(1.0 / 60, game, canSpeak: canSpeak) } }
        var pointing = Pointing()
        // Nobody points before he has been found.
        #expect(watch(&pointing) == 0 && pointing.target == nil)
        game.progress.finds = [.finn]
        #expect(!pointing.update(0.1, game, canSpeak: false) && pointing.target != nil)
        let times = watch(&pointing)
        #expect(times > 0 && times % 3 == 0 && pointing.target == nil)
        // Nor in the village.
        game.player.position = Vec2(10, 0)
        pointing = Pointing()
        #expect(watch(&pointing) == 0)
    }

    @Test func callsMoreOftenFromCloseBy() throws {
        var game = Game(world: World(seed: 3))
        let place = try #require(game.world.voice)
        func calls(_ x: Double, _ y: Double, seconds: Double = 120) -> [Voice.Call] {
            var voice = Voice(), calls: [Voice.Call] = []
            game.player.position = Vec2(x, y)
            for _ in 0..<Int(seconds * 60) { if let call = voice.update(1.0 / 60, game) { calls.append(call) } }
            return calls
        }
        let side = place.x < 20 ? 1.0 : -1.0
        let far = calls(Double(place.x) + side * 24, 18), near = calls(Double(place.x) + side * 5, 25)
        #expect((4...7).contains(far.count) && near.count > 2 * far.count)
        #expect(far[0].nearness < 0.1 && near[0].nearness > 0.8)
        // Not in the village, not in another layer, and not once he is there to be seen.
        #expect(calls(20, 0).isEmpty && calls(20, 45).isEmpty)
        game.world.openNursery()
        #expect(calls(20, 18).isEmpty)
    }

    /// Whoever goes down through the first layer hears him, whichever side he is on.
    @Test(arguments: 1...20) func nobodyPassesOutOfHearing(seed: Int) throws {
        var game = Game(world: World(seed: UInt64(seed)))
        for x in [1.5, 20, 38.5] {
            var voice = Voice()
            game.player.position = Vec2(x, 22)
            #expect((0..<240).contains { _ in voice.update(1.0 / 60, game) != nil })
        }
    }

    /// Saves from before he could be found early, dug up or not.
    @Test func anOlderSaveHasHimToo() throws {
        let game = Game(world: World(seed: 9))
        func reload(_ change: (inout [String: Any]) -> Void) throws -> World {
            var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(game.world)) as! [String: Any]
            change(&saved)
            return try JSONDecoder().decode(World.self, from: JSONSerialization.data(withJSONObject: saved))
        }
        #expect(try reload { $0["voice"] = nil }.voice == game.world.voice)
        #expect(try reload { $0["voice"] = nil; $0["nursery"] = ["x": 6, "y": 24] }.voice == nil)
        var opened = game.world
        opened.openNursery()
        let copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(opened))
        #expect(copy.voice == nil && copy.nursery == game.world.voice)
    }

    /// How whole the rock around him is in a new mountain.
    @Test func sleepsBehindSolidRock() {
        let harms = (1...300).map { seed in
            let world = World(seed: UInt64(seed)), voice = world.voice!
            return (21...24).reduce(0) { sum, y in ((voice.x - 3)...(voice.x + 3)).reduce(sum) { $0 + (world.isSolid($1, y) ? 0 : 1) } }
        }
        #expect(harms.count { $0 == 0 } > 200, "\(harms.sorted().suffix(60))")
    }
}
