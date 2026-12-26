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

    /// A jump waits for what is on the screen, and never for what comes after it.
    @Test func onlyWhatIsNeededNowIsWaitedFor() async throws {
        let device = try #require(MTLCreateSystemDefaultDevice()), queue = try #require(device.makeCommandQueue())
        let library = PartLibrary(device: device, queue: queue)
        library.keep([.common], now: [])
        #expect(library.pages(.common) != nil)
        library.keep([.common, .nursery, .theSeam], now: [.common, .nursery])
        #expect(library.pages(.nursery) != nil && library.pages(.theSeam) == nil)
        for _ in 0..<200 where library.pages(.theSeam) == nil { try await Task.sleep(for: .milliseconds(50)) }
        #expect(library.pages(.theSeam) != nil)
    }

    /// Going to and fro over the edge of a place loads nothing twice, and what is really left behind goes.
    @Test func picturesStayALittleLonger() async throws {
        let device = try #require(MTLCreateSystemDefaultDevice()), queue = try #require(device.makeCommandQueue())
        let library = PartLibrary(device: device, queue: queue, patience: .milliseconds(300))
        library.keep([.common, .nursery], now: [])
        let first = try #require(library.pages(.nursery)).pages
        for _ in 0..<5 {
            library.keep([.common], now: [])
            library.keep([.common, .nursery], now: [])
        }
        #expect(library.pages(.nursery)?.pages === first)
        library.keep([.common], now: [])
        #expect(library.pages(.nursery) != nil)
        try await Task.sleep(for: .milliseconds(400))
        library.keep([.common], now: [])
        #expect(library.pages(.nursery) == nil && library.pages(.common) != nil)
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
        #expect(MemoryLayout<MaterialInks>.stride == 176)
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
        events += CreatureKind.allCases.map { .struck($0, at: .zero) } + LiftStop.allCases.filter { $0 != .village }.map { .reached($0) } + [.swung]
        for kind in CreatureKind.allCases {
            let name = try #require(SoundTable.echo(of: .struck(kind, at: .zero))).name
            #expect(FileManager.default.fileExists(atPath: folder.appending(path: "\(name).wav").path), "\(name)")
        }
        for achievement in Achievement.allCases {
            #expect(FileManager.default.fileExists(atPath: folder.appending(path: "\(SoundTable.earned(achievement).name).wav").path))
        }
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
            for (start, count) in [("hit", 5), ("broke", 5)] {
                let cue = table.cue(for: start == "hit" ? .hit(cell, .stone) : .broke(cell, .stone), ground: name)
                let name = try #require(cue).name.dropLast(2)
                for take in 1...count { #expect(FileManager.default.fileExists(atPath: folder.appending(path: "\(name)_\(take).wav").path), "\(name)_\(take)") }
            }
            for cue in cues { #expect(FileManager.default.fileExists(atPath: folder.appending(path: "\(cue.name).wav").path), "\(cue.name)") }
        }
        // The hardest rocks sound the same everywhere, because that tells the player how hard they are.
        #expect(table.cue(for: .hit(cell, .denseRock), ground: "ice")?.name.hasPrefix("hit_denserock_") == true)
    }

    @Test func oreInAQuickRowClimbs() throws {
        var table = SoundTable()
        let folder = try #require(Bundle.main.url(forResource: "Assets/Sounds", withExtension: nil))
        for (ore, takes) in [(Ore.copper, 5), (.silver, 4), (.amethyst, 3), (.opal, 1), (.gold, 1)] {
            let names = (0..<7).map { _ in table.cue(for: .collected(ore))!.name }
            #expect(names == (1...7).map { min($0, takes) == 1 ? "collected_\(ore)" : "collected_\(ore)_\(min($0, takes))" })
            for name in names { #expect(FileManager.default.fileExists(atPath: folder.appending(path: "\(name).wav").path), "\(name)") }
        }
    }

    @Test func everyPieceOfOreKnocks() throws {
        var table = SoundTable()
        let folder = try #require(Bundle.main.url(forResource: "Assets/Sounds", withExtension: nil)), world = World(seed: 7)
        for ore in Ore.allCases {
            var last = ""
            for _ in 0..<20 {
                let names = table.cues(for: .collected(ore), in: world).map(\.cue.name)
                #expect(names.count == 2 && names[1].hasPrefix("clink_\(ore)_") && names[1] != last)
                #expect(FileManager.default.fileExists(atPath: folder.appending(path: "\(names[1]).wav").path), "\(names[1])")
                last = names[1]
            }
        }
    }

    @Test func theCaveAnswersOnlyUnderground() {
        #expect(SoundMix.space(for: Game(world: World(seed: 7))) == nil)
        for (layer, space) in zip(Layer.allCases, [Space.burrow, .iceHall, .tomb, .redCave, .seaCave]) {
            #expect(SoundMix.space(at: layer.rawValue * Layer.rows + 30) == space)
        }
        #expect(SoundMix.space(at: Layer.allCases.count * Layer.rows + 3) == .hallOfGold)
        // It stays behind the sounds themselves.
        #expect(Space.allCases.allSatisfy { (0.05...0.2).contains($0.share) })
    }

    /// At the sea it is a chest, with a lock of its own.
    @Test func aChestOpens() {
        var table = SoundTable()
        for layer in Layer.allCases {
            let name = table.cue(for: .smashed(Cell(3, layer.rawValue * Layer.rows + 5)))?.name
            #expect((name == "chest_opens") == (layer == .edgeOfTheSea) && name != nil)
        }
    }

    @Test func aRoomIsSolvedWhenItsPrizeIsTaken() throws {
        let folder = try #require(Bundle.main.url(forResource: "Assets/Sounds", withExtension: nil))
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: "\(SoundTable.solved.name).wav").path))
        var world = World(seed: 7), finds = 0, ores = 0, lastOre: Cell?
        for place in world.rooms {
            let room = try #require(Room.named(place.name))
            if let prize = room.prize {
                #expect(SoundTable.solves(.found(prize), in: world))
                finds += 1
                continue
            }
            // Only the last ore is the prize, whatever is dug first.
            let cells = (place.corner.y..<place.corner.y + place.height).flatMap { y in (place.corner.x..<place.corner.x + place.width).map { Cell($0, y) } }
            let treasure = cells.filter { world[$0.x, $0.y].ore != nil && "12345gG".contains(Array(room.rows[$0.y - place.corner.y])[$0.x - place.corner.x]) }
            for cell in treasure {
                world[cell.x, cell.y] = Tile(.air)
                #expect(SoundTable.solves(.broke(cell, .clay), in: world) == (cell == treasure.last))
            }
            if !treasure.isEmpty { (ores, lastOre) = (ores + 1, treasure.last) }
        }
        #expect(finds > 10 && ores > 3, "\(finds) \(ores)")
        // The room comes before the find's own sound, and instead of that of the ore. With a full pack nothing is taken yet.
        var table = SoundTable()
        let place = try #require(world.rooms.first { Room.named($0.name)?.prize != nil }), prize = try #require(Room.named(place.name)?.prize)
        let cues = table.cues(for: .found(prize), in: world)
        #expect(cues.count > 1 && cues[0].cue == SoundTable.solved && cues[0].delay == 0 && cues[1...].allSatisfy { $0.delay == SoundTable.solvedLead })
        let last = try #require(lastOre)
        for isFull in [false, true] {
            let broke = table.cues(for: .broke(last, .clay), in: world).map(\.cue.name), next = table.cues(for: isFull ? .packFull(last) : .collected(.opal), in: world).map(\.cue.name)
            #expect(broke.count == 1 && broke[0] != "room_solved" && next == [isFull ? "pack_full" : "room_solved"])
            #expect(table.cues(for: .collected(.opal), in: world).map(\.cue.name).first == "collected_opal")
        }
        // Elara may sleep in a room, but she is not its prize.
        #expect(!SoundTable.solves(.found(.elara(.cedarRoots)), in: world) && !SoundTable.solves(.broke(Cell(1, 2), .soil), in: world))
    }

    @Test func nurseryOpensWithTheWall() {
        var table = SoundTable()
        // The scene plays the falling wall itself.
        #expect(table.cue(for: .nurseryOpened) == nil)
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
        names += TownSounds.allCases.flatMap { [$0.ambience, $0.music] } + [TownSounds.empty]
        names += ["ambient_high_sky", "music_shop", "music_rooms", "music_finns_room", "music_danger", "music_low_lamp"]
        for name in names {
            let loop = try #require(entries.first { $0.name == name }?.loop, "\(name) has no loop")
            let file = try AVAudioFile(forReading: folder.appending(path: "\(name).m4a"))
            #expect(loop.count == 2 && loop[0] < loop[1] && loop[1] <= file.length, "\(name)")
        }
        for name in Repair.allCases.map({ SoundTable.mended($0).name }) + Place.allCases.compactMap({ SoundTable.echo(of: .found(.stamp($0)))?.name }) {
            #expect(FileManager.default.fileExists(atPath: folder.appending(path: "\(name).wav").path), "\(name)")
        }
    }

    @Test func finnIsHeardOnHerBack() {
        var finn = FinnSounds()
        #expect(finn.cues(rides: false, isUp: false, hides: false, sleeps: false, []).isEmpty)
        #expect(finn.cues(rides: true, isUp: false, hides: false, sleeps: false, []) == ["finn_climbs"])
        #expect(finn.cues(rides: true, isUp: true, hides: false, sleeps: false, [.landed(speed: 3)]).isEmpty)
        #expect(finn.cues(rides: true, isUp: true, hides: false, sleeps: false, [.landed(speed: 9)]).first?.hasPrefix("finn_bounces") == true)
        #expect(finn.cues(rides: true, isUp: true, hides: false, sleeps: true, []) == ["finn_dozes"])
        #expect(finn.cues(rides: true, isUp: true, hides: true, sleeps: false, []) == ["finn_hides_1"])
        // In a game that goes on he is there already, and nobody climbs.
        var later = FinnSounds()
        #expect(later.cues(rides: true, isUp: true, hides: false, sleeps: false, []).isEmpty)
    }

    @Test func aBasinOfTheSpringLetsItsWaterGo() throws {
        var table = SoundTable()
        let plug = try #require(SidePlace.hotSpring.plugs.first), world = World(seed: 7)
        #expect(table.cues(for: .broke(plug, .clay), in: world).contains { $0.cue.name.hasPrefix("basin_opens") })
        #expect(!table.cues(for: .broke(Cell(plug.x, 20), .clay), in: world).contains { $0.cue.name.hasPrefix("basin_opens") })
    }

    @Test func onlyTheWindIsLeftAmongTheClouds() {
        #expect(SoundMix.height(0) == 0 && SoundMix.height(-4) == 0 && SoundMix.height(-14) == 1)
    }

    @Test func aBrokenVillageHasItsOwnMusic() {
        #expect(SoundMix.volumes(for: Game(world: World(seed: 7))) == ["music_village_broken": 1, "ambient_village": 1])
        #expect(SoundMix.volumes(for: Game(world: World(seed: 7)), sky: .snow) == ["music_village_broken": 1, "ambient_village_snow": 1])
        #expect(SoundMix.volumes(for: Game(world: World(seed: 7)), isInShop: true) == ["music_shop": 1, "ambient_village": 1])
    }
}

@MainActor struct SaveSlotTests {
    /// What is in every file under a folder.
    private func files(_ folder: URL) throws -> [String: Data] {
        let names = try FileManager.default.subpathsOfDirectory(atPath: folder.path).filter { $0.hasSuffix(".save") }
        return try Dictionary(uniqueKeysWithValues: names.map { ($0, try Data(contentsOf: folder.appending(path: $0))) })
    }

    @Test func threeGamesNeverMix() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let slots = SaveSlots(folder: folder, defaults: nil)
        #expect(slots.current == 1)

        // The game that was there before there were slots is the first one, and reading it changes nothing.
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try SaveStore(directory: folder).save(Game(world: World(seed: 1)))
        let before = try files(folder)
        #expect(slots.summary(1)?.coins == 0 && slots.summary(2) == nil && slots.summary(3) == nil)
        #expect(try files(folder) == before && slots.store(1).load()?.world.seed == 1)

        for slot in 2...3 { for _ in 0..<2 { try slots.store(slot).save(Game(world: World(seed: UInt64(slot)))) } }
        #expect((1...3).map { slots.store($0).load()?.world.seed } == [1, 2, 3])
        slots.erase(2)
        #expect((1...3).map { slots.store($0).load()?.world.seed } == [1, nil, 3])
        slots.erase(1)
        #expect((1...3).map { slots.store($0).load()?.world.seed } == [nil, nil, 3])
        #expect(!GameSession(store: slots.store(1), sound: nil, opensWithTitle: true).hasGame)
    }

    /// Trying out a part of the game may never cost anybody their own.
    @Test func goingSomewhereToTryItOutLeavesEverySavedGameAlone() throws {
        let name = "goto-\(UUID().uuidString)", defaults = try #require(UserDefaults(suiteName: name))
        let folder = FileManager.default.temporaryDirectory.appending(path: name)
        defer {
            defaults.removePersistentDomain(forName: name)
            try? FileManager.default.removeItem(at: folder)
        }
        let slots = SaveSlots(folder: folder, defaults: defaults)
        for slot in 1...3 { for _ in 0..<2 { try slots.store(slot).save(Game(world: World(seed: UInt64(slot)))) } }
        slots.current = 2
        func own() throws -> [[Data]] {
            try (1...3).map { slot in try ["kinmyaku.save", "kinmyaku.previous.save"].map { try Data(contentsOf: slots.folder(of: slot).appending(path: $0)) } }
        }
        let before = try own()
        var session = GameSession.session(slot: 2, sound: nil, in: slots)
        for warp in Warp.all {
            var next: GameSession?
            session.changeSession = { next = $0 }
            session.go(to: warp, in: slots)
            guard SaveSlots.areShown else { #expect(next == nil); continue }
            session = try #require(next, "\(warp.title)")
            // It is played for a moment, and saved as it would be when the app is left.
            #expect(session.screen == .play && session.game.progress.reached == warp.game()?.progress.reached, "\(warp.title)")
            for _ in 0..<30 { session.step(Input()) }
            session.save()
            #expect(slots.store(SaveSlots.test).load() != nil)
        }
        #expect(try own() == before)
        #expect(slots.current == (SaveSlots.areShown ? 2 : 1))
    }

    @Test func theChosenSlotIsRemembered() throws {
        let name = UUID().uuidString, defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let slots = SaveSlots(folder: .temporaryDirectory, defaults: defaults)
        slots.current = 3
        #expect(slots.current == (SaveSlots.areShown ? 3 : 1))
        slots.current = 9
        #expect(slots.current <= SaveSlots.count)
    }
}

@MainActor struct GameSessionTests {
    /// The phone may end the app at any time once it is out of sight, or while a page is open.
    @Test func nothingIsLostWhenThePhoneIsPutAway() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = SaveStore(directory: folder)
        let session = GameSession(store: store, seed: 7, sound: nil)
        func walk(_ steps: Int) { for _ in 0..<steps { session.step(Input(move: Vec2(1, 0))) } }
        func saved() throws -> Game {
            session.finishSaving()
            return try #require(store.load())
        }
        walk(30)
        session.resignedActive()
        let left = session.game.player.position
        walk(60)
        #expect(session.game.player.position == left)
        #expect(try saved().player.position == left)
        session.becameActive()
        walk(30)
        #expect(session.game.player.position.x > left.x)
        // Long before the next save would be due.
        session.frame(elapsed: 0.01)
        session.pause()
        session.frame(elapsed: 0.01)
        #expect(try saved().player.position == session.game.player.position)
    }

    @Test func savesOnReturnToTheSurfaceAndLoadsAgain() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = SaveStore(directory: folder)
        let session = GameSession(store: store, seed: 7, sound: nil)

        // The way down is under the red gate.
        for _ in 0..<240 where session.game.player.position.x < 11.7 { session.step(Input(move: Vec2(1, 0))) }
        for _ in 0..<600 where session.game.player.position.y < 2 { session.step(Input(move: Vec2(0, 1))) }
        #expect(session.game.player.position.y >= 2)
        #expect(store.load() == nil)
        for i in 0..<2400 where !session.game.isAtSurface {
            session.step(Input(move: Vec2(0.4, 0), jump: i % 40 < 30))
        }
        #expect(session.game.isAtSurface)
        session.finishSaving()
        let saved = try #require(store.load())
        #expect(saved.player == session.game.player)
        #expect(GameSession(store: store, sound: nil).game.world.isSolid(12, 1) == false)
    }

    /// A game at home with some gold and coins, in the words of a save.
    private func game(gold: Int = 0, coins: Int = 0, x: Double = 10.5, reached: [LiftStop] = [.village]) throws -> Game {
        var text = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(Game(world: World(seed: 7)))) as? [String: Any])
        var progress = try #require(text["progress"] as? [String: Any]), player = try #require(text["player"] as? [String: Any])
        (progress["gold"], progress["coins"], progress["reached"]) = (gold, coins, reached.map(\.rawValue))
        player["position"] = ["x": x, "y": 0]
        (text["progress"], text["player"]) = (progress, player)
        return try JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: text))
    }

    /// Every house has a door that says what can be done there or what is missing, and only an open one does something.
    @Test func everythingInTheVillageHasADoor() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = SaveStore(directory: folder)
        func offers(at x: Double, gold: Int) throws -> (GameSession, [DoorOffer]) {
            try store.save(game(gold: gold, x: x))
            let session = GameSession(store: store, sound: nil)
            // While she learns to walk there are no buttons at the doors.
            session.step(Input())
            session.frame(elapsed: 0.01)
            #expect(session.offers.isEmpty && session.lesson == .walk)
            for _ in 0..<1200 where session.lesson != nil { session.step(Input()) }
            session.frame(elapsed: 0.01)
            return (session, session.offers)
        }
        let (shop, atShop) = try offers(at: World.shop, gold: 0)
        #expect(atShop.first?.act == .shop && atShop.allSatisfy { !$0.title.isEmpty })
        shop.act(.shop)
        #expect(shop.screen == .village)

        let (poor, dear) = try offers(at: World.liftHouse, gold: 2)
        let missing = try #require(dear.first { $0.act == .mend(.lift) })
        #expect(!missing.isOpen && missing.standing == .short(2))
        poor.act(.mend(.lift))
        #expect(poor.game.progress.gold == 2 && poor.game.progress.repairs.isEmpty)

        let (rich, ready) = try offers(at: World.liftHouse, gold: 4)
        #expect(ready.contains { $0.act == .mend(.lift) && $0.isOpen })
        rich.act(.mend(.lift))
        #expect(rich.game.progress.repairs == [.lift] && rich.game.progress.gold == 0)
        rich.frame(elapsed: 0.01)
        // It is mended, but there is no stop to ride to yet.
        #expect(rich.offers.contains { $0.act == .lift && !$0.isOpen })

        var seen: Set<DoorOffer.Act> = []
        for x in stride(from: -39.5, to: 79.5, by: 0.25) {
            let doors = shop.scenery.doors(at: Float(x))
            #expect(doors.count <= 2)
            seen.formUnion(doors.flatMap { DoorOffer.all(at: $0, shop.game) }.map(\.act))
        }
        #expect(seen == Set([.shop] + Repair.allCases.map { .mend($0) }))
    }

    /// A rope takes her home through the dark with everything, and going home without one costs half of the ore.
    @Test func aRopeKeepsThePack() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = SaveStore(directory: folder)
        try store.save(game(coins: 60, x: 11.8))
        let session = GameSession(store: store, sound: nil)
        session.arePicturesReady = true
        session.openVillage()
        session.buyRope()
        session.close()
        #expect(session.game.progress.ropes == 1 && session.status.ropes == 1)
        for _ in 0..<3000 where session.game.progress.packCount < 2 { session.step(Input(move: Vec2(0, 1))) }
        let pack = session.game.progress.pack
        #expect(session.game.progress.packCount >= 2)
        // What was picked up is told with its worth, and goes away again.
        #expect(session.pickups.pickups.allSatisfy { ($0.worth > 0) == ($0.ore != .gold) } && !session.pickups.pickups.isEmpty)
        for _ in 0..<20 { session.frame(elapsed: 0.1) }
        #expect(session.pickups.pickups.isEmpty)
        session.climbRope()
        #expect(session.screen == .riding)
        for _ in 0..<100 where session.screen == .riding { try await Task.sleep(for: .milliseconds(50)) }
        #expect(session.screen == .play && session.game.isAtSurface && session.game.progress.pack == pack && session.game.progress.ropes == 0)
    }

    /// What is switched on works at once, and is still on when the game is opened again.
    @Test func assistIsSavedWithTheGame() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = SaveStore(directory: folder)
        try store.save(game())
        let session = GameSession(store: store, sound: nil)
        #expect(session.speed == 1)
        session.pause()
        session.open(.assist)
        #expect(session.screen == .assist && session.isPaused)
        var assist = Assist()
        (assist.moreHearts, assist.pace) = (true, .slowest)
        session.setAssist(assist)
        #expect(session.status.maxHealth == 3 + Assist.extraHearts && session.status.health == session.status.maxHealth && session.speed == 0.7)
        session.close()
        #expect(session.screen == .pause)
        session.finishSaving()
        #expect(GameSession(store: store, sound: nil).game.progress.assist == assist)
    }

    /// The battery dies in the middle of a dig. The next time she stands where she was a moment ago.
    @Test func theGameSavesItselfWhileSheDigs() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = SaveStore(directory: folder)
        try store.save(game(x: 11.8))
        let session = GameSession(store: store, sound: nil)
        var places: [Double: Vec2] = [:]
        for step in 0..<960 {
            session.step(Input(move: Vec2(0, 1)))
            places[session.game.time] = session.game.player.position
            if step % 2 == 1 { session.frame(elapsed: 1.0 / 60) }
        }
        session.finishSaving()
        let depth = session.game.player.position.y, saved = try #require(store.load())
        // She may be falling by now, so what was saved is held against where she was at that moment.
        #expect(depth > 1 && abs(saved.time - session.game.time) < 2.1 && saved.player.position == places[saved.time])
        // Behind a page it rests, and leaving saves the very moment.
        session.pause()
        session.save()
        #expect(store.load()?.player == session.game.player)
    }

    /// Whoever leaves in the middle of a scene sees it again from its beginning, and only that once.
    @Test func aSceneThatWasLeftBeginsAgain() async throws {
        let name = UUID().uuidString, defaults = try #require(UserDefaults(suiteName: name))
        let folder = FileManager.default.temporaryDirectory.appending(path: name)
        defer { defaults.removePersistentDomain(forName: name); try? FileManager.default.removeItem(at: folder) }
        let slots = SaveSlots(folder: folder, defaults: defaults)
        func open() -> GameSession {
            let session = GameSession(store: slots.store(1), seed: 7, sound: nil, opensWithTitle: true, defaults: defaults)
            session.arePicturesReady = true
            return session
        }
        func waitForScene(_ session: GameSession) async throws {
            for _ in 0..<100 where session.story == nil { try await Task.sleep(for: .milliseconds(50)) }
        }
        let first = open()
        first.start()
        try await waitForScene(first)
        first.save()
        let again = open()
        #expect(again.hasGame && again.game.world.seed == first.game.world.seed)
        again.start()
        try await waitForScene(again)
        #expect(again.story?.scene == .opening)
        again.skipStory()
        for _ in 0..<400 where again.story != nil { again.frame(elapsed: 0.1) }
        for _ in 0..<100 where again.screen == .riding { try await Task.sleep(for: .milliseconds(50)) }
        again.save()
        let last = open()
        last.start()
        #expect(last.screen == .play)
    }

    /// Somebody looks at the title of a new game and puts the phone away. The next time it still begins with the opening.
    @Test func onlyLookingAtTheTitleKeepsNoGame() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = SaveStore(directory: folder), session = GameSession(store: store, sound: nil, opensWithTitle: true)
        session.frame(elapsed: 0.01)
        session.open(.settings)
        session.frame(elapsed: 0.01)
        session.resignedActive()
        session.save()
        #expect(!GameSession(store: store, sound: nil, opensWithTitle: true).hasGame)
        session.close()
        session.becameActive()
        session.start()
        session.finishSaving()
        #expect(store.load() != nil)
    }

    /// Each saved game keeps what was learned in it, and erasing one forgets it.
    @Test func lessonsBelongToTheirGame() throws {
        let name = UUID().uuidString, defaults = try #require(UserDefaults(suiteName: name))
        let folder = FileManager.default.temporaryDirectory.appending(path: name)
        defer { defaults.removePersistentDomain(forName: name); try? FileManager.default.removeItem(at: folder) }
        let slots = SaveSlots(folder: folder, defaults: defaults)
        func open(_ slot: Int) -> GameSession { GameSession(store: slots.store(slot), seed: 7, sound: nil, defaults: defaults, slot: slot) }
        let first = open(1)
        first.step(Input())
        #expect(first.lesson == .walk)
        for _ in 0..<480 { first.step(Input(move: Vec2(1, 0))) }
        #expect(first.lesson != .walk)
        first.save()
        let again = open(1), other = open(2)
        again.step(Input())
        other.step(Input())
        #expect(again.lesson != .walk && other.lesson == .walk)
        again.forgetLessons()
        again.step(Input())
        #expect(again.lesson == .walk)
        other.save()
        #expect(defaults.data(forKey: GameSession.lessonsKey(slot: 2)) != nil)
        slots.erase(2)
        #expect(defaults.data(forKey: GameSession.lessonsKey(slot: 2)) == nil && defaults.data(forKey: GameSession.lessonsKey(slot: 1)) != nil)
    }

    @Test func theMapShowsTheWholeWayDown() throws {
        let game = try game(reached: [.village, .cedarHalf]), map = MapState(world: game.world, progress: game.progress, player: game.player.position)
        let stops = map.markers.compactMap { marker -> (LiftStop, Bool)? in if case .lift(let stop, let isOpen) = marker.kind { (stop, isOpen) } else { nil } }
        #expect(stops.map(\.0) == LiftStop.allCases.filter { $0 != .village } && stops.filter(\.1).map(\.0) == [.cedarHalf])
        #expect(MapBand.all(height: map.height).count == 6 && Set(LiftStop.allCases.map(\.title)).count == 7)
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
        #expect(!session.isPaused && session.framesNeeded == 120)
        session.pause()
        #expect(session.framesNeeded == 60)
        session.open(.map)
        #expect(session.framesNeeded == 30 && session.screen == .map && !session.map.open.isEmpty)
        session.close()
        #expect(session.screen == .pause)
        session.close()
        #expect(session.screen == .play)
        session.isAskingToGoHome = true
        session.step(Input())
        #expect(session.game.time == time)
    }

    /// What was earned in the village is told when play goes on, once, and what a save had earned already is not told at all.
    @Test func anAchievementIsToldWhenPlayGoesOn() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        var text = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(Game(world: World(seed: 7)))) as? [String: Any])
        var progress = try #require(text["progress"] as? [String: Any])
        progress["gold"] = 10
        text["progress"] = progress
        let store = SaveStore(directory: folder)
        try store.save(JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: text)))

        let session = GameSession(store: store, sound: nil)
        #expect(session.game.deeds.earned == [.firstGold])
        session.openVillage()
        session.make(.lanterns)
        session.frame(elapsed: 0.1)
        #expect(session.achievement == nil)
        session.close()
        // The first prompts go first. When nobody follows one it goes away for a while.
        for _ in 0..<60 { session.step(Input()) }
        session.frame(elapsed: 0.1)
        #expect(session.lesson == .walk && session.achievement == nil)
        for _ in 0..<1200 { session.step(Input()) }
        for _ in 0..<12 { session.frame(elapsed: 0.1) }
        #expect(session.lesson == nil && session.achievement == .firstRepair)
        for _ in 0..<40 { session.frame(elapsed: 0.1) }
        #expect(session.achievement == nil)

        session.pause()
        session.open(.achievements)
        #expect(session.screen == .achievements && AchievementsState(session.game).earned == 2)
        // Finn is not even counted until he is found.
        #expect(AchievementsState(session.game).total == Achievement.allCases.count - 1)
        session.close()
        #expect(session.screen == .pause)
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
        #expect(session.game.progress.isFinished)

        // The credits follow by themselves, and can be skipped.
        #expect(session.screen == .riding)
        // While it grows dark the last picture stays, and not the village as it is in the game.
        #expect(session.story == nil && session.storyFrame(SIMD2(440, 956)) != nil)
        for _ in 0..<100 where session.story == nil { try await Task.sleep(for: .milliseconds(50)) }
        #expect(session.story?.scene == .credits && session.screen == .story && session.nextRow == nil)
        for _ in 0..<30 { session.frame(elapsed: 0.1) }
        _ = session.storyFrame(SIMD2(440, 956))
        #expect(session.storyCard?.title == "Kinmyaku" && session.storyCardStrength == 1)
        #expect(session.canSkipStory)
        session.skipStory()
        #expect(session.nextRow == 0)
        for _ in 0..<40 where session.story != nil { session.frame(elapsed: 0.1) }
        #expect(session.screen == .play && session.story == nil && session.storyCard == nil && session.nextRow == nil)
        #expect(session.storyFrame(SIMD2(440, 956)) == nil)

        // They can be watched again from the village, all the way through. The village is loaded before the eye gets there.
        session.showCredits()
        for _ in 0..<100 where session.story == nil { try await Task.sleep(for: .milliseconds(50)) }
        #expect(session.story?.scene == .credits)
        var hadWarning = false
        for _ in 0..<1300 where session.story != nil {
            session.frame(elapsed: 0.1)
            guard let row = session.storyFrame(SIMD2(440, 956))?.view.camera.y else { continue }
            if row > 200, session.nextRow == 0 { hadWarning = true }
        }
        #expect(hadWarning && session.screen == .play && session.story == nil && session.storyCard == nil)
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
