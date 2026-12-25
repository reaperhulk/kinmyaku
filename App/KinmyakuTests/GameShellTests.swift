import Foundation
import GameCore
import Testing
@testable import Kinmyaku

struct SceneBuilderTests {
    @Test func drawsTheVisibleTilesAndThePlayer() {
        let game = Game(world: World(seed: 7))
        let shapes = SceneBuilder.shapes(for: game, player: SIMD2(20, 0), columns: 15...25, rows: -5...10)
        let tiles = shapes.filter { $0.half == SIMD2(0.5, 0.5) && $0.surface != Surface.cave.rawValue }
        var solid = 0
        for y in -5...10 { for x in 15...25 where game.world.isSolid(x, y) { solid += 1 } }
        #expect(tiles.count == solid)
        #expect(shapes.contains { $0.surface == Surface.player.rawValue })
    }

    @Test func shapeMatchesTheShader() {
        #expect(MemoryLayout<Shape>.stride == 48)
    }
}

struct SoundTableTests {
    @Test func neverRepeatsATakeTwiceRunning() {
        var table = SoundTable()
        var last = ""
        for _ in 0..<50 {
            let name = table.cue(for: .hit(Cell(0, 0), .hardRock))!.name
            #expect(name.hasPrefix("hit_hardrock_") && name != last)
            last = name
        }
    }

    @Test func tooHardPlaysEverySecondTime() {
        var table = SoundTable()
        let played = (0..<6).map { _ in table.cue(for: .tooHard(Cell(0, 0))) != nil }
        #expect(played == [true, false, true, false, true, false])
    }

    @Test func nurseryWaitsForElara() {
        var table = SoundTable()
        #expect(table.cue(for: .nurseryOpened) == .init(name: "nursery_opened", delay: 2))
        #expect(table.cue(for: .reached(.seam))?.name == "reached_seam")
        #expect(table.cue(for: .reached(.roseCity))?.name == "reached_layer")
        #expect(table.cue(for: .landed(speed: 12))?.name == "landed_hard")
        #expect(table.cue(for: .landed(speed: 5))?.name == "landed_soft")
    }

    @Test func villageMusicPlaysAtTheSurface() {
        #expect(MusicMix.volumes(for: Game(world: World(seed: 7))) == [1, 0, 0, 0])
    }
}

@MainActor struct GameSessionTests {
    @Test func savesOnReturnToTheSurfaceAndLoadsAgain() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = SaveStore(directory: folder)
        let session = GameSession(store: store, seed: 7, sound: nil)

        for _ in 0..<240 { session.step(Input(move: Vec2(0, 1))) }
        #expect(session.game.player.position.y >= 1)
        #expect(store.load() == nil)
        for i in 0..<2400 where !session.game.isAtSurface {
            session.step(Input(move: Vec2(0.4, 0), jump: i % 40 < 30))
        }
        #expect(session.game.isAtSurface)
        let saved = try #require(store.load())
        #expect(saved.player == session.game.player)
        #expect(GameSession(store: store, sound: nil).game.world[20, 0].material == .air)
    }

    @Test func menusPauseTheGame() {
        let session = GameSession(store: nil, seed: 7, sound: nil)
        session.openLift()
        #expect(session.screen == .play)
        session.openVillage()
        #expect(session.isPaused)
        let time = session.game.time
        session.step(Input())
        #expect(session.game.time == time)
        session.close()
        #expect(!session.isPaused)
    }
}
