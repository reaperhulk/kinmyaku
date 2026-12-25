import Foundation

/// Rose City: a scorpion, a scarab with its ball and a jerboa.
extension CreaturePuppet {
    /// Creeps about, then lifts its tail and rattles it before one quick jab.
    func drawScorpion(_ mesh: inout Mesh, _ ground: Frame) {
        let strike = mood == .act ? ramp(0, 0.10, moodTime) * (1 - ramp(0.25, 0.4, moodTime)) : 0
        let threat = max(notice, act)
        let body = ground.part(-10 * notice, -34 - 5 * threat + 3 * trot + 6 * bounce.value, turn: -0.07 * threat)

        func legs(_ far: Bool) {
            for i in 0..<4 {
                let x = -46 + 25 * Double(i), step = foot(Double(i) * 0.25 + (far ? 0.5 : 0), lift: 12)
                let hip = Point(x, -32), toe = Point(x + (Double(i) - 1.5) * 13 + (far ? 9 : 0), 0) + step
                let knee = Point((hip.x + toe.x) / 2 + (Double(i) - 1.5) * 9, -54 + step.y * 0.6 + (far ? -5 : 0))
                mesh.tube(Tube([hip, knee, toe], [9, 9, 4], in: ground, detail: 3), far ? .boot2 : .ginger, line: 0.7)
            }
        }
        legs(true)

        // Six beads and a sting, held in a curl over its back. Striking throws the curl forward.
        let shiver = notice * 0.05 * sin(time * 52)
        var at = Point(-62, -8), angle = lerp(-2.72, -2.25, threat) + 0.06 * sin(time * 1.3)
        var beads: [(Point, Double)] = []
        for i in 0..<6 {
            let bend = lerp(0.50 + 0.03 * sin(time * 1.3 + Double(i)), 0.40, threat) + shiver - 0.10 * strike * (i < 3 ? -1.6 : 1.4)
            at += Point(cos(angle), sin(angle)) * (i == 5 ? 25 : 27)
            beads.append((at, angle))
            angle += bend
        }
        for (i, (p, a)) in beads.enumerated().reversed() where i < 5 {
            let size = 17 - 1.2 * Double(i)
            mesh.oval(0, 0, size * 1.05, size * 0.86, i % 2 == 0 ? .ginger2 : .ginger, in: body.part(p.x, p.y, turn: a), detail: 14)
        }
        let tip = body.part(beads[5].0.x, beads[5].0.y, turn: beads[5].1 + 0.55 + 0.5 * strike)
        mesh.blob([Point(8, -12), Point(34, -6), Point(44, 10), Point(28, 4), Point(8, 13), Point(-4, 0)], .dark, in: tip)
        mesh.oval(0, 0, 15, 14, .ginger2, in: tip, detail: 14)
        if notice > 0.4 { for k in [-1.0, 1] { mesh.line([Point(-4, k * 24), Point(-2, k * 34 + 3 * sin(time * 40))], .key, 1.2, in: tip) } }

        arm(&mesh, body, far: true, threat, strike)
        let trunk = Tube([Point(-64, -4), Point(-20, -9), Point(26, -9), Point(58, -6)], [30, 50 + 1.5 * breath, 54 + breath, 40], in: body)
        mesh.tube(trunk, .ginger2, line: 0)
        mesh.patch(trunk, 0, 1, across: 0.66, 1, .apricot)
        for i in 0..<5 {
            let t = 0.12 + 0.15 * Double(i)
            mesh.stroke([trunk.point(t, across: 0), trunk.point(t + 0.03, across: 0.35), trunk.point(t, across: 0.72)], .ginger, 1.6)
        }
        mesh.outline(trunk)
        for x in [48.0, 64] {
            mesh.oval(x, -23, 8.5, 8.5, .white, line: 0.7, in: body, detail: 12)
            mesh.oval(x + 2 + 2 * look.x, -22 + 2 * look.y, 4.2, 5 * max(eyes, 0.15), .dark, line: 0, in: body, detail: 10)
        }
        if threat > 0.4 { mesh.line([Point(40, -37), Point(56, -31)], .key, 1.4, in: body); mesh.line([Point(76, -36), Point(61, -31)], .key, 1.4, in: body) }
        legs(false)
        arm(&mesh, body, far: false, threat, strike)
    }

    private func arm(_ mesh: inout Mesh, _ body: Frame, far: Bool, _ threat: Double, _ strike: Double) {
        let wave = 5 * sin(time * 1.7 + (far ? 2 : 0)), x = far ? 10.0 : 0
        let elbow = Point(88 + x, lerp(12, -8, threat)), wrist = Point(112 + x + 26 * strike, lerp(6, -34 + (far ? -12 : 0), threat) + wave * 0.5)
        mesh.tube(Tube([Point(54, 0), elbow, wrist], [15, 13, 13], in: body, detail: 3), far ? .ginger : .ginger2, line: 0.9)
        let gape = 0.20 + 0.16 * sin(time * 2.1 + (far ? 1 : 0)) + 0.30 * threat * (0.6 + 0.4 * sin(time * 15 + (far ? 2 : 0))) - 0.3 * strike
        let hand = body.part(wrist.x, wrist.y, turn: -0.25 - 0.35 * threat)
        mesh.blob([Point(-2, -2), Point(18, 4), Point(38, 2), Point(24, 13), Point(6, 11)], far ? .ginger : .ginger2, line: 0.9, in: hand.part(8, 2, turn: max(gape, 0)))
        mesh.blob([Point(-10, 2), Point(-2, -15), Point(20, -18), Point(44, -4), Point(22, -4), Point(6, 9)], far ? .ginger : .ginger2, in: hand.part(4, 0, turn: -max(gape, 0) * 0.6))
    }

    /// Pushes a ball of clay about. When somebody comes it shuts its wing cases and hopes to pass for a jewel.
    func drawScarab(_ mesh: inout Mesh, _ ground: Frame) {
        let tuck = max(act, settle * (1 - ramp(0.2, 0.8, moodTime))), r = 47.0
        // The ball turns exactly as far as it has travelled.
        let ball = Frame(origin: ground(52, -r + 2 * tuck))
        let angle = roll * Puppet.unitsPerTile / r
        mesh.round((0..<22).map { i in let a = 2 * .pi * Double(i) / 22; return ball(turned(Point(r + 1.8 * sin(a * 5), 0), a + angle)) }, .bear, line: 0)
        mesh.round(ellipse(Point(8 * turn, -10), r * 0.72, r * 0.66).map { ball($0) }, .boot, line: 0)
        for (a, d, l) in [(0.3, 24.0, 20.0), (1.7, 28, 15), (2.9, 20, 22), (4.0, 30, 14), (5.2, 25, 18)] {
            let p = turned(Point(d, 0), a + angle), q = turned(Point(l, 5), a + 1.4 + angle)
            mesh.stroke([p - q * 0.5, p + Point(q.y, -q.x) * 0.16, p + q * 0.5].map { ball($0) }, .bear2, 1.4)
        }
        mesh.round((0..<5).map { i in ball(turned(Point(30, 0), angle + 0.9) + turned(Point(7, 0), Double(i) * 1.257)) }, .straw, line: 0)
        mesh.stroke((0..<22).map { i in let a = 2 * .pi * Double(i) / 22; return ball(turned(Point(r + 1.8 * sin(a * 5), 0), a + angle)) }, .key, 1, closed: true)

        let push = walk * 3 * sin(stride * 4 * .pi)
        let body = ground.part(-46 + 6 * tuck, -30 + 15 * tuck + push + 5 * bounce.value, turn: lerp(-0.34, 0.05, tuck) + 0.03 * sin(time * 1.4), high: 1 + 0.015 * breath)
        // Legs: two on the ball, the rest on the ground. All fold away when it hides.
        func limb(_ from: Point, _ to: Point, _ ink: Ink) {
            guard tuck < 0.8 else { return }
            let start = Point((body(from).x - ground.origin.x) / ground.across.x, body(from).y - ground.origin.y), end = lerp(to, start, tuck)
            let knee = (start + end) * 0.5 + Point(-7, -13) * (1 - tuck)
            mesh.tube(Tube([start, knee, end], [9, 9, 4], in: ground, detail: 3), ink, line: 0.7)
        }
        let grip = 7 * walk * sin(stride * 2 * .pi)
        limb(Point(30, 4), Point(14, -64 + grip), .hair)
        limb(Point(-6, 14), Point(-44, 0) + foot(0.5, lift: 10), .hair)
        limb(Point(-24, 12), Point(-82, 0) + foot(0, lift: 10), .hair)
        mesh.blob([Point(24, -16), Point(44, -12), Point(54, 2), Point(44, 15), Point(24, 16)], .pine, in: body.part(-8 * tuck, 0, turn: 0.12 * look.y))
        for k in [-1.0, 0, 1] { mesh.plate([Point(48 - 8 * tuck, -5 + 7 * k), Point(62 - 8 * tuck, -3 + 9 * k), Point(49 - 8 * tuck, 2 + 7 * k)], .pine, line: 0.6, in: body) }
        mesh.eye(39 - 6 * tuck, -5, 6, open: tuck > 0.5 ? 0 : eyes, look: look, in: body)
        let shell = [Point(-56, 6), Point(-46, -22), Point(-14, -36), Point(18, -28), Point(32, -4), Point(28, 17), Point(-14, 22), Point(-46, 19)]
        mesh.blob(shell, .teal, line: 0, in: body)
        mesh.blob([Point(-50, 8), Point(-30, 10), Point(28, 8), Point(27, 17), Point(-14, 21), Point(-44, 18)], .pine, line: 0, in: body)
        mesh.line([Point(-44, -8), Point(-26, -24), Point(-4, -29)], .opal, 2.4, in: body)
        mesh.line([Point(-54, 2), Point(-20, -8), Point(12, -10)], .key, 0.9, in: body)
        mesh.line([Point(12, -31), Point(5, -10), Point(10, 20)], .key, 1, in: body)
        mesh.line([Point(-34, 6), Point(-14, 0), Point(4, 0)], .gold, 1, in: body)
        mesh.stroke(rounded(shell).map { body($0) }, .key, 1, closed: true)
        limb(Point(36, 8), Point(8, -30 - grip), .dark)
        limb(Point(0, 14), Point(-26, 0) + foot(0.1, lift: 10), .dark)
        limb(Point(-28, 14), Point(-64, 0) + foot(0.6, lift: 10), .dark)
        // Hiding, it shines.
        if tuck > 0.6 {
            let glint = pow(max(0, sin(time * 2.4)), 6) * 15
            if glint > 2 { mesh.plate((0..<8).map { i in turned(Point(i % 2 == 0 ? glint : glint * 0.24, 0), Double(i) * .pi / 4) + Point(-22, -22) }, .glowCore, line: 0, in: body) }
        }
    }

    /// All ears and hind legs. It hops about, and bounds away like a bouncing ball.
    func drawJerboa(_ mesh: inout Mesh, _ ground: Frame) {
        let air = isGrounded ? 0.0 : 1, rising = clamp(-rise / 3.5, -1, 1) * air
        // Crouches as it lands and before it leaps.
        let crouch = clamp(-bounce.value * 0.9 + 0.25 * notice, -0.2, 1) * (1 - air)
        let alert = settle + notice, squat = 15 * crouch
        let body = ground.part(0, -62 + squat - 14 * alert, turn: -0.34 * alert - 0.42 * rising * air + 0.03 * sin(time * 1.7), high: 1 + 0.02 * breath)
        func local(_ p: Point) -> Point { let a = body(p) - ground.origin; return Point(a.x / ground.across.x, a.y) }

        // A tail longer than the rest of it, with a tuft at the end.
        let wag = 8 * sin(time * 1.9), t = trail.value
        let tail = Tube([Point(-34, 14), Point(-78, 26 - 22 * t), Point(-122, 8 + wag * 0.5 - 60 * t), Point(-150, -34 + wag - 74 * t)], [10, 7, 5, 6], in: body)
        mesh.tube(tail, .tan, line: 0.9)
        let end = Tube([Point(-138, -16 + wag * 0.8 - 70 * t), Point(-152, -38 + wag - 76 * t), Point(-162, -66 + wag * 1.2 - 78 * t)], [9, 21, 7], in: body)
        mesh.tube(end, .seal, line: 0)
        mesh.patch(end, 0.55, 1, .white)
        mesh.outline(end, 0.9)

        func hind(_ far: Bool) {
            let hip = local(Point(-14, 12)), x = far ? 14.0 : 0
            // On the ground its long feet lie flat. In the air they push off, then swing forward to land.
            let toe = isGrounded ? Point(-4 + x, -4) : hip + turned(Point(lerp(34, -40, (rising + 1) / 2) + x * 0.4, 44), 0)
            let ink: Ink = far ? .fawn : .tan
            leg(&mesh, from: hip, to: toe - Point(10, 6), 32, 34, knee: 1, widths: [32, 18, 9], ink, in: ground)
            let foot = ground.part(toe.x - 12, toe.y - 2, turn: air * lerp(-0.4, 1.0, (rising + 1) / 2))
            mesh.blob([Point(-6, -5), Point(14, -7), Point(38, -2), Point(44, 4), Point(-4, 5)], ink, line: 0.9, in: foot)
        }
        hind(true)
        let coat = [Point(-42, 6), Point(-34, -24), Point(-6, -36), Point(24, -28), Point(36, -4), Point(22, 22), Point(-10, 30), Point(-34, 24)]
        mesh.blob(coat, .tan, line: 0, in: body)
        mesh.blob([Point(-26, 24), Point(-6, 8), Point(24, 4), Point(33, 2), Point(22, 22), Point(-8, 29)], .white, line: 0, in: body)
        mesh.stroke(rounded(coat).map { body($0) }, .key, 1, closed: true)
        hind(false)

        let head = body.part(32, -34, turn: 0.26 * alert + 0.3 * rising * air + 0.16 * look.y + 0.04 * sin(time * 2.3))
        func ear(_ x: Double, _ late: Double) {
            let at = head.part(x, -22, turn: -0.34 - 0.5 * t + 0.30 * alert + 0.10 * sin(time * 1.6 + late) + 0.2 * pow(max(0, sin(time * 0.9 + late)), 12) * sin(time * 40))
            mesh.blob([Point(-9, 6), Point(-17, -30), Point(-12, -66), Point(0, -82), Point(12, -64), Point(16, -28), Point(9, 6)], .tan, in: at)
            mesh.blob([Point(-4, 0), Point(-9, -30), Point(-6, -58), Point(1, -70), Point(7, -56), Point(9, -28), Point(5, 0)], .ear, line: 0, in: at)
        }
        ear(-4, 0)
        let face = [Point(-26, 2), Point(-20, -22), Point(4, -28), Point(26, -14), Point(40, 6), Point(30, 17), Point(4, 20), Point(-18, 17)]
        mesh.blob(face, .tan, line: 0, in: head)
        mesh.blob([Point(-14, 14), Point(8, 5), Point(37, 5), Point(30, 17), Point(4, 20)], .white, line: 0, in: head)
        mesh.stroke(rounded(face).map { head($0) }, .key, 1, closed: true)
        ear(-18, 1.3)
        mesh.eye(12, -7, 9.5, open: eyes, look: look, in: head)
        mesh.oval(39, 5, 4.5, 4, .nose, line: 0, in: head, detail: 8)
        let twitch = 2 * sin(time * 13) * pow(max(0, sin(time * 1.2)), 2)
        for k in [-1.0, 0, 1] { mesh.line([Point(33, 10), Point(66, 8 + 11 * k + twitch)], .key, 0.45, in: head) }
        // Tiny hands, held at its chest.
        let hands = body.part(27, 0, turn: 0.2 * sin(time * 9) * pow(max(0, sin(time * 0.8)), 3) * (1 - air) - 0.5 * air)
        for x in [0.0, 9] { mesh.tube(Tube([Point(x, 0), Point(x + 8, 11), Point(x + 17, 9)], [9, 8, 7], in: hands, detail: 3), .white, line: 0.7) }
    }
}
