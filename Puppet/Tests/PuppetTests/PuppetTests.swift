import Foundation
import Testing
@testable import Puppet

/// An arm that points right from the ground, with a strand of hair at its end.
private func rig(_ change: (String) -> String = { $0 }) throws -> Rig {
    try Rig(json: Data(change("""
    {"unitsPerTile": 100,
     "bones": [{"name": "arm", "x": 0, "y": 0, "angle": 0, "length": 100},
               {"name": "hair", "parent": "arm", "x": 100, "y": 0, "angle": 90, "length": 50}],
     "parts": [{"name": "arm", "color": "coat", "vertices": [[0, 0], [100, 0], [100, 50]], "triangles": [0, 1, 2],
                "weights": [[["arm", 1]], [["arm", 2]], [["hair", 1]]],
                "lines": [{"points": [0, 1]}]},
               {"name": "open", "color": "eye", "group": "eyes", "option": "open", "vertices": [], "triangles": [], "weights": []},
               {"name": "shut", "color": "eye", "group": "eyes", "option": "shut", "vertices": [], "triangles": [], "weights": []}],
     "springs": [{"bones": ["hair"], "stiffness": 60, "damping": 5}],
     "clips": {
       "idle": {"duration": 1, "loops": true},
       "raise": {"duration": 1, "bones": {"arm": {"angle": [[0, 0], [1, -90]]}}},
       "wave": {"duration": 1, "loops": true, "bones": {"arm": {"angle": [[0, 0], [0.25, 20], [0.75, -20]]}}, "marks": [[0.95, "beat"]]},
       "blink": {"duration": 0.3, "shows": {"eyes": [[0, "shut"]]}}}}
    """).utf8))
}

private func near(_ a: Point, _ b: Point, _ slack: Double = 0.001) -> Bool { hypot(a.x - b.x, a.y - b.y) < slack }

@Suite struct PuppetTests {
    @Test func restPoseMatchesTheDrawing() throws {
        var puppet = Puppet(rig: try rig())
        puppet.position = Point(5, 3)
        puppet.settle()
        #expect(near(puppet.vertices[1], Point(6, 3)) && near(puppet.vertices[2], Point(6, 3.5)))
        puppet.facing = -1
        puppet.settle()
        #expect(near(puppet.vertices[1], Point(4, 3)) && near(puppet.vertices[2], Point(4, 3.5)))
    }

    @Test func clipTurnsTheArmAndHoldsItsEnd() throws {
        var puppet = Puppet(rig: try rig())
        puppet.play("raise", fade: 0)
        for _ in 0..<240 { puppet.update(1 / 120.0) }
        #expect(near(puppet.vertices[1], Point(0, -1)))
    }

    @Test func loopHasNoJumpAtItsJoin() throws {
        var puppet = Puppet(rig: try rig())
        puppet.play("wave", fade: 0)
        var last = puppet.vertices[1], steps: [Double] = []
        var beats = 0
        for _ in 0..<360 {
            beats += puppet.update(1 / 120.0).count
            steps.append(hypot(puppet.vertices[1].x - last.x, puppet.vertices[1].y - last.y))
            last = puppet.vertices[1]
        }
        #expect(steps.max()! < 0.03)
        #expect(zip(steps.dropFirst(2), steps.dropFirst(3)).allSatisfy { abs($0 - $1) < 0.003 })
        #expect(beats == 3)
    }

    @Test func changingClipsFadesInsteadOfJumping() throws {
        var puppet = Puppet(rig: try rig())
        puppet.play("raise", fade: 0)
        for _ in 0..<120 { puppet.update(1 / 120.0) }
        puppet.play("idle", fade: 0.25)
        var last = puppet.vertices[1], biggest = 0.0
        for _ in 0..<60 {
            puppet.update(1 / 120.0)
            biggest = max(biggest, hypot(puppet.vertices[1].x - last.x, puppet.vertices[1].y - last.y))
            last = puppet.vertices[1]
        }
        #expect(near(last, Point(1, 0)))
        #expect(biggest < 0.12)
    }

    @Test func blinkShowsBrieflyOverAnotherClip() throws {
        var puppet = Puppet(rig: try rig())
        let shut = puppet.rig.parts[2]
        puppet.play("wave")
        #expect(!puppet.isShown(shut))
        puppet.play("blink", layer: 1, fade: 0)
        puppet.update(0.1)
        #expect(puppet.isShown(shut) && puppet.isPlaying("wave"))
        for _ in 0..<60 { puppet.update(1 / 60.0) }
        #expect(!puppet.isShown(shut) && !puppet.isPlaying("blink"))
    }

    @Test(arguments: [30.0, 60, 120]) func hairLagsThenSettles(rate: Double) throws {
        var puppet = Puppet(rig: try rig())
        var trailing = 0.0
        for _ in 0..<Int(rate / 2) {
            puppet.position.x += 5 / rate
            puppet.update(1 / rate)
            trailing = min(trailing, puppet.vertices[2].x - puppet.vertices[1].x)
        }
        #expect(trailing < -0.1)
        for _ in 0..<Int(rate * 4) { puppet.update(1 / rate) }
        #expect(near(puppet.vertices[2], Point(puppet.vertices[1].x, 0.5), 0.01))
        // Riding the lift must not whip it across the screen.
        puppet.position.y = 60
        puppet.update(1 / rate)
        #expect(near(puppet.vertices[2], Point(puppet.vertices[1].x, 60.5), 0.01))
    }

    @Test(arguments: [
        ("\"parent\": \"arm\"", "\"parent\": \"leg\""), ("[0, 1, 2]", "[0, 1, 9]"),
        ("[[\"arm\", 2]]", "[[\"arm\", 0]]"), ("[1, -90]", "[3, -90]"),
    ]) func mistakesInAFileAreReported(find: String, replace: String) {
        #expect(throws: RigError.self) { try rig { $0.replacingOccurrences(of: find, with: replace) } }
    }
}
