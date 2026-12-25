import AVFoundation
import Foundation
import GameCore
import Metal
import Puppets
import Scenery
import SwiftUI
import Testing
@testable import Kinmyaku

@MainActor struct PictureTests {
    /// Reads every picture, so a missing or damaged one is found here and not at the bottom of the mountain.
    @Test func everySetOfPartsLoads() throws {
        let device = try #require(MTLCreateSystemDefaultDevice()), queue = try #require(device.makeCommandQueue())
        for set in SceneName.allCases {
            let pages = PartPages(set, device: device, queue: queue), sheet = PartPages.sheet(set)
            #expect(pages.pages.width == Int(sheet.side) && pages.pages.height == sheet.height && pages.glows.height == sheet.height / 2)
            #expect(pages.flowInks.length >= sheet.flows.count * MemoryLayout<FlowInks>.stride)
        }
    }

    private func wait(for buffer: any MTLCommandBuffer) { buffer.waitUntilCompleted() }

    /// Jumps about the mountain as lifts and stories do, and reads back what the shader would find in every slot.
    @Test func everyGroundIsInItsSlot() async throws {
        let device = try #require(MTLCreateSystemDefaultDevice()), queue = try #require(device.makeCommandQueue())
        let grounds = Grounds(device: device, queue: queue), world = World(seed: 7), side = 1024, length = side * side * 4
        let folder = Bundle.main.url(forResource: "Assets", withExtension: nil)!.appending(path: "World/Ground")
        var right: [Int: [UInt8]] = [:]
        for (step, row) in [0, 20, 62, 0, 118, 180, 121, 300, 4, 240, 296, 60].enumerated() {
            grounds.prepare(GroundMap.grounds(world, near: Float(row)), waits: step % 4 == 3)
            // Now and then the pictures get the time to arrive by themselves.
            if step % 3 == 1 { try await Task.sleep(for: .milliseconds(300)) }
            let needed = GroundMap(world, cuts: FreshCuts(), at: 0, rows: row - 9...row + 9).grounds
            grounds.require(needed)
            #expect(grounds.isReady(needed))
            let copy = try #require(device.makeBuffer(length: length * needed.count, options: .storageModeShared))
            let buffer = try #require(queue.makeCommandBuffer()), blit = try #require(buffer.makeBlitCommandEncoder())
            for (index, material) in needed.numbers.enumerated() {
                blit.copy(from: grounds.texture, sourceSlice: Int(grounds.inks[material].slot), sourceLevel: 0, sourceOrigin: MTLOrigin(x: 0, y: 0, z: 0),
                          sourceSize: MTLSize(width: side, height: side, depth: 1), to: copy, destinationOffset: index * length,
                          destinationBytesPerRow: side * 4, destinationBytesPerImage: length)
            }
            blit.endEncoding()
            buffer.commit()
            wait(for: buffer)
            for (index, material) in needed.numbers.enumerated() {
                if right[material] == nil {
                    var bytes = [UInt8](repeating: 0, count: length)
                    bytes.withUnsafeMutableBytes { Pixels.read(folder.appending(path: "\(GroundMaterial.names[material]).png"), side: side, into: $0) }
                    right[material] = bytes
                }
                let isRight = right[material]!.withUnsafeBytes { memcmp($0.baseAddress!, copy.contents() + index * length, length) == 0 }
                #expect(isRight, "\(GroundMaterial.names[material]) near row \(row)")
            }
        }
    }

    @Test func layoutsMatchTheShaders() {
        #expect(MemoryLayout<FrameUniforms>.stride == 64)
        #expect(MemoryLayout<PrintUniforms>.stride == 48)
        #expect(MemoryLayout<Lamp>.stride == 24)
        #expect(MemoryLayout<PartInstance>.stride == 80)
        #expect(MemoryLayout<PartPiece>.stride == 32)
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

    /// Anything the rules can send must have a file, or it would be silent without anyone noticing.
    @Test func everyRockAndOreHasItsSounds() throws {
        var table = SoundTable()
        let folder = try #require(Bundle.main.url(forResource: "Assets/Sounds", withExtension: nil)), cell = Cell(0, 0)
        var events: [Event] = [.grappled(cell), .grappleMissed, .sealLit(cell), .sealBroken([cell]), .poured(cell), .splashed(speed: 3),
                               .splashed(speed: 12), .surfaced, .swam, .found(.ability(.grapple)), .hurt, .fainted, .lampOut, .packFull(cell), .steamLift]
        for material in GameCore.Material.allCases where material.toughness != nil { events += [.hit(cell, material), .broke(cell, material)] }
        events += Layer.allCases.map { .smashed(Cell(0, $0.rawValue * Layer.rows)) }
        events += Ore.allCases.map { .collected($0) } + Layer.allCases.map { .found(.elara($0)) }
        for event in events {
            let cue = table.cue(for: event)
            let name = try #require(cue, "\(event)").name
            #expect(FileManager.default.fileExists(atPath: folder.appending(path: "\(name).wav").path), "\(name)")
        }
    }

    @Test func everyGroundHasItsSounds() throws {
        var table = SoundTable()
        let folder = try #require(Bundle.main.url(forResource: "Assets/Sounds", withExtension: nil)), cell = Cell(0, 0)
        #expect(table.grounds.count > 20)
        for (name, _) in table.grounds {
            #expect(GroundMaterial.names.contains(name), "\(name)")
            let cues = [Event.hit(cell, .stone), .broke(cell, .stone), .landed(speed: 5)].compactMap { table.cue(for: $0, ground: name) } + [table.footstep(on: name)]
            for cue in cues { #expect(FileManager.default.fileExists(atPath: folder.appending(path: "\(cue.name).wav").path), "\(cue.name)") }
        }
        // The hardest rocks sound the same everywhere, because that tells the player how hard they are.
        #expect(table.cue(for: .hit(cell, .denseRock), ground: "ice")?.name.hasPrefix("hit_denserock_") == true)
    }

    @Test func nurseryWaitsForElara() {
        var table = SoundTable()
        #expect(table.cue(for: .nurseryOpened) == .init(name: "nursery_opened", delay: 2))
        #expect(table.cue(for: .reached(.seam))?.name == "reached_seam")
        #expect(table.cue(for: .reached(.roseCity))?.name == "reached_layer")
        #expect(table.cue(for: .landed(speed: 12))?.name == "landed_hard")
        #expect(table.cue(for: .landed(speed: 5))?.name == "landed_soft")
    }

    @Test func everyLoopHasItsFileAndItsEnds() throws {
        struct Entry: Decodable { let name: String; let loop: [Int64]? }
        let folder = try #require(Bundle.main.url(forResource: "Assets/Sounds", withExtension: nil))
        let entries = try JSONDecoder().decode([Entry].self, from: Data(contentsOf: folder.appending(path: "sounds.json")))
        var names = SoundMix.places.flatMap { ["music_\($0)", "ambient_\($0)"] } + SoundMix.village.map(\.0)
        names += SoundMix.places.dropFirst().dropLast().map { "music_\($0)_2" }
        names += Array(SoundMix.skies.values) + SkyName.allCases.map(SoundMix.ambient)
        names += ["music_shop", "music_rooms", "music_finns_room", "music_danger", "music_low_lamp"]
        for name in names {
            let loop = try #require(entries.first { $0.name == name }?.loop, "\(name) has no loop")
            let file = try AVAudioFile(forReading: folder.appending(path: "\(name).m4a"))
            #expect(loop.count == 2 && loop[0] < loop[1] && loop[1] <= file.length, "\(name)")
        }
        for name in Repair.allCases.map({ SoundTable.mended($0).name }) + Place.allCases.compactMap({ SoundTable.echo(of: .found(.stamp($0)))?.name }) {
            #expect(FileManager.default.fileExists(atPath: folder.appending(path: "\(name).wav").path), "\(name)")
        }
    }

    @Test func aBrokenVillageHasItsOwnMusic() {
        #expect(SoundMix.volumes(for: Game(world: World(seed: 7))) == ["music_village_broken": 1, "ambient_village": 1])
        #expect(SoundMix.volumes(for: Game(world: World(seed: 7)), sky: .snow) == ["music_village_broken": 1, "ambient_village_snow": 1])
        #expect(SoundMix.volumes(for: Game(world: World(seed: 7)), isInShop: true) == ["music_shop": 1, "ambient_village": 1])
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
        session.pause()
        session.open(.map)
        #expect(session.screen == .map && !session.map.open.isEmpty)
        session.close()
        #expect(session.screen == .pause)
        session.close()
        #expect(session.screen == .play)
        session.isAskingToGoHome = true
        session.step(Input())
        #expect(session.game.time == time)
    }
    /// The hall takes a while to load, so it must not be let go in the dark before the ending.
    @Test func theSeamStaysReadyFromTheMenuToTheEnding() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        var text = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(Game(world: World(seed: 7)))) as? [String: Any])
        var progress = try #require(text["progress"] as? [String: Any])
        progress["gold"] = 10_000
        progress["reached"] = LiftStop.allCases.map(\.rawValue)
        text["progress"] = progress
        var game = try JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: text))
        for repair in Repair.allCases where repair != .shrine { game.make(repair) }
        let store = SaveStore(directory: folder)
        try store.save(game)

        let session = GameSession(store: store, sound: nil)
        #expect(!session.isEndingNear)
        session.openVillage()
        #expect(session.isEndingNear)
        session.make(.shrine)
        #expect(session.screen == .riding)
        #expect(session.neededSets(near: 0).isSuperset(of: [.theSeam, .story]))
        session.arePicturesReady = true
        for _ in 0..<100 where session.story == nil { try await Task.sleep(for: .milliseconds(50)) }
        #expect(session.story?.scene == .ending && session.screen == .story)
        // It waits with the message open, and then gives the game back.
        for _ in 0..<400 where !session.isStoryWaiting { session.frame(elapsed: 0.1) }
        #expect(session.isStoryWaiting && session.storyFrame(SIMD2(440, 956))?.message != nil)
        session.closeStory()
        for _ in 0..<400 where session.story != nil { session.frame(elapsed: 0.1) }
        #expect(session.screen == .play && session.game.progress.isFinished)
    }
}

/// Turns and opens the phone. The world and the display must follow to every new size.
@MainActor struct WindowTests {
    @Test func theDisplayFollowsTheScreen() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let session = GameSession(store: nil, seed: 7, sound: nil)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: GameWindow(session: session))
        window.isHidden = false
        defer { window.isHidden = true }
        // Not the size of any screen, because UIKit would put its own in place of that.
        for size in [CGSize(width: 400, height: 800), CGSize(width: 800, height: 400), CGSize(width: 700, height: 900), CGSize(width: 400, height: 800)] {
            window.frame = CGRect(origin: .zero, size: size)
            for _ in 0..<40 where session.layout.size != size { try await Task.sleep(for: .milliseconds(50)) }
            #expect(session.layout.size == size)
        }
    }
}
