import AVFoundation
import Foundation
import GameCore
import Testing
@testable import Kinmyaku

struct SceneBuilderTests {
    @Test func drawsOresBouldersAndThePlayer() {
        let game = Game(world: World(seed: 7))
        let shapes = SceneBuilder.shapes(for: game, player: SIMD2(20, 0), columns: 0...39, rows: 0...59)
        var boulders = 0, ores = 0
        for y in 0...59 { for x in 0...39 {
            if game.world[x, y].material == .boulder { boulders += 1 }
            if game.world[x, y].ore != nil { ores += 1 }
        } }
        #expect(boulders > 0 && ores > 0)
        #expect(shapes.count { $0.half == SIMD2(0.5, 0.5) } == boulders)
        #expect(shapes.count { $0.half == SIMD2(0.24, 0.24) } == ores)
        #expect(shapes.contains { $0.colour.x == Palette.hair.x })
        #expect(zip(shapes, shapes.dropFirst()).allSatisfy { $0.depth >= $1.depth })
    }

    @Test func layoutsMatchTheShaders() {
        #expect(MemoryLayout<Shape>.stride == 48)
        #expect(MemoryLayout<FrameUniforms>.stride == 96)
        #expect(MemoryLayout<PrintUniforms>.stride == 48)
        #expect(MemoryLayout<Lamp>.stride == 24)
        #expect(MemoryLayout<MaterialInks>.stride == 144)
    }
}

struct GroundMapTests {
    @Test func everySolidTileHasAMaterial() {
        let world = World(seed: 7)
        let map = GroundMap(world, cuts: FreshCuts(), at: 0, rows: 0...world.height)
        #expect(map.texels.count == world.width * world.height)
        for y in 0..<world.height { for x in 0..<world.width {
            let texel = map.texels[y * world.width + x], material = world[x, y].material
            #expect((texel.x == 0) == (material == .air || material == .boulder))
            #expect(Int(texel.x) <= Materials.names.count && Int(texel.y) < Materials.names.count)
        } }
    }

    @Test func theRowsOnScreenMatchTheWholeMountain() {
        let world = World(seed: 7), width = world.width
        let all = GroundMap(world, cuts: FreshCuts(), at: 0, rows: 0...world.height)
        for rows in [-9...9, 100...117, world.height - 5...world.height + 12] {
            let part = GroundMap(world, cuts: FreshCuts(), at: 0, rows: rows)
            #expect(part.texels.count == all.texels.count)
            let seen = max(0, rows.lowerBound - 4) * width ..< min(world.height, rows.upperBound + 5) * width
            #expect(part.texels[seen] == all.texels[seen])
        }
        #expect(GroundMap(world, cuts: FreshCuts(), at: 0, rows: -40 ... -20).texels.allSatisfy { $0 == .zero })
    }

    @Test func aCutIsFreshOnlyForAMoment() {
        var cuts = FreshCuts()
        cuts.add(Cell(3, 4), at: 10)
        #expect(cuts.freshness(of: Cell(3, 4), at: 10) == 255)
        #expect(cuts.freshness(of: Cell(3, 4), at: 11) == 0)
        #expect(cuts.freshness(of: Cell(4, 4), at: 10) == 0)
    }
}

struct LampsTests {
    @Test func theLanternLagsThenCatchesUp() {
        let game = Game(world: World(seed: 7))
        var lamps = Lamps()
        func place(_ feet: SIMD2<Float>) -> Float {
            lamps.list(for: game, feet: feet, time: 0, reach: SIMD2(4, 8))[0].position.x
        }
        lamps.update(feet: SIMD2(20, 0), facing: 1, elapsed: 1 / 120)
        let start = place(SIMD2(20, 0))
        lamps.update(feet: SIMD2(20, 0), facing: -1, elapsed: 1 / 120)
        #expect(abs(place(SIMD2(20, 0)) - start) < 0.1)
        for _ in 0..<240 { lamps.update(feet: SIMD2(20, 0), facing: -1, elapsed: 1 / 120) }
        #expect(abs(start - place(SIMD2(20, 0)) - 0.64) < 0.02)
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
