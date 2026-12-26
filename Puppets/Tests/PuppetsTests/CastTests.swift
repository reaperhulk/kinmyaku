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
}
