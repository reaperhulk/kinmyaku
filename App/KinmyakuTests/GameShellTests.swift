import AVFoundation
import Foundation
import GameCore
import Metal
import Puppets
import Scenery
import Testing
@testable import Kinmyaku

struct SceneBuilderTests {
    @Test func drawsWhatHasNoArtworkYet() {
        let game = Game(world: World(seed: 7))
        let shapes = SceneBuilder.shapes(for: game, columns: 0...39, rows: 0...game.world.height)
        #expect(shapes.contains { $0.colour.x == Palette.stamp.x })
        #expect(zip(shapes, shapes.dropFirst()).allSatisfy { $0.depth >= $1.depth })
    }

    /// Reads every picture, so a missing or damaged one is found here and not at the bottom of the mountain.
    @Test func everySetOfPartsLoads() throws {
        let device = try #require(MTLCreateSystemDefaultDevice()), queue = try #require(device.makeCommandQueue())
        for set in SceneName.allCases {
            let pages = PartPages(set, device: device, queue: queue), sheet = PartPages.sheet(set)
            #expect(pages.pages.arrayLength == sheet.pages && pages.glows.arrayLength == sheet.pages)
            #expect(pages.flowInks.length >= sheet.flows.count * MemoryLayout<FlowInks>.stride)
        }
    }

    @Test func layoutsMatchTheShaders() {
        #expect(MemoryLayout<Shape>.stride == 48)
        #expect(MemoryLayout<FrameUniforms>.stride == 96)
        #expect(MemoryLayout<PrintUniforms>.stride == 48)
        #expect(MemoryLayout<Lamp>.stride == 24)
        #expect(MemoryLayout<PartInstance>.stride == 96)
        #expect(MemoryLayout<Puppets.Vertex>.stride == 24)
        #expect(MemoryLayout<FlowInks>.stride == 96)
        #expect(MemoryLayout<MaterialInks>.stride == 144)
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

    @Test func everyPlaceHasMusicAndABackgroundSoundThatLoop() throws {
        struct Entry: Decodable { let name: String; let loop: [Int64]? }
        let folder = try #require(Bundle.main.url(forResource: "Assets/Sounds", withExtension: nil))
        let entries = try JSONDecoder().decode([Entry].self, from: Data(contentsOf: folder.appending(path: "sounds.json")))
        for name in SoundMix.places.flatMap({ ["music_\($0)", "ambient_\($0)"] }) {
            let loop = try #require(entries.first { $0.name == name }?.loop, "\(name) has no loop")
            let file = try AVAudioFile(forReading: folder.appending(path: "\(name).m4a"))
            #expect(loop.count == 2 && loop[0] < loop[1] && loop[1] <= file.length, "\(name)")
        }
    }

    @Test func villageMusicPlaysAtTheSurface() {
        #expect(SoundMix.volumes(for: Game(world: World(seed: 7))) == [1, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0])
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
        session.isAskingToGoHome = true
        session.step(Input())
        #expect(session.game.time == time)
    }
}
