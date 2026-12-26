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
        game.player.position = Vec2(place.x, place.y - 30)
        play(&cast, game, at: game.player.position, seconds: 0.1, [.found(hidden.find)])
        #expect(cast.miner.carriesElara && cast.figures.count == 1)
    }
}
