import GameCore
import Testing
@testable import Puppets

@Suite struct CreaturePuppetTests {
    /// Plays the preview room: the creature by itself, then the miner beside it, then alone again.
    private func watch(_ kind: CreatureKind, _ look: (Mesh, Creature) -> Void) {
        var game = Game.room(for: kind), puppet = CreaturePuppet(game.creatures.all[0]), mesh = Mesh()
        for frame in 0..<(60 * 14) {
            let x = game.player.position.x, target = game.creatures.all[0].position.x - 1.2
            let stick = frame > 180 && frame < 600 ? (target - x > 0.15 ? 1.0 : 0) : frame >= 600 ? -0.8 : 0
            game.refresh()
            for _ in 0..<2 { _ = game.advance(Input(move: Vec2(stick, 0))) }
            puppet.update(1 / 60, game.creatures.all[0], miner: game.player.position)
            puppet.draw(into: &mesh)
            look(mesh, game.creatures.all[0])
        }
    }

    @Test(arguments: CreatureKind.allCases) func meshesAreSoundAndSmall(kind: CreatureKind) {
        var frame = 0
        watch(kind) { mesh, creature in
            frame += 1
            guard frame % 5 == 0 else { return }
            #expect(mesh.indices.count % 3 == 0 && mesh.indices.count / 3 <= 2000)
            #expect(mesh.indices.allSatisfy { $0 < mesh.vertices.count })
            let middle = SIMD2<Float>(Float(creature.middle.x), Float(creature.middle.y))
            // Everything drawn is finite, and close to where the rules say the creature is.
            #expect(mesh.vertices.allSatisfy { v in
                let gap = v.position - middle
                return abs(gap.x) < 1.2 && abs(gap.y) < 1.2 && abs(v.offset.x) < 9 && abs(v.offset.y) < 9
            })
        }
    }

    /// No part jumps between two frames. Smoke, bubbles and snow come and go, so only equal meshes are compared.
    @Test(arguments: CreatureKind.allCases) func nothingJumps(kind: CreatureKind) {
        var before: Mesh?, worst: Float = 0
        watch(kind) { mesh, _ in
            if let old = before, old.vertices.count == mesh.vertices.count {
                // Sorted, because a tail may move from behind the body to in front of it.
                for side in 0..<2 {
                    let steps = zip(old.vertices.map { $0.position[side] }.sorted(), mesh.vertices.map { $0.position[side] }.sorted()).map { abs($0 - $1) }.sorted()
                    // The largest step of nearly every point. A few drops of snow may start again.
                    worst = max(worst, steps[steps.count * 9 / 10])
                }
            }
            before = mesh
        }
        #expect(worst < 0.14, "a step of \(worst) tiles in one frame")
    }
}
