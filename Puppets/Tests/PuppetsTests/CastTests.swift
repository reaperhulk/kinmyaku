@testable import GameCore
import Testing
@testable import Puppets

struct CastTests {
    let reach = Vec2(4, 8)

    func play(_ cast: inout Cast, _ game: Game, at place: Vec2, seconds: Double, _ events: [Event] = []) {
        var events = events
        for _ in 0..<Int(seconds * 60) {
            cast.update(1 / 60, game, position: place, input: Input(), events: events, reach: reach)
            events = []
        }
    }

    @Test func theMinerIsAlwaysLastAndDrawn() {
        let game = Game(world: World(seed: 7))
        var cast = Cast()
        play(&cast, game, at: game.player.position, seconds: 0.5)
        #expect(cast.figures.count == cast.villagers.visible.count + 1)
        check(cast.figures.last!.mesh, near: game.player.position)
    }

    @Test func elaraIsThereAsleepAndRidesHomeOnceFound() throws {
        var world = World(seed: 7)
        let index = try #require(world.hidden.firstIndex { if case .elara = $0.find { true } else { false } })
        let hidden = world.hidden[index], place = Vec2(Double(hidden.cell.x) + 0.5, Double(hidden.cell.y + 1))
        var cast = Cast()
        play(&cast, Game(world: world), at: place, seconds: 1)
        #expect(cast.figures.count == 2 && !cast.miner.carriesElara)
        check(cast.figures[0].mesh, near: place)

        world.hidden.remove(at: index)
        var game = Game(world: world)
        game.player.position = place
        play(&cast, game, at: place, seconds: 6, [.found(hidden.find)])
        #expect(cast.miner.carriesElara && cast.figures.count == 1)
    }

    @Test func elaraIsNotLostWhenTheMinerHurriesOff() throws {
        var world = World(seed: 7)
        let index = try #require(world.hidden.firstIndex { if case .elara = $0.find { true } else { false } })
        let hidden = world.hidden[index], place = Vec2(Double(hidden.cell.x) + 0.5, Double(hidden.cell.y + 1))
        var cast = Cast()
        play(&cast, Game(world: world), at: place, seconds: 0.5)
        world.hidden.remove(at: index)
        var game = Game(world: world)
        game.player.position = Vec2(place.x, place.y + 30)
        play(&cast, game, at: game.player.position, seconds: 0.1, [.found(hidden.find)])
        #expect(cast.miner.carriesElara && cast.figures.count == 1)
    }

    @Test(arguments: [120.0, 60, 42]) func villagersTakeTurnsOnlyAtManyFrames(rate: Double) {
        var game = Game(world: World(seed: 1))
        for repair in Repair.allCases { game.progress.repairs.insert(repair) }
        var cast = Cast(), before: [Mesh] = [], places: [[Double]] = [], skipped = 0, drawn = 0
        for frame in 0..<Int(rate * 3) {
            cast.update(1 / rate, game, position: Vec2(20, 0), input: Input(), events: [], reach: Vec2(6, 9))
            let villagers = cast.villagers.visible, meshes = cast.figures.prefix(villagers.count).map(\.mesh)
            for (index, villager) in villagers.enumerated() {
                var now = Mesh()
                villager.draw(into: &now)
                if meshes[index].vertices == now.vertices { drawn += 1 } else {
                    skipped += 1
                    // At most one frame old, and never while they walk.
                    #expect(before[index].vertices == meshes[index].vertices && places.last![index] == villager.position.x)
                }
            }
            #expect(frame == 0 || villagers.count == places.last!.count)
            (before, places) = (villagers.map { var mesh = Mesh(); $0.draw(into: &mesh); return mesh }, [villagers.map(\.position.x)])
        }
        if rate == 120 { #expect(skipped > drawn / 3) } else { #expect(skipped == 0) }
    }

    @Test(arguments: [120.0, 60]) func creaturesTakeTurnsButTheirBodiesNeverLag(rate: Double) {
        // On a floor of its own, too far off to be afraid of her.
        var world = World(width: 24, height: 12)
        for x in 0..<24 { for y in [0, 9, 10, 11] { world[x, y] = Tile(.stone) } }
        for y in 0..<12 { world[0, y] = Tile(.stone); world[23, y] = Tile(.stone) }
        var game = Game(world: world)
        game.creatures.all = [Creature(.fox, at: Vec2(14, 9), roll: 0.7), Creature(.hermitCrab, at: Vec2(17, 9), roll: 0.3)]
        let place = Vec2(8, 9)
        game.player.position = place
        var cast = Cast(), before: [Int: Cast.Figure] = [:], shifted = 0, drawn = 0
        for _ in 0..<Int(rate * 3) {
            _ = game.advance(Input())
            cast.update(1 / rate, game, position: place, input: Input(), events: [], reach: Vec2(6, 8))
            for figure in cast.figures {
                guard let index = figure.creature, let old = before[index] else { continue }
                let creature = game.creatures.all[index].position
                #expect(abs(Double(figure.place.x) - creature.x) < 0.3 && abs(Double(figure.place.y) - creature.y) < 0.6)
                // The drawing of the frame before, moved along with the body.
                let way = figure.place - old.place
                let isShifted = figure.mesh.vertices.count == old.mesh.vertices.count
                    && zip(figure.mesh.vertices, old.mesh.vertices).allSatisfy { $0.position == $1.position + way && $0.offset == $1.offset }
                if isShifted { shifted += 1 } else { drawn += 1 }
            }
            before = Dictionary(uniqueKeysWithValues: cast.figures.compactMap { figure in figure.creature.map { ($0, figure) } })
        }
        #expect(drawn > 0)
        if rate == 120 { #expect(shifted > drawn / 4) } else { #expect(shifted == 0) }
    }
}
