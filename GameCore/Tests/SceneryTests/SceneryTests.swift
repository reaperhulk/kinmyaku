import Foundation
import GameCore
import Testing
@testable import Scenery

func sheet(_ scene: SceneName) throws -> PartSheet {
    let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../Assets/World/Parts")
    return try PartSheet(contentsOf: root.appending(path: "\(scene.rawValue)/parts.json").standardizedFileURL)
}

@Suite struct SceneryTests {
    /// Compares with places worked out by Art/world/play.py, which the artwork was judged with.
    @Test func partsMoveTheWayTheyWereDrawn() throws {
        let village = try sheet(.village), placements = village.scenes["village"]!
        let url = try #require(Bundle.module.url(forResource: "motion", withExtension: "json"))
        let samples = try JSONDecoder().decode([[Float]].self, from: Data(contentsOf: url))
        let view = View(camera: SIMD2(village.home, 0), reach: SIMD2(1000, 1000))
        #expect(samples.count > 300)
        for row in samples {
            let placement = placements[Int(row[0])]
            let family = placements.filter { $0.tag != nil && $0.tag == placement.parent } + [placement]
            let bendsAndSways = placement.part.hasPrefix("carp") || placement.part == "paper_streamer"
            var list: [PartInstance] = []
            Stage(village, family).add(to: &list, view, time: row[1], breeze: nil)
            let gap = try #require(list.last).place(SIMD2(row[4], row[5])) - SIMD2(row[2], row[3])
            // Bending and swaying are applied in the other order here, which moves these slightly.
            #expect((gap * gap).sum().squareRoot() < (bendsAndSways ? 0.05 : 0.01),
                    "\(placement.part) at \(row[1]) is off by \(gap)")
        }
    }

    @Test(arguments: SceneName.allCases) func everyPlacementHasItsPart(scene: SceneName) throws {
        let sheet = try sheet(scene)
        for (name, placements) in sheet.scenes {
            for placement in placements {
                #expect(sheet.parts[placement.part] != nil, "\(name) \(placement.part)")
                if let parent = placement.parent { #expect(placements.contains { $0.tag == parent }) }
            }
        }
        for part in sheet.parts.values {
            #expect(part.page < sheet.pages)
            #expect(part.rect[0] + part.rect[2] <= sheet.side && part.rect[1] + part.rect[3] <= sheet.side)
        }
    }

    @Test func repeatedPartsFillTheScreen() throws {
        let village = try sheet(.village)
        let sea = village.scenes["village"]!.filter { $0.part == "swell_near" }
        let stage = Stage(village, sea, offset: SIMD2(8, 0))
        for camera: Float in [4, 20, 36] {
            for time: Float in [0, 7.3, 900] {
                var list: [PartInstance] = []
                stage.add(to: &list, View(camera: SIMD2(camera, -0.4), reach: SIMD2(9, 9)), time: time, breeze: nil)
                let spans = list.map { ($0.origin.x + $0.box.x, $0.origin.x + $0.box.x + $0.box.z) }
                #expect(spans.first!.0 <= camera - 9 && spans.last!.1 >= camera + 9)
                for (a, b) in zip(spans, spans.dropFirst()) { #expect(abs(a.1 - b.0) < 0.001) }
            }
        }
    }

    @Test func instancesMatchTheShader() {
        #expect(MemoryLayout<PartInstance>.stride == 96)
    }
}
