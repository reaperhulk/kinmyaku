import Foundation
import Testing
@testable import GameCore

/// The walled garden, where daylight has to find its way from mirror to mirror.
@Suite struct GardenTests {
    private let place = SidePlace.walledGarden

    private func visitor(grown: Int = 0) -> Game {
        var game = Game(world: World(seed: 7))
        game.progress.repairs = [place.opener]
        game.player.lampLeft = 100_000
        game.world.hidden = []
        game.promises.grown[place] = grown == 0 ? nil : Set(0..<grown)
        game.settlePlaces()
        game.stand(in: place)
        return game
    }

    /// The mirrors she can stand at once that many seeds have grown: a court opens when the seed above it wakes.
    private func mirrors(within reach: Int) -> [Int] {
        let floor = reach < 3 ? place.hatch(of: reach)[0].y : .max
        return place.mirrors.indices.filter { place.mirrors[$0].y < floor }
    }

    private func digAll(_ game: inout Game) {
        for y in place.top..<(place.top + place.room.height) { for x in 0..<game.world.width where game.world[x, y].material == .clay { game.world[x, y] = Tile(.air) } }
    }

    private func isLit(_ seed: Int, _ turned: Set<Int>, _ game: Game) -> Bool {
        var game = game
        game.promises.turned[place] = turned
        let way = game.lightPath(in: place), cell = place.seeds[seed]
        return zip(way, way.dropFirst()).contains { a, b in
            (min(a.x, b.x)...max(a.x, b.x)).contains(cell.x) && (min(a.y, b.y)...max(a.y, b.y)).contains(cell.y)
        }
    }

    /// Every way the mirrors can stand, court by court. The light always finds the next seed first and never one behind a shut hatch.
    @Test func theLightWakesOneSeedAfterAnother() throws {
        #expect(place.seeds.count == 4 && place.mirrors.count == 8 && place.skylight != nil && place.grates.count == 3)
        #expect((0..<3).allSatisfy { place.hatch(of: $0).count == 2 } && place.hatch(of: 3).isEmpty)
        for grown in 0..<4 {
            var game = visitor(grown: grown)
            digAll(&game)
            let near = mirrors(within: grown)
            var answers = 0
            for bits in 0..<(1 << near.count) {
                let turned = Set(near.indices.filter { bits >> $0 & 1 == 1 }.map { near[$0] })
                if isLit(grown, turned, game) { answers += 1 }
                for later in (grown + 1)..<max(4, grown + 1) where isLit(later, turned, game) { Issue.record("seed \(later) wakes with \(grown) awake: \(turned)") }
            }
            #expect(answers > 0, "seed \(grown) can be reached")
            #expect(!isLit(grown, [], game), "seed \(grown) is no present")
            // The light is never where it wants to be when she comes into a new court.
            print("seed \(grown): \(answers) of \(1 << near.count) ways")
        }
    }

    @Test func aKnockTurnsAMirrorOnce() {
        var game = visitor(), events: [Event] = []
        let mirror = place.mirrors.firstIndex { $0.x == place.mirrors.filter { $0.y == place.mirrors[0].y }[1].x }!, cell = place.mirrors[mirror], before = game.leansBack(mirror, in: place)
        game.player.position = Vec2(Double(cell.x) + 1.2, Double(cell.y + 1))
        #expect(game.nearMirror == mirror)
        for _ in 0..<120 { events += game.advance(Input(swing: true)) }
        #expect(events.count { $0 == .turned(cell) } == 1 && game.leansBack(mirror, in: place) != before, "holding on does not spin it")
        _ = game.advance(Input())
        events = game.advance(Input(swing: true))
        #expect(events.contains(.turned(cell)) && game.leansBack(mirror, in: place) == before && game.lean(of: mirror, in: place) != (before ? 1 : -1))
        for _ in 0..<60 { _ = game.advance(Input()) }
        #expect(game.lean(of: mirror, in: place) == (before ? 1 : -1))
        game.player.position.x += 3
        #expect(game.nearMirror == nil)
    }

    @Test func whatHasGrownStaysAndIsKept() throws {
        var game = visitor(), events: [Event] = []
        digAll(&game)
        #expect(game.progress(of: .garden) == (0, 4) && !game.isAwake(place))
        for grown in 0..<4 {
            let near = mirrors(within: grown)
            let answer = try #require((0..<(1 << near.count)).lazy.map { bits in Set(near.indices.filter { bits >> $0 & 1 == 1 }.map { near[$0] }) }.first { isLit(grown, $0, game) })
            #expect(place.hatch(of: grown).allSatisfy { game.world.isSolid($0.x, $0.y) })
            game.promises.turned[place] = answer
            for _ in 0..<60 { events += game.advance(Input()) }
            #expect(!game.hasGrown(grown, in: place), "it takes a moment")
            for _ in 0..<60 { events += game.advance(Input()) }
            #expect(game.hasGrown(grown, in: place) && place.hatch(of: grown).allSatisfy { !game.world.isSolid($0.x, $0.y) })
            game.promises.turned[place] = nil
            for _ in 0..<240 { events += game.advance(Input()) }
            #expect(game.hasGrown(grown, in: place) && game.growth(of: grown, in: place) == 1)
        }
        #expect(events.compactMap { if case .bloomed(_, let left) = $0 { left } else { nil } } == [3, 2, 1, 0])
        #expect(events.count { $0 == .gateOpened(place) } == 1 && game.isAwake(place) && game.isDone(.garden))
        let copy = try JSONDecoder().decode(Game.self, from: JSONEncoder().encode(game))
        #expect(copy.promises == game.promises && copy.isAwake(place))
        // Built again from the drawing, it is as she left it.
        var fresh = visitor()
        fresh.promises = game.promises
        fresh.settlePlaces()
        #expect((0..<3).flatMap(place.hatch).allSatisfy { !fresh.world.isSolid($0.x, $0.y) })
    }

    @Test func daylightFillsTheLamp() {
        var game = visitor()
        let sky = place.skylight!
        game.player.position = Vec2(Double(sky.x) + 0.5, Double(sky.y + 4))
        game.player.lampLeft = 1
        for _ in 0..<30 { _ = game.advance(Input()) }
        #expect(game.player.lampLeft > game.progress.lampSeconds - 1)
    }

    // The long searches need `ROOMS=1`, as for the rooms.

    @Test(.enabled(if: RoomTests.isSearching)) func findsAWay() throws {
        let exits = Set(place.doorways)
        var player = RoomPlayer(visitor())
        func go(to goal: Cell) throws {
            var game = player.game
            game.world.hidden = [HiddenFind(find: .finn, cell: goal)]
            player = RoomPlayer(game, after: player.moves)
            let isFound = player.reach(.prize, exits: exits, limit: 400_000)
            try #require(isFound, "no way to \(goal)")
            for _ in 0..<6 { player.wait() }
        }
        func press() {
            player.moves.append(Move(swing: true))
            for _ in 0..<Move.ticks { _ = player.game.advance(Move(swing: true).input) }
            for _ in 0..<6 { player.wait() }
        }
        try go(to: place.paintings[0])
        for grown in 0..<4 {
            var open = player.game
            digAll(&open)
            let near = mirrors(within: grown), now = player.game.promises.turned[place, default: []]
            // The answer with the fewest knocks.
            let answers = (0..<(1 << near.count)).map { bits in Set(near.indices.filter { bits >> $0 & 1 == 1 }.map { near[$0] }) }.filter { isLit(grown, $0, open) }
            let answer = try #require(answers.min { $0.symmetricDifference(now).count < $1.symmetricDifference(now).count })
            print("seed \(grown): knocks at", answer.symmetricDifference(now).sorted().map { place.mirrors[$0] })
            for mirror in answer.symmetricDifference(now).sorted(by: >) { try go(to: place.mirrors[mirror]); press() }
            // Clay in the way of the light is dug on the way to the seed.
            if !player.game.hasGrown(grown, in: place) {
                let seed = place.seeds[grown], floor = (seed.y...).first { player.game.world.isSolid(seed.x, $0) }! - 1
                try go(to: Cell(seed.x, floor))
            }
            for _ in 0..<20 where !player.game.hasGrown(grown, in: place) { player.wait() }
            try #require(player.game.hasGrown(grown, in: place), "seed \(grown)")
            for painting in place.paintings.dropFirst() where (grown < 3 ? painting.y < place.hatch(of: min(grown + 1, 2))[0].y || grown == 2 : true) && painting.y > (grown < 3 ? place.hatch(of: grown)[0].y : .max) { try go(to: painting) }
        }
        try go(to: place.doorways.last!)
        if let folder = RoomTests.environment["WRITE_PROOFS"] {
            try JSONEncoder().encode(String(player.moves.map(\.letter))).write(to: URL(filePath: folder).appending(path: "place-\(place.rawValue).json"))
        }
    }

    /// Wherever somebody can get to in one of the courts, there is a way back up into the one above, and from the first and the last to a doorway.
    /// Each is searched on its own, without the clay, which only ever hides more ways.
    @Test(.enabled(if: RoomTests.isSearching), arguments: 0...3) func neverTrapsAnyone(court: Int) throws {
        var game = visitor(grown: court), exits = Set([place.doorways[0]])
        digAll(&game)
        if court > 0 {
            let hatch = place.hatch(of: court - 1), top = hatch[0].y - 1
            exits = Set(hatch.map { Cell($0.x, top) })
            for y in (top - 2)...top { for x in 0..<game.world.width where !exits.contains(Cell(x, y)) { game.world[x, y] = Tile(.bedrock) } }
            let floor = try #require((hatch[0].y...).first { game.world.isSolid(hatch[0].x, $0) })
            game.player.position = Vec2(Double(hatch[0].x) + 0.5, Double(floor))
        }
        if court == 3 { exits.insert(place.doorways[1]) }
        var search = RoomSearch(goal: .everything, exits: exits, limit: 900_000)
        _ = search.run(from: game)
        #expect(search.isExhausted)
        let seen = Set((0..<search.count).map { RoomSearch.cell(search.game($0)) })
        print("court \(court): \(search.count) states, \(seen.count) tiles")
        #expect(place.mirrors.contains(where: seen.contains))
        #expect(search.strays().isEmpty, "shut in at \(Set(search.strays().map { RoomSearch.cell(search.game($0)) }).prefix(8))")
    }

    /// Whoever asks for help is led from step to step until everything has grown.
    @Test func hintsLeadAllTheWay() throws {
        var game = visitor()
        game.progress.assist.hints = true
        var steps = 0
        while !game.isAwake(place), steps < 60 {
            steps += 1
            if let step = game.gardenStep {
                #expect(game.roomHint?.hasSuffix(".") == false)
                if let mirror = step.mirror {
                    game.promises.turned[place, default: []].formSymmetricDifference([place.mirrors.firstIndex(of: mirror)!])
                } else if let clay = step.clay {
                    #expect(game.world[clay.x, clay.y].material == .clay)
                    game.world[clay.x, clay.y] = Tile(.air)
                }
            }
            for _ in 0..<100 { _ = game.advance(Input()) }
        }
        #expect(game.isAwake(place) && game.roomHint == nil)
        print("hints: \(steps) steps")
    }
}
