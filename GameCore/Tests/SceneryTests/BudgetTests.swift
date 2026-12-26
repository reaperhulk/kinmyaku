import Foundation
@testable import GameCore
import Testing
@testable import Scenery

/// What a picture may cost, so that new art cannot slowly make the game heavy. PERFORMANCE.md explains the numbers.
/// `REPORT=1 ./test.sh GameCore` writes what everything costs now to GameCore/.build/costs.txt.
@Suite struct BudgetTests {
    /// The screens of the iPhone 18 Pro Max and of the open Duo, both ways, in tiles.
    private static let screens = [SIMD2<Float>(440, 956), SIMD2(956, 440), SIMD2(669, 951), SIMD2(951, 669)].map { $0 / 56 / 2 }

    struct Cost {
        var parts = 0, batches = 0
        /// How many times the parts would cover the screen.
        var layers: Float = 0
        /// Megabytes of pictures, as the phone keeps them.
        var memory: Float = 0

        mutating func grow(to other: Cost) {
            (parts, batches, layers, memory) = (max(parts, other.parts), max(batches, other.batches), max(layers, other.layers), max(memory, other.memory))
        }
    }

    /// A phone keeps a colour in two bytes instead of four, a glow is a quarter of the pixels at one byte, and there are two smaller copies.
    private static func memory(_ sheet: PartSheet) -> Float { sheet.side * Float(sheet.height) * (2 + 0.25) * 1.3125 / 1_000_000 }

    private static func cost(_ picture: Scenery.Picture, _ sheets: [SceneName: PartSheet], _ view: View) -> Cost {
        let low = view.camera - view.reach, high = view.camera + view.reach
        var covered: Float = 0
        for batch in picture.batches {
            for part in picture.instances[batch.range] where part.opacity > 0 {
                for piece in sheets[batch.set]!.pieces(of: part).map(\.corner) {
                    let corners = [SIMD2(0, 0), SIMD2(1, 0), SIMD2(0, 1), SIMD2(1, 1)].map { (at: SIMD2<Float>) in
                        part.place(SIMD2(part.box.x, part.box.y) + (SIMD2(piece.x, piece.y) + at * SIMD2(piece.z, piece.w)) * SIMD2(part.box.z, part.box.w))
                    }
                    var (from, to) = (corners[0], corners[0])
                    for corner in corners { (from, to) = (pointwiseMin(from, corner), pointwiseMax(to, corner)) }
                    let size = pointwiseMax(pointwiseMin(to, high) - pointwiseMax(from, low), .zero)
                    covered += size.x * size.y
                }
            }
        }
        let screen = 4 * view.reach.x * view.reach.y
        return Cost(parts: picture.instances.count, batches: picture.batches.count, layers: covered / screen)
    }

    private static func sheets() throws -> [SceneName: PartSheet] {
        Dictionary(uniqueKeysWithValues: try SceneName.allCases.map { ($0, try sheet($0)) })
    }

    /// What each flourish adds where it adds the most, on every screen.
    private static func costsOfFlourishes(_ sheets: [SceneName: PartSheet], _ skies: Skies) throws -> [String] {
        var game = Game(world: World(seed: 1)), most: [Flourish: Cost] = [:]
        game.progress.repairs = Set(Repair.allCases)
        var scenery = Scenery(game.world, sheets: sheets, skies: skies)
        for sky in [SkyName.night, .dusk, .dawn] {
            scenery.show(SkyState(sky), atOnce: true)
            for (index, camera) in (stride(from: Float(-36), through: 76, by: 8).map { SIMD2($0, -0.4) } + stride(from: Float(20), to: 300, by: 7).map { SIMD2(20, $0) }).enumerated() {
                scenery.showFireworks(at: Float(index) * 1.3)
                for reach in screens {
                    let view = View(camera: camera, reach: reach)
                    scenery.flourishes = []
                    let plain = cost(scenery.picture(game, view, time: Double(index), blend: 1), sheets, view)
                    for flourish in Flourish.allCases {
                        scenery.flourishes = [flourish]
                        var more = cost(scenery.picture(game, view, time: Double(index), blend: 1), sheets, view)
                        (more.parts, more.batches, more.layers) = (more.parts - plain.parts, more.batches - plain.batches, more.layers - plain.layers)
                        most[flourish, default: Cost()].grow(to: more)
                    }
                }
            }
        }
        return Flourish.allCases.map { flourish in
            let cost = most[flourish] ?? Cost()
            return String(format: "+ %@: %d parts, %d batches, %.2f layers", flourish.rawValue, cost.parts, cost.batches, cost.layers)
        }
    }

    @Test func picturesStayWithinTheirBudget() throws {
        let sheets = try Self.sheets(), memory = sheets.mapValues(Self.memory)
        let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../Assets/World").standardizedFileURL
        let skies = try JSONDecoder().decode(Skies.self, from: Data(contentsOf: root.appending(path: "skies.json")))
        let isReport = ProcessInfo.processInfo.environment["REPORT"] != nil
        // What is drawn without its pictures is not there.
        var costs: [String: Cost] = [:], missing: [String: Set<SceneName>] = [:]
        func look(_ place: String, _ scenery: Scenery, _ game: Game, _ camera: SIMD2<Float>, _ time: Double) {
            let sets = scenery.sets(near: camera.y, column: camera.x, repairs: game.progress.repairs), used = sets.reduce(0) { $0 + memory[$1]! }
            for reach in Self.screens {
                let view = View(camera: camera, reach: reach)
                let picture = scenery.picture(game, view, time: time, blend: 1)
                missing[place, default: []].formUnion(Set(picture.batches.filter { !$0.range.isEmpty }.map(\.set)).subtracting(sets))
                var cost = Self.cost(picture, sheets, view)
                cost.memory = used
                costs[place, default: Cost()].grow(to: cost)
            }
        }
        for seed in 1...(isReport ? 6 : 1) {
            var game = Game(world: World(seed: UInt64(seed)))
            var scenery = Scenery(game.world, sheets: sheets, skies: skies)
            for row in stride(from: Float(16), to: 306, by: 4) {
                let place = Int(row) < Layer.allCases.count * Layer.rows ? "\(Layer.at(depth: Int(row)))" : "theSeam"
                for column in stride(from: Float(6), through: 34, by: 7) { look(place, scenery, game, SIMD2(column, row), Double(row)) }
            }
            for place in SidePlace.allCases {
                for row in stride(from: Float(place.top), to: Float(place.top + place.room.height), by: 4) {
                    for column in stride(from: Float(6), through: 34, by: 7) { look(place.rawValue, scenery, game, SIMD2(column, row), Double(row)) }
                }
            }
            for isMended in [false, true] {
                game.progress.repairs = isMended ? Set(Repair.allCases) : []
                for sky in SkyName.allCases {
                    scenery.show(SkyState(sky), atOnce: true)
                    for column in stride(from: Float(-36), through: 76, by: 4) { look(isMended ? "festival" : "broken village", scenery, game, SIMD2(column, -0.4), Double(column)) }
                }
            }
        }
        for (place, sets) in missing { #expect(sets.isEmpty, "\(place) draws from \(sets), which nobody has loaded") }
        for (place, cost) in costs {
            // The street is drawn back to front, with snow, the shrine and the festival from sets of their own in between.
            let isVillage = place.hasSuffix("village") || place == "festival"
            #expect(cost.parts <= (isVillage ? 600 : 300), "\(place) draws \(cost.parts) parts")
            #expect(cost.batches <= (isVillage ? 80 : 24), "\(place) has \(cost.batches) batches")
            #expect(cost.layers <= 5, "\(place) covers the screen \(cost.layers) times")
            #expect(cost.memory <= 100, "\(place) needs \(cost.memory) MB of pictures")
        }
        guard isReport else { return }
        var lines = try Self.costsOfFlourishes(sheets, skies)
        for (place, cost) in costs.sorted(by: { $0.key < $1.key }) {
            lines.append(String(format: "%@: %d parts, %d batches, %.1f layers, %.0f MB", place, cost.parts, cost.batches, cost.layers, cost.memory))
        }
        for (set, size) in memory.sorted(by: { $0.value > $1.value }) {
            let sheet = sheets[set]!, used = sheet.pieces.reduce(0) { $0 + $1.page.z * $1.page.w }
            lines.append(String(format: "  %@: %.0f MB, %.0f %% of it pieces", set.rawValue, size, 100 * used))
        }
        try lines.joined(separator: "\n").write(to: root.appending(path: "../../GameCore/.build/costs.txt").standardizedFileURL, atomically: true, encoding: .utf8)
    }
}
