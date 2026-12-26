import Foundation
import Testing
@testable import Puppets

/// Arms and legs are drawn with one shape, for everybody.
@Suite struct LimbTests {
    private func limb(_ bend: Double, upper: Double = 60, lower: Double = 62, turned angle: Double = 0.4) -> Limb {
        let joint = Point(cos(angle), sin(angle)) * upper
        return Limb(root: .zero, joint: joint, end: joint + Point(cos(angle + bend), sin(angle + bend)) * lower)
    }

    @Test func theInsideOfABendNeverCrossesItself() {
        for bend in stride(from: -3.1, through: 3.1, by: 0.02) {
            for wide in [15.0, 30, 48] {
                let limb = limb(bend), cloth = limb.cloth(cap: true, width: Limb.width(wide * 1.3, wide, wide * 0.7))
                let inside = bend > 0 ? cloth.right : cloth.left, outside = bend > 0 ? cloth.left : cloth.right
                // The inner corner lies on the line that halves the bend, so neither half can get past it.
                let half = Point(cos(0.4 + bend / 2), sin(0.4 + bend / 2)), count = inside.count
                for (i, p) in inside.enumerated() where i > 3 {
                    let past = ((p - limb.joint) * half).sum()
                    #expect(i < count / 2 ? past < 0.01 : i > count / 2 + 4 ? past > -0.01 : true, "bend \(bend) point \(i)")
                }
                // The outside of the elbow keeps its distance to the joint, however far it is bent.
                #expect(outside.allSatisfy { length($0 - limb.joint) > wide * 0.42 })
            }
        }
    }

    @Test func bendingIsSmooth() {
        var last: Limb.Cloth?
        for bend in stride(from: -3.0, through: 3.0, by: 0.01) {
            let cloth = limb(bend).cloth(cap: true, width: Limb.width(38, 28, 18))
            if let last {
                #expect(cloth.edges.count == last.edges.count)
                #expect(zip(cloth.edges, last.edges).allSatisfy { length($0 - $1) < 4 }, "bend \(bend)")
            }
            last = cloth
        }
    }

    @Test func patternsLieOnTheCloth() {
        let limb = limb(1.2), cloth = limb.cloth(width: { _ in 20 })
        #expect(length(cloth.at(0, 0) - limb.root) < 0.01 && length(cloth.at(0, 1) - limb.end) < 0.01)
        #expect(length(cloth.at(0, 0.25) - limb.at(0.5)) < 1.5)
        #expect(abs(limb.angle - 1.6) < 1e-9 && abs(limb.bent - 1.2) < 1e-9)
    }
}
