import Foundation

/// Red Earth: an echidna, a frilled lizard and a meerkat.
extension CreaturePuppet {
    /// Snuffles along, and curls into a ball of spines while somebody is too close.
    func drawEchidna(_ mesh: inout Mesh, _ ground: Frame) {
        let curl = clamp(max(act, settle * (1 - ramp(0.1, 0.8, moodTime)))), wary = notice * 0.45
        let tuck = max(curl, wary * 0.6)
        let quiver = notice * 1.8 * sin(time * 46)
        let body = ground.part(quiver, -48 - 10 * curl + 3 * trot + 6 * bounce.value, turn: 0.045 * walk * sin(stride * 2 * .pi) + 0.03 * curl * sin(time * 2.2))
        func legs(_ far: Bool) {
            guard curl < 0.75 else { return }
            for (x, offset) in [(-36.0, far ? 0.5 : 0), (32.0, far ? 0.1 : 0.6)] {
                let step = foot(offset, lift: 13), up = 26 * curl, toe = Point(x + (far ? 10 : 0), -5 - up) + step
                mesh.tube(Tube([Point(x + (far ? 8 : 0), -34), toe], [32, 24], in: ground), far ? .bear2 : .boot2, line: 0.9)
                if curl < 0.4 { for k in [0.0, 8, 16] { mesh.line([toe + Point(k - 2, 2), toe + Point(k + 7, 6)], .white, 1.6, in: ground) } }
            }
        }
        legs(true)

        // Its beak of a nose pokes about, then folds underneath.
        let sniff = (1 - walk * 0.4) * (1 - tuck)
        let head = body.part(lerp(52, 24, tuck), lerp(8, 20, tuck), turn: 0.30 + 0.16 * sniff * sin(time * 1.3) + 0.06 * sniff * sin(time * 11) + 0.7 * tuck)
        if curl < 0.7 {
            // Drawn in as it curls, so that it never digs into the ground.
            let long = 1 - 0.75 * tuck
            mesh.tube(Tube([Point(8, 0), Point(8 + 32 * long, 6), Point(8 + 68 * long, 10)], [30, 19, 11], in: head), .slate, line: 1)
            mesh.oval(0, -2, 28, 24, .boot2, in: head)
            mesh.eye(12, -8, 6.5, open: eyes, look: look, in: head)
            if sniff > 0.5, sin(time * 1.3) > 0.4 { mesh.line([Point(76, 11), Point(90 + 5 * sin(time * 16), 16)], .nose, 1.2, in: head) }
        }
        // Spines, longest on the back, all the way round when it is a ball.
        let rows = [(1.0, 0.0, Ink.straw), (0.80, 0.5, .cream), (0.55, 0.0, .straw)]
        for (row, (size, shift, ink)) in rows.enumerated() {
            let count = 19 - row * 3
            for i in 0..<count {
                let k = (Double(i) + shift) / Double(count - 1)
                guard k <= 1 else { continue }
                // Angles from the tail over the back to the brow, or a whole turn.
                let a = lerp(lerp(-3.35, -0.22, k), lerp(-3.95, 0.75, k), curl) + 0.02 * sin(time * 3 + Double(i))
                let radius = Point(lerp(66, 60, curl), lerp(48, 56, curl)) * size
                let root = Point(radius.x * cos(a), radius.y * sin(a) + 6 * (1 - curl)) * 0.86
                let long = (27 + 7 * max(wary, curl) + 3 * sin(Double(i) * 2.4)) * (row == 0 ? 1 : 0.9)
                let lean = a - (1 - max(wary, curl)) * 0.62
                let tip = root + Point(cos(lean), sin(lean)) * long, side = Point(-sin(lean), cos(lean)) * 6.4
                mesh.plate([root + side, tip, root - side], ink, line: 0.7, in: body)
                mesh.plate([lerp(root + side, tip, 0.62), tip, lerp(root - side, tip, 0.62)], .dark, line: 0, in: body)
            }
            // The fur between one row and the next.
            let inner = row == 0 ? 0.88 : row == 1 ? 0.66 : 0.40
            mesh.round(ellipse(Point(0, 6 * (1 - curl)), lerp(66, 60, curl) * inner, lerp(48, 56, curl) * inner, detail: 20).map { body($0) }, row == 1 ? .boot2 : .bear2, line: 0)
        }
        legs(false)
        // One eye keeps watch from inside the ball.
        if curl > 0.8, moodTime > 0.9 {
            mesh.oval(26, 12, 11, 9, .dark, line: 0, in: body, detail: 12)
            mesh.oval(27, 12, 6.5, 6.5 * max(eyes, 0.2), .glowCore, line: 0, in: body, detail: 10)
            mesh.oval(27 + 3 * look.x, 12 + 2 * look.y, 3, 4.4 * max(eyes, 0.2), .dark, line: 0, in: body, detail: 8)
        }
    }

    /// Opens a frill as wide as itself and hisses. When that fails it runs, on two legs, arms flapping.
    func drawFrilledLizard(_ mesh: inout Mesh, _ ground: Frame) {
        let run = settle * clamp(pace / 1.5), frill = clamp(act * (1 + 0.35 * bounce.value), 0, 1.15)
        let rear = 0.50 * act + 0.95 * run
        let hop = run * 7 * abs(sin(stride * 2 * .pi))
        let body = ground.part(0, -49 - 4 * act - 20 * run - hop + 2 * trot, turn: -rear + 0.02 * breath + 0.05 * run * sin(stride * 4 * .pi))
        func local(_ p: Point) -> Point { let a = body(p) - ground.origin; return Point(a.x / ground.across.x, a.y) }

        // The tail lies along the ground, or streams out behind.
        let wave = sin(time * 1.5), whip = run * sin(stride * 2 * .pi) * 22
        let root = local(Point(-46, 2))
        let tail = Tube([
            root, Point(root.x - 44, lerp(-20, root.y - 14, run) + 0.3 * whip), Point(root.x - 92, lerp(-9, root.y - 18, run) + 5 * wave * act - whip * 0.4),
            Point(root.x - 146, lerp(-9, root.y - 36, run) - 14 * act * (1 + wave) - whip),
        ], [34, 23, 13, 4], in: ground)
        mesh.tube(tail, .apricot, line: 0)
        for i in 0..<5 { let t = 0.12 + 0.17 * Double(i); mesh.patch(tail, t, t + 0.09, .boot) }
        mesh.outline(tail)

        func hind(_ far: Bool) {
            let hip = local(Point(-34, 6)), step = foot(far ? 0.5 : 0, lift: 14 + 42 * run)
            let toe = Point(lerp(-34, -6, run) + (far ? 12 : 0), -5) + step
            leg(&mesh, from: hip, to: toe, 31, 31, knee: run > 0.4 ? 1 : -1, widths: [28, 18, 12], far ? .boot : .apricot, in: ground)
            mesh.blob([Point(-6, -4), Point(12, -6), Point(32, 0), Point(30, 5), Point(-6, 5)], far ? .boot : .apricot, line: 0.9, in: ground.part(toe.x, toe.y, turn: -0.05 * step.y))
        }
        func front(_ far: Bool) {
            let shoulder = local(Point(44, 6)), step = foot(far ? 0 : 0.5, lift: 14)
            let stand = Point(50 + (far ? 12 : 0), -4) + step
            let flap = shoulder + Point(20, 26 + 15 * sin(stride * 4 * .pi + (far ? 2 : 0)))
            let braced = Point(shoulder.x + 14 + (far ? 10 : 0), -4)
            leg(&mesh, from: shoulder, to: lerp(lerp(stand, braced, act), flap, run), 25 + 8 * act, 25 + 8 * act, knee: -1, widths: [20, 14, 10], far ? .boot : .apricot, in: ground)
        }
        hind(true)
        front(true)
        let trunk = Tube([Point(-50, 2), Point(-14, 0), Point(26, -2), Point(52, -6)], [38, 48 + 2 * breath, 46 + 2 * breath, 34], in: body)
        mesh.tube(trunk, .apricot, line: 0)
        mesh.patch(trunk, 0, 1, across: 0.70, 1, .cream)
        for i in 0..<4 { let t = 0.10 + 0.21 * Double(i); mesh.patch(trunk, t, t + 0.10, across: 0, 0.42, .boot) }
        mesh.outline(trunk)

        let sway = act * 0.10 * sin(time * 6)
        let head = body.part(66, -14, turn: rear * 0.86 + 0.14 * look.y + 0.06 * sin(time * 0.9) + sway)
        // Folded, the frill hangs like a cape. Open, it is a paper umbrella.
        let rim = (0..<17).map { i -> Point in
            let k = Double(i) / 16, a = -2.45 + 4.9 * k + 3.14159
            let zig = i % 2 == 0 ? 1.0 : 0.90
            let open = Point(-12 + 52 * cos(a) * zig, 104 * sin(-a) * zig * (k < 0.5 ? 1 : 0.94))
            let folded = Point(-30 - 22 * sin(.pi * k), lerp(-13, 24, k) + 6 * sin(.pi * k))
            return lerp(folded, open, frill)
        }
        let hub = Point(-6, 0)
        mesh.plate(rim, frill > 0.3 ? .ginger2 : .apricot, in: head)
        if frill > 0.3 {
            mesh.plate(rim.map { lerp(hub, $0, 0.76) }, .sash, line: 0, in: head)
            mesh.plate(rim.map { lerp(hub, $0, 0.46) }, .gold, line: 0, in: head)
        }
        for i in Swift.stride(from: 1, to: 16, by: 2) { mesh.line([lerp(hub, rim[i], 0.2), rim[i]], .key, 0.7, in: head) }

        let gape = 0.50 * act * (0.85 + 0.15 * sin(time * 21)) + 0.16 * run
        let jaw = head.part(-2, 5, turn: gape)
        mesh.blob([Point(-14, -4), Point(20, -3), Point(48, 0), Point(40, 9), Point(4, 14), Point(-14, 9)], .cream, in: jaw)
        if gape > 0.15 {
            mesh.plate([Point(-6, -2), Point(40, -gape * 34), Point(43, 0), Point(6, 7)], .nose, line: 0, in: jaw)
            mesh.line([Point(8, -4), Point(30, -8 + 3 * sin(time * 30)), Point(46, -14 + 6 * sin(time * 30))], .lip, 2, in: jaw)
        }
        mesh.blob([Point(-22, 4), Point(-18, -18), Point(6, -27), Point(30, -17), Point(54, -4), Point(50, 5), Point(16, 6)], .apricot, in: head.part(0, 0, turn: -gape * 0.45))
        let skull = head.part(0, 0, turn: -gape * 0.45)
        mesh.oval(10, -15, 10.5, 10.5 * max(eyes, 0.2), .gold, line: 0.8, in: skull, detail: 14)
        mesh.oval(12 + 2 * look.x, -15, 4.4 - 1.4 * act, 7 * max(eyes, 0.2), .dark, line: 0, in: skull, detail: 10)
        mesh.oval(46, -5, 2, 2, .dark, line: 0, in: skull, detail: 6)
        front(false)
        hind(false)
    }

    /// Stands guard over its burrow, whistles, drops out of sight and comes up again nose first.
    func drawMeerkat(_ mesh: inout Mesh, _ ground: Frame) {
        // How far it is out of the hole: a peek at first, then all the way.
        let up = switch mood {
        case .act: 1 - ramp(0, 0.16, moodTime) + 0.24 * ramp(1.8, 2.1, moodTime) * (0.5 + 0.5 * sin(time * 1.2))
        case .settle: lerp(0.26, 1, ramp(0.30, 0.75, moodTime)) + 0.10 * bounce.value * 0.4
        default: 1.0
        }
        let alert = notice, tall = 1 + 0.07 * alert - 0.03 * bounce.value
        let mound = [Point(-92, 5), Point(-66, -20), Point(-38, -39), Point(0, -45), Point(38, -39), Point(64, -20), Point(92, 5)]
        mesh.oval(0, -40, 42, 13, .dark, line: 0.9, in: ground)

        let out = clamp(up, 0, 1.05), lean = 0.05 * sin(time * 0.7) + 0.06 * look.x * isWatching
        if out > 0.06 {
            // Nothing can be cut off at the rim, so the body is only as long as the part that shows.
            let high = 178 * out * tall, wide = 0.72 + 0.28 * out
            let base = ground.part(0, -34, turn: lean * out)
            if out > 0.6 {
                let tail = Tube([Point(-20, 14), Point(-46, 6), Point(-66 + 4 * sin(time * 1.7), -20), Point(-62 + 8 * sin(time * 1.7), -52)], [17, 13, 10, 7], in: base)
                mesh.tube(tail, .tan, line: 0)
                mesh.patch(tail, 0.72, 1, .seal)
                mesh.outline(tail, 0.9)
            }
            let trunk = Tube([Point(0, 8), Point(-3, -high * 0.36), Point(3, -high * 0.70), Point(6, -high)], [70 * wide, 66 * wide + 2 * breath, 50 * wide, 38 * wide], in: base, roundStart: false)
            mesh.tube(trunk, .tan, line: 0)
            mesh.patch(trunk, 0, 1, across: 0.52, 1, .cream)
            for i in 0..<4 { let t = 0.16 + 0.15 * Double(i); mesh.patch(trunk, t, t + 0.055, across: 0, 0.24, .tabby) }
            mesh.outline(trunk)
            // Arms rest on its belly, and scratch now and then.
            if out > 0.55 {
                let scratch = pow(max(0, sin(time * 0.53)), 10) * (1 - alert)
                for far in [true, false] {
                    let x = far ? 14.0 : -4, y = -high * 0.70
                    let hand = Point(x + 21 + 3 * scratch, y + 52 + 9 * scratch * sin(time * 27) - 9 * alert)
                    mesh.tube(Tube([Point(x, y), Point(x + 7, y + 31), hand], [20, 16, 12], in: base), far ? .fawn : .tan, line: 0.9)
                    mesh.oval(hand.x + 2, hand.y + 2, 7.5, 6, .seal, line: 0.6, in: base, detail: 10)
                }
            }
            // Its head turns in quick starts, as if it had heard something.
            let watch = sin((time * 0.8).rounded(.down) * 2.4 + ramp(0, 0.12, (time * 0.8).truncatingRemainder(dividingBy: 1)) * 2.4)
            let glance = lerp(watch, look.x, isWatching)
            let head = base.part(8, -high - 14, turn: 0.10 * look.y + 0.07 * watch - 0.12 * alert - lean, wide: glance < 0 ? -max(0.75, -glance) : max(0.75, glance))
            for x in [-24.0, 13] { mesh.oval(x, -16, 9, 9, .seal, line: 0.9, in: head, detail: 12) }
            let face = [Point(-30, 2), Point(-24, -24), Point(0, -33), Point(24, -20), Point(46, 2), Point(42, 12), Point(12, 19), Point(-18, 18)]
            mesh.blob(face, .tan, line: 0, in: head)
            mesh.blob([Point(-14, 16), Point(6, 4), Point(44, 3), Point(42, 12), Point(12, 19)], .cream, line: 0, in: head)
            mesh.blob([Point(0, -10), Point(10, -20), Point(26, -13), Point(26, 0), Point(10, 3)], .seal, line: 0, in: head)
            mesh.stroke(rounded(face).map { head($0) }, .key, 1, closed: true)
            mesh.oval(14, -8, 7, 7.5 * max(eyes, 0.2), .cream, line: 0, in: head, detail: 12)
            mesh.eye(15, -8, 5.6, open: eyes, look: look, in: head)
            mesh.oval(45, 3, 5.5, 5, .dark, line: 0, in: head, detail: 10)
            // The whistle.
            if alert > 0.4 {
                mesh.oval(40, 13, 4, 5, .lip, line: 0.7, in: head, detail: 10)
                for k in 0..<3 { let a = -0.35 + 0.35 * Double(k), far = 62 + 10 * sin(time * 20); mesh.line([Point(far * cos(a), 6 + far * sin(a)), Point((far + 16) * cos(a), 6 + (far + 16) * sin(a))], .key, 1.2, in: head) }
            }
        }
        mesh.blob(mound.map { Point($0.x, $0.y < -30 ? $0.y + 13 : $0.y) }, .ginger, in: ground)
        for (x, y, r) in [(-46.0, -10.0, 7.0), (-14, -18, 5), (22, -12, 8), (50, -7, 5)] { mesh.oval(x, y, r, r * 0.7, .ginger2, line: 0.6, in: ground, detail: 8) }
        // Earth kicked up as it dives.
        if mood == .act, moodTime < 0.6 {
            let t = moodTime / 0.6
            for i in 0..<7 {
                let a = .pi * (1.12 + 0.76 * Double(i) / 6), far = 30 + 85 * t
                mesh.oval(far * cos(a), -44 + far * sin(a) + 120 * t * t, 8 * (1 - t) + 1, 7 * (1 - t) + 1, .ginger, line: 0.7, in: ground, detail: 8)
            }
        }
    }
}
