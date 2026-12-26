import Foundation
import Testing
@testable import GameCore

/// Somebody who does everything at the wrong moment and with the wrong tool, to find what the authors of the places did not think of.
/// `ROUGH=50` tries that many times for each place and set of tools.
struct Rascal {
    var game: Game
    var random: SplitMix64
    private(set) var events: [Event] = []
    private var input = Input(), left = 0, way = 1.0

    init(_ game: Game, seed: UInt64) { (self.game, random) = (game, SplitMix64(seed: seed &* 7919)) }

    static func equip(_ game: inout Game) {
        for tool in Tool.allCases { game.progress.levels[tool] = tool.prices.count }
        game.progress.finds.formUnion(Ability.allCases.map(Find.ability))
        game.progress.hasRocket = true
        game.progress.crackers = Progress.crackerLimit
        game.progress.ropes = Progress.ropeLimit
    }

    /// One step of holding this and that, changed a few times a second.
    mutating func step() {
        if left == 0 {
            left = Int.random(in: 4...110, using: &random)
            if Int.random(in: 0..<5, using: &random) == 0 { way = -way }
            let turn = Int.random(in: 0..<10, using: &random)
            let move = switch turn {
            case 0: Vec2(0, 1)
            case 1: Vec2(0, -1)
            case 2: Vec2(0, 0)
            case 3: Vec2(way * 0.7, -0.7)
            case 4: Vec2(way * 0.7, 0.7)
            default: Vec2(way, 0)
            }
            input = Input(move: move, jump: Int.random(in: 0..<5, using: &random) < 3, tool: Int.random(in: 0..<4, using: &random) == 0, swing: Int.random(in: 0..<4, using: &random) == 0)
            if game.progress.crackers > 0, Int.random(in: 0..<25, using: &random) == 0 { game.lightCracker() }
        }
        left -= 1
        events += game.advance(input)
    }
    mutating func forget() { events = [] }
}

@Suite struct BreakingTests {
    static let tries = ProcessInfo.processInfo.environment["ROUGH"].flatMap(Int.init) ?? 3
    /// Moments that the search for a way home looks at. `REACH=400000` settles what is left open.
    static let reach = ProcessInfo.processInfo.environment["REACH"].flatMap(Int.init) ?? 40_000

    /// What is left after the phone has put the game away.
    static func putAway(_ game: Game) throws -> Game {
        let folder = FileManager.default.temporaryDirectory.appending(path: "rough-\(UUID())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try SaveStore(directory: folder).save(game)
        return try #require(SaveStore(directory: folder).load())
    }

    /// Through each place with nothing and with everything, put away at random moments. She is never in the rock, never leaves its walls, gets home,
    /// and can still do what there is to do.
    @Test(arguments: SidePlace.allCases, [false, true]) func roughPlayBreaksNoPlace(place: SidePlace, isEquipped: Bool) throws {
        var start = PlaceTests.visitor(in: place, seed: 11), reached: Set<Cell> = [], finished = 0
        let folder = try #require(Bundle.module.url(forResource: "Proofs", withExtension: nil))
        let way = try JSONDecoder().decode(String.self, from: Data(contentsOf: folder.appending(path: "place-\(place.rawValue).json")))
        let floor = place.top..<(place.top + place.room.height), columns = place.corner.x..<(place.corner.x + place.room.width)
        for seed in 0..<Self.tries {
            var one = Rascal(start, seed: UInt64(seed * 100 + (isEquipped ? 1 : 0)))
            // She starts somewhere along the right way, with some of it done.
            for letter in way.prefix(way.count * seed / Self.tries) { for _ in 0..<Move.ticks { _ = one.game.advance(Move(letter: letter).input) } }
            if isEquipped { Rascal.equip(&one.game) }
            for step in 0..<(90 * 120) {
                one.game.player.lampLeft = 100
                one.step()
                // Fainting ends in the village.
                if one.game.sidePlace == nil {
                    try #require(one.game.isAtSurface, "\(place) \(seed) \(step): \(one.game.player.position)")
                    one.game.stand(in: place)
                }
                let p = one.game.player.position, cell = RoomSearch.cell(one.game)
                reached.insert(cell)
                guard floor.contains(cell.y), columns.contains(cell.x), !one.game.world.isSolid(cell.x, cell.y) else {
                    Issue.record("\(place) \(seed) \(step): in the rock at \(p)")
                    return
                }
                if Int.random(in: 0..<900, using: &one.random) == 0 {
                    let loaded = try Self.putAway(one.game)
                    #expect(loaded.player.position == p && loaded.promises == one.game.promises, "\(place) \(seed) \(step): moved by a save")
                    one.game = loaded
                    // Whoever asks for help gets some for as long as there is something to do.
                    one.game.progress.assist.hints = true
                    #expect((one.game.roomHint == nil) == one.game.isAwake(place), "\(place) \(seed) \(step): \(one.game.roomHint ?? "no hint")")
                    one.game.progress.assist.hints = false
                }
            }
            if one.game.isAwake(place) { finished += 1 }
            for event in one.events { if case .creature = event { Issue.record("an animal in \(place)") } }
            // Then the way home, without any of the tools' help from the moment she lands.
            var tired = one.game
            for _ in 0..<240 { _ = tired.advance(Input()) }
            guard tired.sidePlace == place else { continue }
            tired.world.hidden = []
            var player = RoomPlayer(tired)
            let isOut = player.reach(.out, exits: Set(place.doorways), limit: Self.reach, digs: 6, hasAir: true)
            #expect(isOut || player.isCutShort, "\(place) \(seed): shut in at \(RoomSearch.cell(tired))")
            if !isOut { print("\(place) \(seed): no way home found from \(RoomSearch.cell(tired)), cut short \(player.isCutShort)") }
        }
        print("\(place) \(isEquipped ? "with everything" : "bare"): \(reached.count) tiles, awake \(finished) of \(Self.tries)")
    }

    /// Somebody puts the game away in the middle of a place, and comes back after an update that brought new places below it.
    @Test(arguments: SidePlace.allCases) func anUpdateInTheMiddleOfAPlaceLosesNothing(place: SidePlace) throws {
        let folder = try #require(Bundle.module.url(forResource: "Proofs", withExtension: nil))
        let way = try JSONDecoder().decode(String.self, from: Data(contentsOf: folder.appending(path: "place-\(place.rawValue).json")))
        for part in 0...12 {
            var game = PlaceTests.visitor(in: place, seed: 5)
            for letter in way.prefix(way.count * part / 12) { for _ in 0..<Move.ticks { _ = game.advance(Move(letter: letter).input) } }
            var saved = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(game)) as? [String: Any])
            var world = try #require(saved["world"] as? [String: Any])
            // As it was when this place was the newest.
            let rows = place.rows.upperBound + SidePlace.gap
            for key in ["tiles", "water"] { world[key] = try #require(Data(base64Encoded: world[key] as! String)).prefix(rows * 40).base64EncodedString() }
            world["height"] = rows
            world["places"] = 0
            saved["world"] = world
            var loaded = try SaveStore.decode(JSONSerialization.data(withJSONObject: ["version": SaveStore.version, "game": saved]))
            #expect(loaded.promises == game.promises && loaded.sidePlace == place && loaded.world.height == World.fullHeight, "\(place) \(part)")
            #expect(place.gates.allSatisfy { loaded.world.isSolid($0.x, $0.y) == game.world.isSolid($0.x, $0.y) }, "\(place) \(part)")
            for seed in place.seeds.indices {
                #expect(place.hatch(of: seed).allSatisfy { loaded.world.isSolid($0.x, $0.y) != game.hasGrown(seed, in: place) }, "\(place) \(part)")
            }
            // The clay is back, so whoever stood in a hole in it is at the entrance. Everybody else is where they were.
            for _ in 0..<240 { _ = loaded.advance(Input()); _ = game.advance(Input()) }
            let cell = RoomSearch.cell(loaded)
            #expect(loaded.sidePlace == game.sidePlace && (cell == RoomSearch.cell(game) || cell == place.doorways[0]) && loaded.player.health == game.player.health, "\(place) \(part): \(cell), not \(RoomSearch.cell(game))")
        }
    }

    /// The same in the mountain, from every stop of the lift, with crackers, the rocket and heavy boots. Every piece of gold and everything hidden
    /// is still somewhere, whatever is blown up, and she is never in the rock.
    @Test(arguments: LiftStop.allCases, Array(1...max(1, tries / 2))) func roughPlayLosesNothingInTheMountain(stop: LiftStop, seed: Int) throws {
        var one = Rascal(Game(world: World(seed: UInt64(seed * 13))), seed: UInt64(stop.rawValue * 10 + seed))
        Rascal.equip(&one.game)
        one.game.progress.repairs = [.lanterns, .lift, .stampOffice]
        _ = one.game.talk(to: .stampOffice)
        one.game.progress.reached = Set(LiftStop.allCases)
        func gold(_ game: Game) -> Int {
            let world = game.world
            return (0..<World.mountainHeight).reduce(0) { sum, y in sum + (0..<world.width).count { world[$0, y].ore == .gold } } + game.progress.pack[.gold, default: 0] + game.progress.gold
                + world.stashes.flatMap(\.ores).count { $0 == .gold }
        }
        func finds(_ game: Game) -> Set<Find> { Set(game.world.hidden.map(\.find)).union(game.progress.finds) }
        let before = (gold: gold(one.game), finds: finds(one.game))
        func goDown() { one.game.player.position = Vec2(Double(World.landing.lowerBound) + 1.5, Double(stop.floor)); one.game.player.velocity = .zero }
        if stop != .village { goDown() }
        for step in 0..<(120 * 120) {
            one.game.player.lampLeft = 100
            if step % 600 == 0 { one.game.progress.crackers = 5 }
            one.step()
            if one.game.isAtSurface, stop != .village { goDown() }
            let cell = RoomSearch.cell(one.game), world = one.game.world
            let isFree = cell.y < 0 || (0..<world.width).contains(cell.x) && !world.isSolid(cell.x, cell.y)
            guard isFree else { Issue.record("\(stop) \(seed) \(step): in the rock at \(cell)"); return }
            guard Int.random(in: 0..<900, using: &one.random) == 0 else { continue }
            let loaded = try Self.putAway(one.game)
            #expect(loaded.player == one.game.player && loaded.progress == one.game.progress && loaded.gear == one.game.gear, "\(stop) \(seed) \(step)")
            #expect(loaded.world.hidden == one.game.world.hidden)
            one.game = loaded
        }
        // Where the wall in front of Finn falls, the gold that was in it is gone. There is far more than anybody needs.
        let hasFinn = one.game.world.nursery != nil
        #expect(gold(one.game) == before.gold || hasFinn && gold(one.game) > Repair.allCases.reduce(0) { $0 + $1.gold } * 3 / 2, "\(stop) \(seed)")
        #expect(finds(one.game).isSuperset(of: before.finds), "\(stop) \(seed)")
    }

    /// Nobody can dig the ground away from under a doorway, a lantern, a painting, a mirror or a seed.
    @Test(arguments: SidePlace.allCases) func whatMattersStandsOnRock(place: SidePlace) {
        let world = World(seed: 11)
        for cell in place.doorways + place.lanterns + place.paintings + place.mirrors {
            let ground = Cell(cell.x, cell.y + 1)
            #expect(world.isSolid(ground.x, ground.y) && !world.canBeDug(ground), "\(place) \(cell)")
        }
    }

    // MARK: The whole story

    /// Every save that anybody has, and a new mountain.
    static let beginnings: [String] = {
        let folder = Bundle.module.url(forResource: "Saves", withExtension: nil)!
        return ["new"] + (try! FileManager.default.contentsOfDirectory(atPath: folder.path)).sorted()
    }()

    /// Everything there is to do, from any save, and after every single step only what was saved goes on.
    @Test(arguments: beginnings) func everyPromiseCanBeKeptFromAnySave(name: String) throws {
        var game: Game
        if name == "new" { game = Game(world: World(seed: 21)) } else {
            let folder = try #require(Bundle.module.url(forResource: "Saves", withExtension: nil))
            game = try SaveStore.decode(Data(contentsOf: folder.appending(path: name)))
        }
        func away() throws {
            let loaded = try Self.putAway(game)
            #expect(loaded.promises == game.promises && loaded.progress == game.progress)
            // Somebody without finds has everything hidden for them again.
            let isSame = loaded.world.hidden == game.world.hidden || game.progress.finds.count < 2
            #expect(isSame, "\(name): \(loaded.world.hidden.count) are hidden instead of \(game.world.hidden.count)")
            game = loaded
        }
        func collect(_ find: HiddenFind) throws {
            game.player.position = Vec2(Double(find.cell.x) + 0.5, Double(find.cell.y + 1))
            game.player.health = game.progress.maxHealth
            game.player.lampLeft = 100
            var events: [Event] = []
            for _ in 0..<3 where !game.progress.finds.contains(find.find) { events += game.advance(Input()) }
            // The old saves were made with a stamp that was never picked up.
            game.world.hidden.removeAll { $0.find == find.find }
            #expect(events.contains(.found(find.find)) || find.find == .stamp(.japan), "\(name): \(find)")
            game.player.position = game.villageSpot
            try away()
        }
        game.progress.reached = Set(LiftStop.allCases)
        for repair in Repair.allCases where repair != .shrine && !game.progress.repairs.contains(repair) {
            game.player.position = game.villageSpot
            game.progress.gold += repair.gold
            let isMade = game.make(repair)
            #expect(isMade, "\(name): \(repair)")
        }
        try away()
        // Asked by everybody, in the street.
        for promise in Promise.allCases {
            #expect(game.hasNews(promise.giver))
            let talk = game.talk(to: promise.giver)
            #expect(talk?.mood == .asks && game.promises.made.contains(promise), "\(name): \(promise)")
            try away()
        }
        for item in game.world.hidden { try collect(item) }
        #expect(game.world.hidden.isEmpty && game.letters.count == Letter.allCases.count)
        for letter in Letter.allCases {
            #expect(game.hasNews(letter.recipient) && game.talk(to: letter.recipient)?.mood == .reads)
            try away()
        }
        // The recordings are of somebody without any tools.
        let folder = try #require(Bundle.module.url(forResource: "Proofs", withExtension: nil))
        let mine = game.progress
        for place in SidePlace.allCases {
            game.progress = Progress()
            game.progress.repairs = mine.repairs
            game.player.position = Vec2(place.door, 0)
            game.player.velocity = .zero
            game.player.grounded = true
            _ = game.rest()
            if !place.isInStreet {
                // The wall in the hall gives way when Finn is there.
                game.progress.finds = [.finn]
                game.player.position = place.home
                for _ in 0..<300 { _ = game.advance(Input()) }
            }
            #expect(game.doorway == .into(place))
            let isIn = game.enter()
            #expect(isIn && game.sidePlace == place)
            // Low water again, as when it was recorded.
            if let tide = place.tide { while (game.time / tide.period).truncatingRemainder(dividingBy: 1) > 0.0001 { game.player.lampLeft = 100; _ = game.advance(Input()) } }
            // The same for the wind that breathes.
            if place.winds.contains(where: \.breathes) { while game.time.truncatingRemainder(dividingBy: Wind.breath) > 0.01 { game.player.lampLeft = 100; _ = game.advance(Input()) } }
            let moves = try JSONDecoder().decode(String.self, from: Data(contentsOf: folder.appending(path: "place-\(place.rawValue).json")))
            for (count, letter) in moves.enumerated() {
                game.player.lampLeft = 100
                for _ in 0..<Move.ticks { _ = game.advance(Move(letter: letter).input) }
                if count % 60 == 59 { try away() }
            }
            for _ in 0..<(90 * 120) where !game.isAwake(place) { _ = game.advance(Input()) }
            #expect(game.isAwake(place), "\(name): \(place)")
            for _ in 0..<60 { _ = game.advance(Input()) }
            var walker = Walker(game: game)
            let door = try #require(place.doorways.min { hypot(Double($0.x) - game.player.position.x, Double($0.y) - game.player.position.y) < hypot(Double($1.x) - game.player.position.x, Double($1.y) - game.player.position.y) })
            try walker.walk(to: Double(door.x) + 0.5)
            game = walker.game
            let isHome = game.enter()
            #expect(isHome && game.isAtSurface == place.isInStreet, "\(name): home from \(place) at \(game.player.position)")
            if !place.isInStreet { game.giveUp() }
            game.progress = mine
            // Without her finds everything was hidden again.
            game.world.hidden = []
            try away()
        }
        for promise in Promise.allCases {
            #expect(game.isDone(promise) && game.hasNews(promise.giver), "\(name): \(promise)")
            let coins = game.progress.coins, talk = game.talk(to: promise.giver)
            #expect(talk?.mood == .thanks && game.progress.coins == coins + promise.reward)
            try away()
            #expect(!game.hasNews(promise.giver) && game.talk(to: promise.giver) == nil)
        }
        #expect(!Repair.allCases.contains(where: game.hasNews))
        game.progress.gold += Repair.shrine.gold
        let isMended = game.make(.shrine)
        #expect(isMended && game.progress.isFinished)
        try away()
        print("\(name): all kept")
    }

    /// Letters fall where the ground can be stood on and dug to, also in a mountain that somebody has been digging in for a long time.
    @Test(arguments: 1...60) func lettersAreNeverOutOfReach(seed: Int) throws {
        var game = Game(world: World(seed: UInt64(seed))), random = SplitMix64(seed: UInt64(seed))
        for _ in 0..<2_500 {
            let cell = Cell(Int.random(in: 1..<39, using: &random), Int.random(in: 2..<299, using: &random))
            if game.world.canBeDug(cell) { game.world[cell.x, cell.y] = Tile(.air) }
        }
        game.progress.repairs = [.stampOffice]
        _ = game.talk(to: .stampOffice)
        let world = game.world
        for item in world.hidden {
            guard case .letter(let letter) = item.find else { continue }
            #expect(!world.hidesFinn(item.cell) && !world.isInRoom(item.cell.x, item.cell.y), "\(seed): \(letter)")
            // A way on foot from the hatch through anything that the best pickaxe opens.
            var seen: Set<Cell> = [], edge = World.mouth.map { Cell($0, 0) }
            while let cell = edge.popLast(), !seen.contains(item.cell) {
                guard (0..<40).contains(cell.x), (0..<World.mountainHeight).contains(cell.y), !seen.contains(cell) else { continue }
                guard !world.isSolid(cell.x, cell.y) || world.canBeDug(cell) else { continue }
                seen.insert(cell)
                edge += [Cell(cell.x, cell.y - 1), Cell(cell.x - 1, cell.y), Cell(cell.x + 1, cell.y), Cell(cell.x, cell.y + 1)]
            }
            #expect(seen.contains(item.cell), "\(seed): \(letter) at \(item.cell)")
        }
    }
}
