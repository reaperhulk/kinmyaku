import Foundation
import GameCore

/// The paper umbrella and the festival rocket.
extension Miner {
    /// Both come out and go away within a moment.
    mutating func updateFlight(_ dt: Double) {
        umbrella += clamp((isDrifting ? 1 : 0) - umbrella, -dt / 0.12, dt / 0.14)
        rocket += clamp((isFlying ? 1 : 0) - rocket, -dt / 0.3, dt / 0.06)
        canopy.step(toward: clamp(speed.x * turn * 0.05, -0.3, 0.3) + 0.05 * sin(time * 2.1), dt)
    }

    /// She hangs from the umbrella with one arm up, and her legs swing a little behind.
    func drifting() -> Pose {
        let along = clamp(speed.x * facing * 0.05, -0.3, 0.3)
        var out = Pose(hips: Point(-8, 4), lean: 0.05 + along * 0.4, bend: -0.04, head: -0.10)
        let kick = 0.08 * sin(time * 2.6)
        out.near = Self.hangingFoot(out.hips, along * 0.8 - 0.16 + kick, 178, 40)
        out.far = Self.hangingFoot(out.hips, along * 0.8 + 0.20 - kick, 164, 54)
        out.hand = Point(26, -452)
        out.lampHand = Point(92, -282 + 6 * sin(time * 2.6))
        return out
    }

    /// Straight as an arrow, with the free arm at her side.
    func rocketing() -> Pose {
        let shake = sin(time * 61) * 2
        var out = Pose(hips: Point(0, -4), lean: 0.10, bend: -0.06, head: -0.20)
        out.near = Self.hangingFoot(out.hips, 0.10 + shake * 0.01, 186, 60)
        out.far = Self.hangingFoot(out.hips, 0.30 - shake * 0.01, 176, 66)
        out.hand = Point(-46, -214 + shake)
        out.lampHand = Point(100, -300 - shake)
        return out
    }

    func drawUmbrella(_ mesh: inout Mesh) {
        guard umbrella > 0.02 else { return }
        let hand = place(joints.nearArm.end), open = lerp(0.16, 1, umbrella * umbrella * (3 - 2 * umbrella))
        func move(_ p: Point) -> Point { hand + turned(Point(p.x * lerp(open, 1, p.y > -30 ? 1 : 0), p.y * lerp(1.18, 1, open)), canopy.value * side) }
        mesh.band(ribbon([Point(0, 26), Point(0, -176)], width: { _ in 7 }).map(move), .wood, line: 0.8)
        mesh.fill(.kept("M-196,-98C-176,-168 -92,-214 0,-218C92,-214 176,-168 196,-98C164,-118 134,-118 104,-98C72,-120 34,-120 0,-98C-34,-120 -72,-120 -104,-98C-134,-118 -164,-118 -196,-98Z"), .sash, by: move)
        mesh.fill(.kept("M104,-98C92,-152 52,-200 0,-218C92,-214 176,-168 196,-98C164,-118 134,-118 104,-98Z"), .lip, line: 0, by: move)
        mesh.fill(.kept("M-64,-138C-52,-172 -30,-200 0,-212C30,-200 52,-172 64,-138C36,-148 -36,-148 -64,-138Z"), .trim, line: 0, by: move)
        for x in [-104.0, 0, 104] { mesh.stroke([Point(x, -98), Point(x * 0.86, -146), Point(x * 0.5, -194), Point(0, -218)].map(move), .key, 0.6) }
        // An old tear, joined with gold.
        mesh.band(ribbon([Point(64, -196), Point(92, -168), Point(98, -146), Point(140, -122)], width: { 9 * (1 - 0.5 * $0) }).map(move), .gold, line: 0.5)
        mesh.round(ellipse(Point(0, -220), 8, 8, detail: 10).map(move), .gold, line: 0.8)
    }

    /// Tied to her back, with a tail of fire while it burns.
    func drawRocket(_ mesh: inout Mesh) {
        guard rocket > 0.02 else { return }
        let grip = placeBody(Point(-88, -258))
        func move(_ p: Point) -> Point { grip + turned(Point(p.x * side, p.y) * lerp(0.7, 1, rocket), joints.chestAngle * side) }
        if isFlying {
            let long = 190 + 40 * sin(time * 71) + 22 * sin(time * 43)
            for (width, share, ink) in [(54.0, 1.0, Ink.glowLava), (35, 0.72, .glowPaper), (17, 0.45, .glowCore)] {
                let tail = (0...6).map { i in let t = Double(i) / 6; return Point(9 * sin(time * 37 + t * 7) * t, 74 + long * share * t) }
                mesh.band(ribbon(tail, width: { width * (1 - pow($0, 1.6)) + 1 }).map(move), ink, line: ink == .glowLava ? 0.8 : 0)
            }
        }
        mesh.band(ribbon([Point(20, -40), Point(20, 128)], width: { _ in 6 }).map(move), .wood, line: 0.7)
        mesh.fill(.kept("M-25,-70L25,-70L25,76L-25,76Z"), .sash, by: move)
        mesh.fill(.kept("M8,-70L25,-70L25,76L8,76Z"), .lip, line: 0, by: move)
        mesh.fill(.kept("M-33,-68C-20,-88 -8,-106 0,-128C8,-106 20,-88 33,-68Z"), .gold, by: move)
        for y in [-44.0, 46] { mesh.band(ribbon([Point(-26, y), Point(26, y)], width: { _ in 13 }).map(move), .trim, line: 0.6) }
    }
}
