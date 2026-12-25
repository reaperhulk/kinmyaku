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
    private static func memory(_ sheet: PartSheet) -> Float { Float(sheet.width) * Float(sheet.height) * (2 + 0.25) * 1.3125 / 1_000_000 }

    private static func cost(_ picture: Scenery.Picture, _ view: View) -> Cost {
        let low = view.camera - view.reach, high = view.camera + view.reach
        var covered: Float = 0
        for part in picture.instances where part.opacity > 0 {
            let box = part.box
            let corners = [SIMD2(box.x, box.y), SIMD2(box.x + box.z, box.y), SIMD2(box.x, box.y + box.w), SIMD2(box.x + box.z, box.y + box.w)].map(part.place)
            var (from, to) = (corners[0], corners[0])
            for corner in corners { (from, to) = (pointwiseMin(from, corner), pointwiseMax(to, corner)) }
            let size = pointwiseMax(pointwiseMin(to, high) - pointwiseMax(from, low), .zero)
            covered += size.x * size.y
        }
        let screen = 4 * view.reach.x * view.reach.y
        return Cost(parts: picture.instances.count, batches: picture.batches.count, layers: covered / screen)
    }

    private static func sheets() throws -> [SceneName: PartSheet] {
        Dictionary(uniqueKeysWithValues: try SceneName.allCases.map { ($0, try sheet($0)) })
    }

    @Test func picturesStayWithinTheirBudget() throws {
        let sheets = try Self.sheets(), memory = sheets.mapValues(Self.memory)
        let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../Assets/World").standardizedFileURL
        let skies = try JSONDecoder().decode(Skies.self, from: Data(contentsOf: root.appending(path: "skies.json")))
        let isReport = ProcessInfo.processInfo.environment["REPORT"] != nil
        var costs: [String: Cost] = [:]
        func look(_ place: String, _ scenery: Scenery, _ game: Game, _ camera: SIMD2<Float>, _ time: Double) {
            let used = scenery.sets(near: camera.y, repairs: game.progress.repairs).reduce(0) { $0 + memory[$1]! }
            for reach in Self.screens {
                let view = View(camera: camera, reach: reach)
                var cost = Self.cost(scenery.picture(game, view, time: time, blend: 1), view)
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
            for isMended in [false, true] {
                game.progress.repairs = isMended ? Set(Repair.allCases) : []
                for sky in SkyName.allCases {
                    scenery.show(SkyState(sky), atOnce: true)
                    for column in stride(from: Float(4), through: 36, by: 4) { look(isMended ? "festival" : "broken village", scenery, game, SIMD2(column, -0.4), Double(column)) }
                }
            }
        }
        for (place, cost) in costs {
            // The street is drawn back to front, with snow, the shrine and the festival from sets of their own in between.
            let isVillage = place.hasSuffix("village") || place == "festival"
            #expect(cost.parts <= (isVillage ? 600 : 300), "\(place) draws \(cost.parts) parts")
            #expect(cost.batches <= (isVillage ? 80 : 24), "\(place) has \(cost.batches) batches")
            #expect(cost.layers <= 5, "\(place) covers the screen \(cost.layers) times")
            #expect(cost.memory <= (isVillage ? 175 : 140), "\(place) needs \(cost.memory) MB of pictures")
        }
        guard isReport else { return }
        var lines: [String] = []
        for (place, cost) in costs.sorted(by: { $0.key < $1.key }) {
            lines.append(String(format: "%@: %d parts, %d batches, %.1f layers, %.0f MB", place, cost.parts, cost.batches, cost.layers, cost.memory))
        }
        for (set, size) in memory.sorted(by: { $0.value > $1.value }) {
            let sheet = sheets[set]!, whole = sheet.side * Float(sheet.pages)
            lines.append(String(format: "  %@: %.0f MB, %.0f %% of its whole pages", set.rawValue, size, 100 * Float(sheet.width / Int(sheet.side) * sheet.height) / whole))
        }
        try lines.joined(separator: "\n").write(to: root.appending(path: "../../GameCore/.build/costs.txt").standardizedFileURL, atomically: true, encoding: .utf8)
    }
}
