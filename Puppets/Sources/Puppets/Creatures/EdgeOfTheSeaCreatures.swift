import Foundation

/// Edge of the Sea: a pufferfish, a seal and a hermit crab.
extension CreaturePuppet {
    /// A small worried fish that turns into a large worried ball.
    func drawPuffer(_ mesh: inout Mesh, _ water: Frame) {
        let gulp = notice * 0.30 * abs(sin(moodTime * 9)) * ramp(0, 0.6, moodTime)
        let full = clamp(max(act, 0) * (1 + 0.30 * bounce.value) + gulp + settle * (1 - ramp(0, 0.7, moodTime)), 0, 1.15)
        let deflate = settle * (1 - ramp(0.4, 1.1, moodTime))
        let rx = lerp(62, 92, full) + breath, ry = lerp(44, 88, full) + breath
        let body = water.part(0, 7 * sin(time * 1.7), turn: 0.07 * sin(time * 1.1) - 0.25 * clamp(rise, -0.6, 0.6) + 0.10 * deflate * sin(time * 34))

        // Tail and back fin, always busy.
        let beat = sin(time * (7 + 9 * deflate + 5 * abs(pace))) * (0.35 + 0.2 * deflate)
        let tail = body.part(-rx + 4, 2, wide: 1 - 0.28 * abs(beat), high: 1 + 0.1 * beat)
        mesh.blob([Point(8, -9), Point(-20, -16), Point(-48, -27), Point(-42, 0), Point(-48, 27), Point(-20, 16), Point(8, 9)], .gold, in: tail)
        for y in [-14.0, 0, 14] { mesh.line([Point(-12, y * 0.5), Point(-40, y)], .key, 0.6, in: tail) }
        mesh.blob([Point(12, 6), Point(-4, -20), Point(-30, -26 - 5 * beat), Point(-24, 6)], .gold, in: body.part(-rx * 0.45, -ry * 0.86))

        // The prickles lie flat until it is full of water.
        if full > 0.12 {
            for i in 0..<22 {
                let a = 2 * .pi * Double(i) / 22 + 0.1
                guard abs(a - 2 * .pi) > 0.30, a > 0.28 else { continue }
                let root = Point(rx * 0.95 * cos(a), ry * 0.95 * sin(a)), out = Point(cos(a), sin(a)), side = Point(-out.y, out.x) * 7
                mesh.plate([root + side, root + out * (30 * full), root - side], .cream, line: 0.8, in: body)
            }
        }
        let skin = ellipse(.zero, rx, ry, detail: 30)
        mesh.round(skin.map { body($0) }, .gold, line: 0)
        // A pale belly with a wavy edge.
        let belly = (0...12).map { i -> Point in let k = Double(i) / 12, a = lerp(0.18, .pi - 0.12, k); return Point(rx * cos(a), ry * sin(a)) }
        let edge = (0...12).map { i -> Point in let k = Double(i) / 12, p = belly[i]; return Point(p.x, ry * 0.20 + 4 * sin(k * 19)) }
        mesh.band((edge + belly.reversed()).map { body($0) }, .cream, line: 0)
        for (x, y, r) in [(-0.62, -0.30, 8.0), (-0.30, -0.62, 9), (-0.18, -0.20, 7), (0.10, -0.76, 7), (-0.66, 0.02, 5), (-0.42, -0.05, 6)] {
            mesh.oval(x * rx, y * ry, r * (1 + 0.3 * full), r * 0.85 * (1 + 0.3 * full), .boot, line: 0, in: body, detail: 10)
        }
        mesh.stroke(skin.map { body($0) }, .key, 1, closed: true)

        // Its eyes stay the same size, so it looks more surprised as it grows.
        for (x, y) in [(0.76, -0.30), (0.34, -0.34)] {
            mesh.oval(rx * x, ry * y, 17, 17, .white, line: 0.9, in: body)
            let small = 1 - 0.30 * full
            mesh.eye(rx * x + 4 * look.x, ry * y + 4 * look.y, 9.5 * small, open: eyes, look: look, in: body)
        }
        let pucker = full > 0.5 ? 7.0 : 5 + 1.6 * sin(time * 3)
        mesh.oval(rx * 0.66, ry * 0.14 + 4, pucker + 3, pucker, .nose, line: 0.8, in: body, detail: 12)
        mesh.oval(rx * 0.66 + 1, ry * 0.14 + 4, pucker * 0.5, pucker * 0.55, .lip, line: 0, in: body, detail: 8)
        for k in [0.0, 1] where full > 0.6 { mesh.oval(rx * (0.30 + 0.62 * k), ry * 0.12 + 6, 8, 5, .blush, line: 0, in: body, detail: 10) }
        // A fin that paddles, far too small when it is round.
        let paddle = body.part(rx * 0.02, ry * 0.18, turn: 0.35 * sin(time * (9 + 12 * full)) + 0.3)
        mesh.blob([Point(6, -8), Point(-14, -17), Point(-31, -6), Point(-27, 11), Point(-6, 12)], .ginger2, in: paddle)
        for y in [-7.0, 2] { mesh.line([Point(-8, y * 0.4), Point(-25, y)], .key, 0.6, in: paddle) }
        // Letting go.
        if deflate > 0.1 {
            for i in 0..<6 {
                let t = (moodTime * 1.7 + Double(i) * 0.16).truncatingRemainder(dividingBy: 1)
                mesh.oval(rx * 0.7 + 16 + 78 * t, 8 - 46 * t * t + 8 * sin(Double(i) * 2 + time * 9), 4 + 7 * t, 4 + 7 * t, .white, line: 0.7, in: body, detail: 10)
            }
        }
    }

    /// Swims rings round the miner under water, and looks up at her lantern when she is on the shore.
    func drawSeal(_ mesh: inout Mesh, _ water: Frame) {
        let speed = clamp(abs(pace) / 1.6 + abs(rise) / 2.4), idle = 1 - speed
        // It points where it swims, and hangs upright in the water when it watches.
        let heading = atan2(rise, max(abs(pace), 0.25)) * speed
        let loop = mood == .act ? -2 * .pi * ramp(0, 1.25, moodTime) : 0
        let body = water.part(0, 5 * sin(time * 1.3), turn: clamp(heading, -1.2, 1.2) * (1 - act) + loop - 0.62 * idle * (1 - act) + 0.04 * sin(time * 1.1))
        let beat = time * (3 + 5 * speed)
        func wave(_ k: Double) -> Double { (5 + 13 * speed) * k * k * sin(beat - k * 2.4) }

        // Hind flippers, together like a fishtail.
        let hip = Point(-142, 4 + wave(1)), steer = 0.10 * cos(beat - 2.4) * (1 + 3 * speed)
        for (k, ink) in [(1.0, Ink.trousers2), (-1, .slate)] {
            mesh.blob([Point(6, -8), Point(-22, -13), Point(-54, -20), Point(-62, -4), Point(-34, 4), Point(6, 8)], ink, in: body.part(hip.x, hip.y, turn: steer + 0.24 * k))
        }
        flipperOfSeal(&mesh, body.part(38, 26, turn: 0.35 + 0.35 * sin(beat * 0.7 + 1)), .trousers2)
        let trunk = Tube([Point(-146, 4 + wave(1)), Point(-96, 2 + wave(0.72)), Point(-38, 0 + wave(0.4)), Point(24, 0), Point(74, -8), Point(104, -14)], [22, 58, 92 + 2 * breath, 104 + 2 * breath, 78, 64], in: body)
        mesh.tube(trunk, .slate, line: 0)
        mesh.patch(trunk, 0.04, 1, across: 0.64, 1, .trim)
        for (t, a, r) in [(0.22, 0.24, 6.0), (0.34, 0.14, 7), (0.38, 0.40, 6), (0.48, 0.24, 8), (0.58, 0.10, 6), (0.60, 0.42, 6), (0.70, 0.22, 6)] {
            let p = trunk.point(t, across: a)
            mesh.round(ellipse(.zero, r * 1.2, r * 0.8, detail: 10).map { p + $0 }, .trousers2, line: 0)
        }
        mesh.outline(trunk)

        let head = body.part(116, -20, turn: 0.32 * idle + 0.22 * look.y - clamp(heading, -0.4, 0.4) * 0.4 + 0.05 * sin(time * 0.9))
        let face = [Point(-38, 8), Point(-34, -24), Point(-4, -40), Point(28, -32), Point(44, -8), Point(54, 8), Point(40, 25), Point(6, 32), Point(-26, 27)]
        mesh.blob(face, .slate, line: 0, in: head)
        mesh.blob([Point(8, 6), Point(26, -5), Point(48, -3), Point(54, 9), Point(40, 24), Point(16, 24)], .trim, line: 0, in: head)
        // The neck runs into the head without a line.
        mesh.stroke(smooth(Array(rounded(face)[6..<27]).map { head($0) }, detail: 1), .key, 1)
        mesh.eye(12, -13, 11.5, open: eyes, look: look, in: head)
        mesh.oval(51, -1, 7, 6, .dark, line: 0, in: head, detail: 12)
        mesh.line([Point(49, 5), Point(42, 12), Point(28, 11)], in: head)
        for k in [-1.0, 0, 1] { mesh.line([Point(38, 5), Point(60 - 4 * abs(k), 13 + 9 * k + 2 * sin(time * 2))], .white, 0.7, in: head) }
        for (x, y) in [(33.0, 5.0), (30, 0), (37, 0)] { mesh.oval(x, y, 1.6, 1.6, .dark, line: 0, in: head, detail: 6) }
        flipperOfSeal(&mesh, body.part(24, 34, turn: 0.55 + 0.45 * sin(beat * 0.7) - 0.4 * speed + 0.3), .slate)
        // A few bubbles from its nose.
        for i in 0..<3 {
            let t = (time * 0.45 + Double(i) * 0.12).truncatingRemainder(dividingBy: 1)
            guard t < 0.7 else { continue }
            let nose = head(56, 0), size = (3 + Double(i)) * (1 + t)
            mesh.round(ellipse(nose + Point(8 * sin(time * 5 + Double(i)), -130 * t), size, size, detail: 10), .white, line: 0.7)
        }
    }

    private func flipperOfSeal(_ mesh: inout Mesh, _ at: Frame, _ ink: Ink) {
        mesh.blob([Point(12, -6), Point(4, 24), Point(-16, 52), Point(-34, 58), Point(-30, 34), Point(-16, 4), Point(-4, -10)], ink, in: at)
        for k in [0.0, 9] { mesh.line([Point(-28 + k, 50 - k * 0.5), Point(-18 + k, 32 - k * 0.5)], .key, 0.6, in: at) }
    }

    /// Carries its house about. Startled, it is only a shell with a claw for a door.
    func drawHermitCrab(_ mesh: inout Mesh, _ ground: Frame) {
        let peek = mood == .act ? 0.32 * ramp(2, 2.3, moodTime) : 0
        let hide = clamp(max(act, settle * (1 - ramp(0.15, 0.7, moodTime))) - peek), out = 1 - hide
        let knock = act * exp(-moodTime * 5) * sin(moodTime * 44)
        let shell = ground.part(-22, -58 + 14 * hide + 4 * trot * out + 5 * bounce.value, turn: 0.10 * hide + 0.05 * walk * sin(stride * 2 * .pi) + 0.08 * knock)

        func legs(_ far: Bool) {
            guard out > 0.15 else { return }
            for i in 0..<3 {
                let x = 10 + 17 * Double(i), step = foot(Double(i) * 0.33 + (far ? 0.5 : 0), lift: 12)
                let hip = Point(14 + 9 * Double(i), -28), toe = lerp(hip, Point(x + 14 * Double(i) - 4 + (far ? 8 : 0), 0) + step, out)
                let knee = lerp(hip, Point((hip.x + toe.x) / 2 + 9, -40 + (far ? -5 : 0) + step.y * 0.6), out)
                mesh.tube(Tube([hip, knee, toe], [13, 12, 4], in: ground, detail: 3), far ? .tartan2 : .tartan, line: 0.8)
            }
        }
        legs(true)
        let head = ground.part(lerp(14, 44, out), -36 + 4 * trot * out, turn: 0.05 * sin(time * 1.4))
        if out > 0.12 {
            // Feelers and eyes on stalks, each with a mind of its own.
            for (k, x) in [(0.0, 8.0), (1.0, 14)] {
                let sway = 14 * sin(time * 2.1 + k * 1.7)
                mesh.line([Point(x + 8, -8), Point(x + 34, -34 + sway * 0.4), Point(x + 62, -30 + sway)].map { $0 * out }, .tartan, 1.2, in: head)
            }
            mesh.blob([Point(-26, 12), Point(-20, -14), Point(6, -20), Point(26, -8), Point(28, 9), Point(4, 18)], .ginger2, in: head)
            for (k, x) in [(0.0, -2.0), (1.0, 15)] {
                let bend = 0.15 * sin(time * 1.6 + k * 2) + 0.22 * look.x, high = (34 + 5 * sin(time * 1.1 + k)) * out
                let stalk = head.part(x, -13, turn: bend)
                mesh.tube(Tube([.zero, Point(0, -high)], [8, 7], in: stalk, detail: 3), .ginger2, line: 0.8)
                mesh.oval(0, -high - 6, 10, 10, .white, line: 0.8, in: stalk, detail: 14)
                mesh.oval(3 * look.x, -high - 6 + 2 * look.y, 5, 6 * max(eyes, 0.15), .dark, line: 0, in: stalk, detail: 10)
            }
            mesh.line([Point(12, 5), Point(18, 8), Point(24, 4)], in: head)
        }

        // The house: whorls that wind up to a point.
        let outer = [Point(48, 34), Point(52, 2), Point(30, -32), Point(-4, -48), Point(-42, -50), Point(-78, -70), Point(-62, -28), Point(-46, 10), Point(-18, 40), Point(18, 46)]
        mesh.blob(outer, .cream, line: 0, in: shell)
        mesh.blob([Point(-78, -68), Point(-54, -54), Point(-48, -32), Point(-60, -26)], .blush, line: 0, in: shell)
        mesh.blob([Point(-40, -49), Point(-18, -48), Point(-14, -10), Point(-34, 24), Point(-46, 6), Point(-46, -20)], .blush, line: 0, in: shell)
        mesh.blob([Point(2, -45), Point(24, -36), Point(30, -4), Point(14, 38), Point(-6, 43), Point(4, 6)], .blush, line: 0, in: shell)
        for line in [[Point(-52, -57), Point(-46, -36), Point(-54, -14)], [Point(-14, -48), Point(-8, -14), Point(-28, 32)], [Point(30, -31), Point(36, 0), Point(20, 45)]] {
            mesh.line(line, .key, 0.9, in: shell)
        }
        mesh.stroke(rounded(outer).map { shell($0) }, .key, 1.1, closed: true)
        mesh.blob([Point(38, -16), Point(54, 0), Point(52, 30), Point(36, 42), Point(26, 14)], .bear2, line: 0.8, in: shell)
        legs(false)

        // The big claw comes out last and shuts the door.
        let wave = pow(max(0, sin(time * 0.7)), 6) * sin(time * 9) * out
        let wrist = lerp(Point(24, -24), Point(72, -22 - 10 * wave), out)
        if out > 0.2 { mesh.tube(Tube([Point(34, -24), Point(54, -10), wrist], [16, 15, 14], in: ground), .tartan, line: 0.9) }
        let hand = ground.part(wrist.x, wrist.y, turn: lerp(1.35, -0.15 - 0.4 * wave, out))
        let gape = (0.16 + 0.14 * sin(time * 1.9)) * out + 0.3 * abs(wave)
        mesh.blob([Point(-4, 2), Point(18, 6), Point(42, 5), Point(28, 17), Point(6, 15)], .tartan, in: hand.part(4, 2, turn: gape))
        mesh.blob([Point(-12, 4), Point(-6, -17), Point(18, -23), Point(48, -5), Point(24, -3), Point(6, 11)], .tartan, in: hand.part(0, 0, turn: -gape * 0.5))
        for (x, y) in [(4.0, -10.0), (16, -13), (12, -5)] { mesh.oval(x, y, 2.4, 2.4, .cream, line: 0, in: hand, detail: 6) }
    }
}
