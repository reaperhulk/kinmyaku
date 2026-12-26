import Foundation
@testable import GameCore
import Testing
@testable import Scenery

@Suite struct SceneSoundsTests {
    private static let assets = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../Assets").standardizedFileURL
    private static func sheets() throws -> [SceneName: PartSheet] { Dictionary(uniqueKeysWithValues: try SceneName.allCases.map { ($0, try sheet($0)) }) }

    @Test func everySoundHasItsFileAndEveryPartExists() throws {
        for name in SceneSounds.files {
            #expect(FileManager.default.fileExists(atPath: Self.assets.appending(path: "Sounds/\(name).wav").path), "\(name)")
        }
        let parts = Set(try Self.sheets().values.flatMap(\.parts.keys))
        for part in SceneSounds.voices.keys { #expect(parts.contains(part), "\(part)") }
        struct Entry: Decodable { let name: String; let loop: [Int]? }
        let entries = try JSONDecoder().decode([Entry].self, from: Data(contentsOf: Self.assets.appending(path: "Sounds/sounds.json")))
        for name in SceneSounds.loops { #expect(entries.first { $0.name == name }?.loop?.count == 2, "\(name)") }
    }

    @Test func aWaterfallGrowsLouderAsSheComesNear() {
        var sounds = SceneSounds(), last: Float = 0
        for x in stride(from: Float(12), through: 0, by: -1) {
            _ = sounds.update([.init(part: "waterfall", place: .zero), .init(part: "waterfall", place: SIMD2(-3, 0))], listener: SIMD2(x, 0), isMoving: true, elapsed: 0.25)
            let volume = sounds.volumes["waterfall_loop"] ?? 0
            #expect(volume >= last && volume <= 1)
            if x >= SceneSounds.reach { #expect(volume == 0) }
            last = volume
        }
        #expect(last == 1)
    }

    @Test func thingsSoundNowAndThenAndNeverTheSameTakeTwice() {
        var sounds = SceneSounds(), heard: [(name: String, time: Float)] = []
        let things = ["bamboo_1", "deer_scarer", "wish_plaques", "well_bucket", "hang_cranes"].map { SceneSounds.Thing(part: $0, place: SIMD2(4, 0)) }
        for step in 0..<2400 {
            for cue in sounds.update(things, listener: .zero, isMoving: false, elapsed: 0.25) {
                #expect(cue.volume > 0 && cue.volume < 1 && cue.side > 0)
                heard.append((cue.name, Float(step) * 0.25))
            }
        }
        // Ten minutes beside five things.
        #expect((80...260).contains(heard.count), "\(heard.count)")
        for (one, next) in zip(heard, heard.dropFirst()) { #expect(next.time - one.time >= SceneSounds.pause) }
        let knocks = heard.map(\.name).filter { $0.hasPrefix("bamboo") }
        for (one, next) in zip(knocks, knocks.dropFirst()) { #expect(one != next) }
    }

    @Test func aChimeRingsOnceWhenSheBrushesPast() {
        var sounds = SceneSounds(), count = 0
        for step in 0..<8 {
            // The first wait is at least a second, so what sounds sooner was touched.
            count += sounds.update([.init(part: "toy_ball", place: .zero)], listener: SIMD2(Float(step) * 0.2 - 0.8, 0.5), isMoving: true, elapsed: 0.1).count
        }
        #expect(count == 1)
        for _ in 0..<5 { count += sounds.update([.init(part: "toy_ball", place: .zero)], listener: .zero, isMoving: false, elapsed: 0.1).count }
        #expect(count == 1)
    }

    @Test func gatesAndRoomsSoundTheFirstTime() {
        var sounds = SceneSounds()
        func names(_ gate: Int?, _ room: String?) -> [String] { sounds.update([], listener: .zero, isMoving: true, gate: gate, room: room, elapsed: 0.25).map(\.name) }
        #expect(names(2, nil) == ["gate_2"])
        #expect(names(2, "treasury") == ["room_entered"])
        #expect(names(3, "treasury") == ["gate_3"])
        #expect(names(2, "treasury").isEmpty)
    }

    @Test func lampsAreHeardWhenNightFalls() {
        var sounds = SceneSounds()
        func names(_ sky: SkyName) -> [String] { sounds.update([], listener: .zero, isMoving: false, sky: SkyState(sky), elapsed: 0.25).map(\.name) }
        #expect(names(.night).isEmpty)
        #expect(names(.day).isEmpty)
        #expect(names(.dusk) == ["lamps_lit"])
        #expect(names(.night).isEmpty)
    }

    /// In the real mountain and village, so that names and places are known to fit together.
    @Test func everyPlaceHasSomethingToHear() throws {
        let sheets = try Self.sheets()
        var game = Game(world: World(seed: 7))
        let scenery = Scenery(game.world, sheets: sheets)
        func parts(_ x: Float, _ y: Float) -> Set<String> { Set(scenery.things(game, View(camera: SIMD2(x, y), reach: SIMD2(9, 9))).map(\.part)) }
        #expect(!parts(11, 0).contains("wind_chime"))
        game.progress.repairs = Set(Repair.allCases)
        #expect(parts(11, 0).isSuperset(of: ["wind_chime", "tea_curtain"]) && parts(-32, 0).contains("windmill_sails"))
        for layer in Layer.allCases {
            var all: Set<String> = []
            for y in stride(from: 6, to: Layer.rows, by: 9) { for x in [8, 20, 32] { all.formUnion(parts(Float(x), Float(layer.rawValue * Layer.rows + y))) } }
            #expect(all.count >= 6, "\(layer) has only \(all)")
        }
        let gate = try #require(scenery.dressing.gates.gates.first)
        #expect(scenery.gate(at: SIMD2(Float(gate.foot.x) + 0.5, Float(gate.foot.y) + 1)) == gate.border)
        #expect(scenery.gate(at: SIMD2(20, -0.1)) == nil)
    }
}
