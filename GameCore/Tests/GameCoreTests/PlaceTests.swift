import Foundation
import Testing
@testable import GameCore

/// Somebody who walks through a place in a straight line, digs what is in the way and jumps up the steps, and writes down every move.
struct Walker {
    var game: Game
    private(set) var moves: [Move] = []
    /// What the paintings on the way told.
    private(set) var seen: Set<String> = []

    init(game: Game) { self.game = game }

    mutating func go(_ move: Move) {
        moves.append(move)
        for _ in 0..<Move.ticks {
            for event in game.advance(move.input) { #expect(event != .hurt && event != .fainted) }
            if let tale = game.painting?.lines { seen.formUnion(tale) }
        }
    }

    /// Walks until she is within half a tile, and jumps over the hole if there is one.
    mutating func walk(to x: Double, jumping gap: ClosedRange<Double>? = nil) throws {
        var last = -1.0
        for _ in 0..<600 {
            let off = x - game.player.position.x
            if abs(off) < 0.45 { for _ in 0..<6 { go(Move()) }; return }
            let ahead = Move(x: off > 0 ? 1 : -1), isStuck = abs(game.player.position.x - last) < 0.02
            last = game.player.position.x
            // Up a step, but not while there is something to dig.
            go(Move(x: ahead.x, jump: gap?.contains(last) ?? (isStuck && game.digTarget(ahead.input) == nil)))
        }
        Issue.record("stuck at \(RoomSearch.cell(game)) on the way to \(x)")
        throw CancellationError()
    }

    /// With `WRITE_PROOFS=folder` this is the way that `canBeSolvedAndLeft` plays back.
    func record(_ place: SidePlace) throws {
        guard let folder = RoomTests.environment["WRITE_PROOFS"] else { return }
        try JSONEncoder().encode(String(moves.map(\.letter))).write(to: URL(filePath: folder).appending(path: "place-\(place.rawValue).json"))
    }
}

/// The places beside the mountain, and what people in the village ask for.
@Suite struct PlaceTests {
    /// A mountain with somebody at the entrance of a place, with nothing but what everyone starts with.
    static func visitor(in place: SidePlace, seed: UInt64 = 7) -> Game {
        var game = Game(world: World(seed: seed))
        game.progress.repairs = [place.opener]
        if place == .finnsDoors {
            game.progress.finds = [.finn]
            game.world.opened.append(Game.finnsWay)
        }
        game.player.lampLeft = 100_000
        game.world.hidden = []
        game.stand(in: place)
        return game
    }

    private func porch(_ place: SidePlace) -> Set<Cell> { Set(place.doorways) }

    private func setting(_ goal: Cell, _ game: Game) -> Game {
        var game = game
        game.world.hidden = [HiddenFind(find: .finn, cell: goal)]
        return game
    }

    @Test(arguments: SidePlace.allCases) func isWellFormed(place: SidePlace) throws {
        let room = place.room
        #expect(room.name == place.rawValue && room.width <= 40 && room.height <= SidePlace.mostRows)
        #expect(room.rows.allSatisfy { $0.count == room.width && $0.first == "#" && $0.last == "#" })
        #expect(room.rows.first!.allSatisfy { $0 == "#" } && room.rows.last!.allSatisfy { $0 == "#" }, "its shell has to be shut")
        #expect(!place.doorways.isEmpty && place.paintings.count == place.tales.count)
        #expect((place.top - 324) % 12 == 0, "the distant views and the openings in the walls have to meet")
        let world = World(seed: 3)
        #expect(world.height == World.fullHeight)
        for cell in place.doorways + place.lanterns + place.paintings {
            #expect(!world.isSolid(cell.x, cell.y) && world[cell.x, cell.y - 1].material != .bedrock && world.isSolid(cell.x, cell.y + 1), "\(cell)")
        }
        #expect(place.gates.allSatisfy { world.isSolid($0.x, $0.y) })
    }

    // The long search needs `ROOMS=1`, as for the rooms. With `WRITE_PROOFS=folder` it writes what the quick test plays back.

    /// A recorded way in at the doorway, to every lantern and every painting, and out, with no tools and nothing bought.
    @Test(arguments: SidePlace.allCases) func canBeSolvedAndLeft(place: SidePlace) throws {
        let folder = try #require(Bundle.module.url(forResource: "Proofs", withExtension: nil))
        let moves = try JSONDecoder().decode(String.self, from: Data(contentsOf: folder.appending(path: "place-\(place.rawValue).json")))
        var game = Self.visitor(in: place), seen: Set<String> = []
        #expect(game.sidePlace == place && game.doorway == .home(from: place))
        for letter in moves { for _ in 0..<Move.ticks {
            for event in game.advance(Move(letter: letter).input) { #expect(event != .hurt && event != .fainted) }
            if let tale = game.painting?.lines { seen.formUnion(tale) }
        } }
        // The water takes its time.
        for _ in 0..<(90 * 120) where !game.isAwake(place) { _ = game.advance(Input()) }
        #expect(game.isAwake(place) && (place.gates + place.plugs).allSatisfy { !game.world.isSolid($0.x, $0.y) })
        #expect(seen == Set(place.tales.joined()))
        for _ in 0..<60 { _ = game.advance(Input()) }
        let isHome = game.enter()
        #expect(isHome && game.isAtSurface == place.isInStreet && abs(game.player.position.x - place.door) < 0.1)
    }

    /// A phone can put the game away at any moment. So the whole way through is played again, and every two seconds only what was saved goes on.
    @Test(arguments: SidePlace.allCases) func canBePutAwayAtAnyMoment(place: SidePlace) throws {
        let folder = try #require(Bundle.module.url(forResource: "Proofs", withExtension: nil))
        let moves = try JSONDecoder().decode(String.self, from: Data(contentsOf: folder.appending(path: "place-\(place.rawValue).json")))
        let spot = FileManager.default.temporaryDirectory.appending(path: "away-\(UUID())")
        try FileManager.default.createDirectory(at: spot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: spot) }
        let store = SaveStore(directory: spot)
        var game = Self.visitor(in: place)
        for (count, letter) in moves.enumerated() {
            for _ in 0..<Move.ticks { _ = game.advance(Move(letter: letter).input) }
            guard count % 24 == 23 else { continue }
            try store.save(game)
            let loaded = try #require(store.load())
            #expect(loaded.player.position == game.player.position && loaded.promises == game.promises && loaded.time == game.time, "after \(count) moves")
            #expect((place.plugs + place.gates).allSatisfy { loaded.world.isSolid($0.x, $0.y) == game.world.isSolid($0.x, $0.y) })
            game = loaded
        }
        for _ in 0..<(90 * 120) where !game.isAwake(place) { _ = game.advance(Input()) }
        #expect(game.isAwake(place) && game.doorway == .home(from: place))
    }

    /// Every door opens for Finn alone, and there is no way to be shut in behind one.
    @Test func finnsDoorsDoAsTheyAreTold() throws {
        let place = SidePlace.finnsDoors
        #expect(place.finnsDoors.map(\.count) == [3, 2, 1])
        // Without him the wall in the hall is a wall.
        var alone = Game(world: World(seed: 7))
        alone.player.position = place.home
        for _ in 0..<600 { _ = alone.advance(Input()) }
        #expect(!alone.isFinnsWayOpen && alone.doorway == nil && alone.unopenedWay == nil)

        var hall = try #require(Warp.place(.finnsDoors).game()), pointing = Pointing(), words = 0, opened = 0
        #expect(!hall.isAtSurface && hall.sidePlace == nil && hall.doorway == nil && !hall.isFinnsWayOpen)
        for _ in 0..<(8 * 120) where hall.doorway == nil {
            if pointing.update(Game.step, hall, canSpeak: true) { words += 1 }
            let far = place.home.x - hall.player.position.x
            opened += hall.advance(Input(move: Vec2(abs(far) > 0.3 ? 1 : 0, 0))).count { $0 == .obeyed(Game.finnsWay) }
        }
        #expect(hall.doorway == .into(place) && words > 0 && opened == 1 && hall.isOpen(place))
        // It stays open in a save.
        hall = try JSONDecoder().decode(Game.self, from: JSONEncoder().encode(hall))
        hall.settlePlaces()
        let isIn = hall.enter()
        #expect(isIn && hall.sidePlace == place)

        var walker = Walker(game: Self.visitor(in: place))
        for door in place.finnsDoors {
            try walker.walk(to: Double(door[0].x) - 0.9)
            // Long enough to begin again after a save.
            for _ in 0..<44 { walker.go(Move()) }
            #expect(!door.contains { walker.game.world.isSolid($0.x, $0.y) })
        }
        #expect(!walker.game.isAwake(place))
        try walker.walk(to: Double(place.gift!.x) + 0.5)
        #expect(walker.game.isAwake(place))
        try walker.walk(to: Double(place.doorways[0].x) + 0.5)
        #expect(walker.game.doorway == .home(from: place) && walker.seen == Set(place.tales.joined()))
        try walker.record(place)
    }

    @Test(.enabled(if: RoomTests.isSearching), arguments: [SidePlace.lanternPath]) func findsAWay(place: SidePlace) throws {
        var player = RoomPlayer(Self.visitor(in: place))
        for goal in place.lanterns + place.paintings {
            if place.lanterns.contains(goal), player.game.isLit(goal, in: place) { continue }
            player = RoomPlayer(setting(goal, player.game), after: player.moves)
            let isFound = player.reach(.prize, exits: porch(place), limit: 400_000)
            try #require(isFound, "no way to \(goal)")
            // Firm ground, for the painting.
            for _ in 0..<6 { player.wait() }
        }
        let isOut = player.reach(.out, exits: porch(place), limit: 400_000)
        try #require(isOut, "no way out")
        for _ in 0..<6 { player.wait() }
        if let folder = RoomTests.environment["WRITE_PROOFS"] {
            try JSONEncoder().encode(String(player.moves.map(\.letter))).write(to: URL(filePath: folder).appending(path: "place-\(place.rawValue).json"))
        }
    }

    /// Wherever somebody can get to, there is a way back to a doorway with the gate shut and open.
    @Test(.enabled(if: RoomTests.isSearching), arguments: [SidePlace.lanternPath], [false, true]) func neverTrapsAnyone(place: SidePlace, isLit: Bool) {
        var game = Self.visitor(in: place)
        if isLit {
            game.promises.lit[place] = Set(place.lanterns.indices)
            if place.source != nil { game.promises.springs = [place] }
            game.settlePlaces()
        }
        var search = RoomSearch(goal: .everything, exits: porch(place), limit: 400_000)
        _ = search.run(from: game)
        #expect(search.isExhausted)
        var places: Set<Cell> = []
        for stray in search.strays() where places.insert(RoomSearch.cell(search.game(stray))).inserted {
            var player = RoomPlayer(search.game(stray))
            let isOut = player.reach(.out, exits: porch(place), limit: 400_000)
            #expect(isOut, "shut in at \(RoomSearch.cell(search.game(stray)))")
            if places.count > 12 { break }
        }
    }

    /// Running water makes every moment a new one, which is too much for a search. So somebody simply walks the way down, step by step.
    /// The basins hang one below the other, and the way on from each is through its clay. So starting beside each piece of clay shows that nobody is shut in.
    @Test(arguments: 0...3) func theSpringTrapsNobody(start: Int) throws {
        let place = SidePlace.hotSpring, clay = place.plugs
        var walker = Walker(game: Self.visitor(in: place))
        func beside(_ cell: Cell, _ side: Double) -> Double { Double(cell.x) + 0.5 + side }
        let holes = [beside(clay[0], -5), beside(clay[1], 5.5)]
        if start > 0 {
            let cell = clay[start - 1]
            // The far side of the first two, and of the last the side where she lands.
            walker.game.player.position = Vec2(beside(cell, 1), Double(cell.y + 1))
        }
        if start == 0 {
            try walker.walk(to: beside(clay[0], -8))
            try walker.walk(to: beside(clay[0], 1), jumping: (holes[0] - 1.6)...(holes[0] + 1))
        }
        if start < 2 {
            try walker.walk(to: holes[0])
            for _ in 0..<12 { walker.go(Move()) }
            try walker.walk(to: beside(clay[1], 1))
        }
        if start < 3 {
            try walker.walk(to: holes[1])
            for _ in 0..<12 { walker.go(Move()) }
        }
        try walker.walk(to: beside(clay[2], -1))
        try walker.walk(to: beside(place.paintings[0], 0))
        try walker.walk(to: beside(place.doorways[0], 0))
        #expect(walker.game.doorway == .home(from: place) && (start > 0 || walker.game.openPlugs(in: place) == 3))
        #expect(start > 0 || walker.seen == Set(place.tales.joined()))
        if start == 0 { try walker.record(place) }
    }

    /// The fire comes after her as she opens the doors. Then the boards slide open, and she can go home from the hall or from where she came in.
    /// Starting in every room with all doors shut shows that nobody is shut in, up or down.
    @Test(arguments: [-1, 0, 1, 2, 3], [false, true]) func theKilnTrapsNobody(start: Int, isGoingUp: Bool) throws {
        let place = SidePlace.climbingKiln, hall = place.paintings[0], entrance = place.doorways[0]
        var walker = Walker(game: Self.visitor(in: place))
        func middle(_ cell: Cell) -> Double { Double(cell.x) + 0.5 }
        if start >= 0 {
            let hearth = place.lanterns[start]
            walker.game.player.position = Vec2(middle(hearth), Double(hearth.y + 1))
        }
        if isGoingUp {
            // From higher up she has to go down to the first hearth before the boards open.
            try walker.walk(to: middle(place.lanterns[3]))
            try walker.walk(to: middle(place.lanterns[0]))
            for _ in 0..<150 where !walker.game.isAwake(place) { walker.go(Move()) }
            try walker.walk(to: middle(hall))
        }
        try walker.walk(to: middle(entrance))
        #expect(walker.game.doorway == .home(from: place) && walker.game.isAwake(place) == isGoingUp)
        #expect(!isGoingUp || walker.seen == Set(place.tales.joined()))
        if start == -1, isGoingUp { try walker.record(place) }
    }

    /// In at low water, up at high water, and home from the hall. And back again to where she came in, at low water once more.
    @Test(arguments: [0.0, 13, 26, 39], [false, true]) func theTideLetsHerThrough(late: Double, isGoingBack: Bool) throws {
        let place = SidePlace.tideCave, tide = try #require(place.tide), left = Double(place.corner.x), top = Double(place.top)
        var walker = Walker(game: Self.visitor(in: place))
        func wait(until isRight: (Double) -> Bool) { for _ in 0..<(45 * 12) where !isRight(tide.fullness(at: walker.game.time)) { walker.go(Move()) } }
        /// Waits on the ground until the water comes, and then stays at the surface with strokes of the arms until she can climb out on one side.
        func rise(to row: Double, toward x: Int) {
            for count in 0..<(45 * 12) where walker.game.player.position.y > top + row + 0.01 || !walker.game.player.grounded {
                let player = walker.game.player, isHigh = player.position.y < top + row + 1.5
                walker.go(Move(x: isHigh ? x : 0, jump: player.isSwimming && count % 2 == 0))
            }
        }
        for _ in 0..<Int(late * 12) { walker.go(Move()) }
        try walker.walk(to: left + 5.5)
        wait { $0 == 0 }
        // Between the two ledges, and down.
        try walker.walk(to: left + 13)
        for _ in 0..<18 { walker.go(Move()) }
        try walker.walk(to: left + 26.5)
        #expect(walker.game.player.position.y > top + 24)
        rise(to: 10, toward: 1)
        try walker.walk(to: Double(place.lanterns[0].x) + 0.5)
        #expect(walker.game.isAwake(place) && walker.game.isDone(.tide))
        if isGoingBack {
            wait { $0 == 0 }
            try walker.walk(to: left + 13)
            rise(to: 10, toward: -1)
            try walker.walk(to: Double(place.doorways[0].x) + 0.5)
        } else { try walker.walk(to: Double(place.doorways[1].x) + 0.5) }
        #expect(walker.game.doorway == .home(from: place) && walker.seen == Set(place.tales.joined()))
        if late == 0, !isGoingBack { try walker.record(place) }
    }

    @Test func theTideTurnsAndNeverReachesTheShrine() throws {
        let place = SidePlace.tideCave, tide = try #require(place.tide)
        var game = Self.visitor(in: place), turns: [Bool] = []
        for _ in 0..<(80 * 120) {
            for case .tideTurned(let isRising) in game.advance(Input()) { turns.append(isRising) }
            #expect((place.doorways + place.lanterns + place.paintings).allSatisfy { game.world.water($0.x, $0.y) == 0 })
        }
        #expect(turns == [false, true, false, true] || turns == [false, true, false])
        // It stands still long enough for the way along the bottom.
        let still = stride(from: 0, to: tide.period, by: 0.1).count { tide.fullness(at: $0) == 0 }
        #expect(still >= 90)
    }

    @Test func lanternsBurnForGoodAndFillTheLamp() throws {
        let place = SidePlace.lanternPath
        var game = Self.visitor(in: place), events: [Event] = []
        for lantern in place.lanterns {
            game.player.position = Vec2(Double(lantern.x) + 0.5, Double(lantern.y + 1))
            game.player.lampLeft = 1
            events += game.advance(Input()) + game.advance(Input())
            #expect(game.player.lampLeft > game.progress.lampSeconds - 1)
        }
        #expect(events.compactMap { if case .lit(_, let left) = $0 { left } else { nil } } == [4, 3, 2, 1, 0])
        #expect(events.contains(.gateOpened(place)))
        let copy = try JSONDecoder().decode(Game.self, from: JSONEncoder().encode(game))
        #expect(copy.promises == game.promises && copy.isGateOpen(in: place) && !copy.world.isSolid(place.gates[0].x, place.gates[0].y))
    }

    /// The fire waits at a shut door, takes the open ones by itself, and is not lit by hand higher up.
    @Test func theFireClimbsThroughOpenDoors() throws {
        let place = SidePlace.climbingKiln, hearths = place.lanterns
        var game = Self.visitor(in: place), events: [Event] = []
        #expect(place.isKiln && hearths.count == 4 && place.plugs.count == 3 && game.progress(of: .kiln) == (0, 4))
        func stand(at cell: Cell) { game.player.position = Vec2(Double(cell.x) + 0.5, Double(cell.y + 1)) }
        func wait(_ seconds: Double) { for _ in 0..<Int(seconds * 120) { events += game.advance(Input()) } }
        func open(_ door: Int) { let cell = place.plugs[2 - door]; game.world[cell.x, cell.y] = Tile(.air) }
        stand(at: hearths[1])
        wait(1)
        #expect(game.progress(of: .kiln).done == 0)
        // The second door is open before there is any fire, and the third is still shut.
        open(1)
        stand(at: hearths[3])
        wait(10)
        #expect(game.progress(of: .kiln).done == 1)
        open(0)
        wait(10)
        #expect(game.progress(of: .kiln).done == 3 && !game.isAwake(place) && game.world.isSolid(place.gates[0].x, place.gates[0].y))
        open(2)
        wait(5)
        #expect(game.isDone(.kiln) && game.isAwake(place) && !game.world.isSolid(place.gates[0].x, place.gates[0].y))
        #expect(events.count { $0 == .gateOpened(place) } == 1)
    }

    /// In whatever order the clay goes, the bath fills, never spills over, and is still full in a loaded game.
    @Test(arguments: [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]) func theBathAlwaysFills(order: [Int]) throws {
        let place = SidePlace.hotSpring, brim = place.bath[0].y
        var game = Self.visitor(in: place), returned: [Double] = []
        #expect(game.progress(of: .spring) == (0, 3) && !game.isAwake(place))
        func wait(_ seconds: Double) { for _ in 0..<Int(seconds * 120) { if game.advance(Input()).contains(.springReturned(place)) { returned.append(game.time) } } }
        for (count, index) in order.enumerated() {
            let cell = place.plugs[index]
            game.world[cell.x, cell.y] = Tile(.air)
            game.world.disturb(cell)
            #expect(game.progress(of: .spring) == (min(count + 1, 2), 3))
            wait(20)
            #expect((3...15).allSatisfy { game.world.water($0, brim - 2) == 0 }, "nothing floods")
        }
        wait(60)
        #expect(returned.count == 1 && game.isAwake(place) && game.isDone(.spring))
        #expect(place.bath.allSatisfy { game.world.water($0.x, $0.y) >= World.fullWater - 2 })
        let above = (3...15).map { game.world.water($0, brim - 1) }
        #expect(above.allSatisfy { $0 < 8 }, "\(above)")
        let copy = try JSONDecoder().decode(Game.self, from: JSONEncoder().encode(game))
        #expect(copy.promises == game.promises)
        // Built again from the drawing, it is as she left it.
        var fresh = Self.visitor(in: place)
        fresh.promises = game.promises
        fresh.settlePlaces()
        #expect(fresh.openPlugs(in: place) == 3 && place.bath.allSatisfy { fresh.world.water($0.x, $0.y) == World.fullWater })
    }

    @Test func aPlaceIsNoPartOfTheMountain() {
        let place = SidePlace.lanternPath
        var game = Self.visitor(in: place)
        let stops = game.progress
        func copper(_ game: Game) -> Int { (0..<60).reduce(0) { sum, y in sum + (0..<40).count { game.world[$0, y].ore == .copper } } }
        var events: [Event] = []
        for step in 0..<1_200 { events += game.advance(Input(move: Vec2(step % 600 < 300 ? 1 : -1, 0))) }
        #expect(!events.contains { if case .reached = $0 { true } else { false } })
        #expect(game.progress.finds == stops.finds && game.depth < 40)
        // What she loses there turns up near the top of the mountain, under its doorway.
        game.progress.pack = [.copper: 3]
        let before = copper(game)
        game.giveUp()
        #expect(game.isAtSurface && copper(game) > before)
        // Nobody comes in by digging, and the floor of the Seam stays shut.
        for y in World.mountainHeight..<SidePlace.lanternPath.top { for x in 0..<game.world.width {
            #expect(game.world[x, y].material == .bedrock, "\(x) \(y)")
        } }
        #expect(!game.isOpen(place) || game.world.hasStreet)
    }

    @Test(arguments: 2...6) func oldSavesGetTheNewPlaces(version: Int) throws {
        let folder = try #require(Bundle.module.url(forResource: "Saves", withExtension: nil))
        let data = try Data(contentsOf: folder.appending(path: "version-\(version).json"))
        let spot = FileManager.default.temporaryDirectory.appending(path: "places-\(version)-\(UUID())")
        try FileManager.default.createDirectory(at: spot, withIntermediateDirectories: true)
        let store = SaveStore(directory: spot)
        try data.write(to: spot.appending(path: "kinmyaku.save"))
        var game = try #require(store.load())
        #expect(game.world.height == World.fullHeight && game.promises == Promises())
        let place = SidePlace.lanternPath
        #expect(place.gates.allSatisfy { game.world[$0.x, $0.y].material == .bedrock })
        #expect(!game.world.isSolid(place.doorways[0].x, place.doorways[0].y))
        // Somebody who saved in the Seam still stands there.
        let feet = Vec2(20.5, Double(World.mountainHeight))
        game.player.position = feet
        var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(game)) as! [String: Any]
        var world = saved["world"] as! [String: Any]
        world["places"] = nil
        saved["world"] = world
        var again = try JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: saved))
        again.settlePlaces()
        #expect(again.player.position == feet && again.sidePlace == nil)
        for _ in 0..<240 { _ = again.advance(Input()) }
        #expect(again.player.position == feet)
    }
}

@Suite struct PromiseTests {
    private func village(_ repairs: Set<Repair>, seed: UInt64 = 7) -> Game {
        var game = Game(world: World(seed: seed))
        game.progress.repairs = repairs
        return game
    }

    @Test func isAskedKeptAndThankedForOnce() throws {
        var game = village([.lanterns])
        #expect(game.hasNews(.lanterns) && !game.hasNews(.stampOffice) && game.talk(to: .stampOffice) == nil)
        #expect(game.talk(to: .lanterns)?.mood == .asks)
        #expect(!game.hasNews(.lanterns) && game.talk(to: .lanterns, isNews: true) == nil)
        // Reminders take turns.
        let reminders = (0..<3).compactMap { _ in game.talk(to: .lanterns)?.lines.first }
        #expect(Set(reminders).count == 3 && reminders[0].hasPrefix("5 still dark"))
        game.promises.lit[.lanternPath] = [0, 1, 2, 3, 4]
        #expect(game.hasNews(.lanterns))
        let coins = game.progress.coins, last = game.talk(to: .lanterns), thanks = try #require(last)
        #expect(thanks.mood == .thanks && thanks.coins == 80 && game.progress.coins == coins + 80)
        #expect(!game.hasNews(.lanterns) && game.talk(to: .lanterns) == nil)
    }

    @Test(arguments: 1...20) func lettersLieWhereSomebodyCanStand(seed: Int) throws {
        var game = village([.stampOffice, .teahouse], seed: UInt64(seed))
        let before = game.world.hidden
        #expect(game.talk(to: .stampOffice)?.mood == .asks)
        #expect(Array(game.world.hidden.prefix(before.count)) == before)
        let letters = game.world.hidden.dropFirst(before.count)
        #expect(letters.count == 5 && Set(game.world.hidden.map(\.cell)).count == game.world.hidden.count)
        for item in letters {
            guard case .letter(let letter) = item.find else { Issue.record("\(item)"); continue }
            #expect(Layer.at(depth: item.cell.y) == letter.layer)
            #expect(!game.world.isSolid(item.cell.x, item.cell.y) && game.world.isSolid(item.cell.x, item.cell.y + 1) && game.world.water(item.cell.x, item.cell.y) == 0)
        }
        // She finds one and brings it to its door.
        let item = letters.first!, home = game.player
        game.player.position = Vec2(Double(item.cell.x) + 0.5, Double(item.cell.y + 1))
        let events = game.advance(Input())
        #expect(events.contains(.found(.letter(.teahouse))) && game.letters == [.teahouse])
        game.player = home
        #expect(game.hasNews(.teahouse))
        #expect(game.talk(to: .teahouse)?.lines.first == "\"\(Letter.teahouse.text)\"")
        #expect(game.letters.isEmpty && game.progress(of: .letters).done == 1 && game.talk(to: .teahouse) == nil)
    }

    /// A speech bubble holds about a hundred letters, and nobody ever says her name.
    @Test func everyLineFitsABubble() {
        var lines = SidePlace.allCases.flatMap { $0.tales.joined() } + Letter.allCases.flatMap { ["\"\($0.text)\"", $0.reply] }
        for promise in Promise.allCases {
            let words = promise.words
            lines += words.asks + words.waits + words.thanks + promise.after + (1...5).map(words.left) + [promise.title, promise.task]
        }
        for line in lines { #expect(line.count <= 100 && !line.isEmpty && !line.contains("—"), "\(line)") }
    }

    @Test func aSaveWithoutPromisesHasNone() throws {
        var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(village([]))) as! [String: Any]
        #expect(saved["promises"] != nil)
        saved["promises"] = nil
        #expect(try JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: saved)).promises == Promises())
    }

    @Test func everyRowKnowsItsPlace() {
        for row in -5..<World.fullHeight + 40 {
            #expect(SidePlace.at(row: row) == SidePlace.allCases.first { $0.rows.contains(row) })
            let nearest = SidePlace.allCases.first { row < $0.rows.upperBound + SidePlace.gap / 2 } ?? SidePlace.allCases.last
            #expect(SidePlace.around(row: row) == (row < World.mountainHeight + SidePlace.gap / 2 ? nil : nearest))
        }
    }
}
