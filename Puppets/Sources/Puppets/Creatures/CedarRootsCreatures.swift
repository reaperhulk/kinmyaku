import Foundation

/// Cedar Roots: a striped wild piglet, a bat and a tanuki.
extension CreaturePuppet {
    /// Roots about with its snout, scrapes the ground, trots at the player, then shakes its head.
    func drawPiglet(_ mesh: inout Mesh, _ ground: Frame) {
        let paw = notice, charge = act
        let dizzy = settle * exp(-max(0, moodTime - 0.5) * 1.6)
        let snuffle = (1 - walk) * (1 - notice) * (1 - act) * (1 - settle)
        let body = ground.part(0, 4 * trot * (0.6 + charge) + 14 * bounce.value + 6 * paw, turn: 0.07 * paw - 0.05 * charge + tilt.value * 0.4)

        // The far legs, darker.
        func legs(_ far: Bool) {
            let ink: Ink = far ? .bear2 : .bear, shift = far ? 0.5 : 0.0, x = far ? 9.0 : 0
            for (hip, offset, front) in [(Point(-58 + x, -66), 0.0 + shift, false), (Point(50 + x, -62), 0.5 + shift, true)] {
                var step = foot(offset + (front ? 0.06 : 0), lift: 24)
                if front, !far { step += Point(-14 + 20 * sin(time * 17), -10 - 10 * cos(time * 17)) * paw }
                let toe = Point(hip.x + 4 + step.x, -8 + step.y), a = body(hip)
                // The hip rides with the body, and the foot stays on the ground.
                let start = Point((a.x - ground.origin.x) / ground.across.x, a.y - ground.origin.y)
                leg(&mesh, from: start, to: toe, 34, 30, knee: front ? 1 : -1, widths: [34, 24, 17], ink, in: ground)
                mesh.plate([Point(toe.x - 10, toe.y - 3), Point(toe.x + 8, toe.y - 4), Point(toe.x + 13, toe.y + 8), Point(toe.x - 10, toe.y + 8)], .dark, line: 0.7, in: ground)
            }
        }
        legs(true)
        let wag = sin(time * (5 + 9 * charge)) * (0.25 + 0.4 * charge)
        let tail = body.part(-92, -104, turn: wag - 0.5 * trail.value)
        mesh.line([Point(4, 0), Point(-18, -6), Point(-26, 8), Point(-38, 2)], .key, 2.6, in: tail)
        mesh.line([Point(4, 0), Point(-18, -6), Point(-26, 8), Point(-38, 2)], .bear, 1.2, in: tail)

        let puff = 1 + 0.022 * breath
        let trunk = Tube([Point(-72, -82), Point(-30, -92), Point(24, -92), Point(66, -84)], [82 * puff, 106 * puff, 108 * puff, 88], in: body)
        mesh.tube(trunk, .bear, line: 0)
        mesh.patch(trunk, 0, 0.92, across: 0.76, 1, .bear2)
        // The stripes of a piglet, which fade as it grows up.
        for (a, b, from, to) in [(0.08, 0.17, 0.06, 0.92), (0.30, 0.39, 0.02, 0.84), (0.53, 0.61, 0.06, 0.74)] {
            mesh.patch(trunk, from, to, across: a, b, .tan)
        }
        mesh.outline(trunk)
        // A ruff of bristles, up when it is cross.
        for i in 0..<5 {
            let x = 44.0 - 17 * Double(i), h = 12 + 12 * (paw + charge)
            mesh.plate([Point(x - 9, -136), Point(x - 16, -138 - h), Point(x + 7, -137)], .bear2, line: 0.7, in: body)
        }

        let nod = 0.30 * snuffle * (0.6 + 0.4 * sin(time * 1.1)) + 0.12 * snuffle * sin(time * 8) * max(0, sin(time * 1.1))
        let head = body.part(66, -92, turn: nod + 0.34 * paw + 0.30 * charge + 0.32 * dizzy * sin(time * 21) - 0.12 * look.y * -1 * (1 - charge))
        ear(&mesh, head.part(2, -34, turn: -0.35 - 0.7 * charge + 0.3 * trail.value), .bear2)
        let face = Tube([Point(0, 0), Point(30, 6), Point(62, 18), Point(82, 22)], [96, 84, 50, 36], in: head)
        mesh.tube(face, .bear, line: 0)
        mesh.patch(face, 0.25, 0.80, across: 0.62, 0.95, .tan)
        mesh.outline(face)
        mesh.oval(88, 23, 9, 17, .nose, in: head)
        for y in [17.0, 29] { mesh.oval(90, y, 2.6, 3.4, .dark, line: 0, in: head, detail: 8) }
        mesh.line([Point(58, 38), Point(68, 41), Point(78, 38)], in: head)
        ear(&mesh, head.part(-14, -34, turn: -0.65 - 0.8 * charge + 0.35 * trail.value), .bear)
        let worry = paw + charge
        mesh.eye(34, -8, 10, open: dizzy > 0.35 ? 0 : eyes, look: look, in: head)
        if worry > 0.3 { mesh.line([Point(22, -24), Point(44, -17)], .key, 1.4, in: head) }
        legs(false)

        // Breath from its nose, and dust from the hoof.
        if paw > 0.3 {
            let t = (time * 1.6).truncatingRemainder(dividingBy: 1)
            for side in [-1.0, 1] { mesh.oval(108 + 34 * t, 36 + side * 6 * t, 5 + 8 * t, (5 + 8 * t) * (1 - t), .cream, line: 0.6, in: head, detail: 10) }
        }
        if dizzy > 0.3 {
            for i in 0..<3 {
                let a = time * 5 + Double(i) * 2.1
                mesh.oval(28 + 46 * cos(a), -62 + 12 * sin(a), 6, 6, .glowCore, line: 0.7, in: head, detail: 8)
            }
        }
    }

    private func ear(_ mesh: inout Mesh, _ at: Frame, _ ink: Ink) {
        mesh.blob([Point(-13, 4), Point(-16, -22), Point(-2, -46), Point(13, -20), Point(13, 4)], ink, in: at)
        mesh.blob([Point(-6, 0), Point(-8, -18), Point(-1, -34), Point(6, -16), Point(6, 0)], .ear, line: 0, in: at)
    }

    /// Hangs asleep in its own wings, drops, flaps in circles and hangs itself up again.
    func drawBat(_ mesh: inout Mesh, _ claws: Frame) {
        let fly = max(act, settle), beat = time * 19
        let flap = sin(beat) * fly
        let swing = (1 - fly) * 0.06 * sin(time * 1.1) + 0.18 * notice * sin(time * 24)
        // It hangs from its feet, so the whole body turns over about them.
        let upright = 1 - fly
        let hang = claws.part(0, 72 * fly - 8 * flap, turn: swing + .pi * upright + 0.5 * fly * clamp(drift * 0.22, -0.5, 0.5))
        let body = hang.part(0, -74 * upright, high: 1 + 0.02 * breath)

        let awake = max(notice, fly)
        for side in [-1.0, 1] {
            let wing = Frame(origin: body(0, 0), across: body.across * side, down: body.down)
            // Folded round the body like a cloak, and spread out in flight. The tip trails behind the wrist.
            let up = -0.75 * flap, late = -0.75 * sin(beat - 0.9) * fly
            func open(_ folded: Point, _ spread: Point, _ turn: Double) -> Point { lerp(folded, Point(10, -10) + turned(spread - Point(10, -10), turn), fly) }
            let far = fly < 0.5 && side < 0 ? 4.0 : 0
            let shape = [
                Point(8, -22),
                open(Point(32 - far, -26), Point(48, -52), up), open(Point(36 - far, 2), Point(92, -46), (up + late) / 2),
                open(Point(20 - far, 48), Point(142, -14), late), open(Point(11, 42), Point(112, 2), late),
                open(Point(9, 38), Point(98, 26), late), open(Point(7, 36), Point(72, 12), (up + late) / 2),
                open(Point(5, 34), Point(52, 34), up), open(Point(2, 30), Point(30, 20), up), Point(4, 24),
            ]
            mesh.plate(shape, side < 0 ? .hair : .streak, in: wing)
            for tip in [3, 5, 7] { mesh.line([shape[1], lerp(shape[1], shape[tip], 0.55) + Point(0, -4 * fly), shape[tip]], .key, 0.7, in: wing) }
        }
        mesh.blob([Point(0, -40), Point(20, -26), Point(24, 0), Point(13, 32), Point(0, 38), Point(-13, 32), Point(-24, 0), Point(-20, -26)], .hair, line: fly > 0.4 ? 1 : 0, in: body)
        if fly > 0.3 { mesh.blob([Point(0, -22), Point(13, -8), Point(10, 18), Point(0, 26), Point(-10, 18), Point(-13, -8)], .streak, line: 0, in: body) }
        else {
            // The wings close over its chest.
            mesh.blob([Point(-2, -30), Point(26, -24), Point(28, 6), Point(16, 44), Point(4, 34), Point(-6, 0)], .streak, line: 0.8, in: body)
            mesh.blob([Point(2, -30), Point(-26, -24), Point(-28, 6), Point(-16, 44), Point(-4, 34), Point(5, 0)], .streak, line: 0.8, in: body)
        }
        for x in [-8.0, 8] {
            mesh.tube(Tube([Point(x, 30), Point(x * 0.8, 46 + 26 * upright)], [11, 7], in: body), .hair, line: 0.7)
            mesh.line([Point(x - 5, 46 + 28 * upright), Point(x, 42 + 28 * upright), Point(x + 5, 46 + 28 * upright)], .key, 1.4, in: body)
        }
        let head = body.part(0, -48, turn: 0.16 * look.x * turn * awake + 0.08 * sin(time * 0.8))
        for side in [-1.0, 1] {
            let twitch = 0.12 * sin(time * 1.7 + side) + 0.35 * notice * sin(time * 30)
            let ear = head.part(side * 15, -14, turn: side * (0.42 + twitch * 0.4))
            mesh.blob([Point(-11, 4), Point(-14, -20), Point(side * 3, -46), Point(14, -20), Point(11, 4)], .hair, in: ear)
            mesh.blob([Point(-5, 0), Point(-6, -16), Point(side * 1, -34), Point(6, -16), Point(5, 0)], .ear, line: 0, in: ear)
        }
        mesh.blob([Point(0, -26), Point(22, -18), Point(27, 2), Point(15, 20), Point(0, 24), Point(-15, 20), Point(-27, 2), Point(-22, -18)], .streak, in: head)
        for side in [-1.0, 1] {
            if awake > 0.4 { mesh.oval(side * 11, -2, 8.5, 9.5 * eyes, .cream, line: 0, in: head, detail: 12) }
            mesh.eye(side * 11 + 2 * look.x * turn * awake, -1, 7, open: awake > 0.4 ? eyes : 0, look: look, in: head)
        }
        mesh.plate([Point(-4, 8), Point(4, 8), Point(0, 13)], .nose, line: 0, in: head)
        for x in [-4.0, 4] where fly > 0.4 { mesh.plate([Point(x - 2, 16), Point(x + 2, 16), Point(x, 21)], .white, line: 0, in: head) }
    }

    /// A raccoon dog out of an old tale: startled, it claps a leaf on its head and becomes a teapot.
    /// It has never yet remembered to hide the tail.
    func drawTanuki(_ mesh: inout Mesh, _ ground: Frame) {
        let isPot = mood == .act && moodTime > 0.10 || mood == .settle && moodTime < 0.22
        let squash = 1 - 0.30 * bounce.value * (isPot ? 0.7 : 0.25)
        let sway = isPot ? 0.03 * sin(time * 2.3) + 0.10 * act * exp(-moodTime * 2) * sin(moodTime * 26) : 0
        let base = ground.part(0, 0, turn: sway, wide: 1 / squash.squareRoot(), high: squash)
        if isPot { drawTeapot(&mesh, base) } else { drawTanukiAwake(&mesh, base) }

        // A puff of smoke hides the change.
        let since = mood == .act ? moodTime : mood == .settle ? moodTime - 0.12 : 9
        if since > 0, since < 0.7 {
            let t = since / 0.7
            for i in 0..<9 {
                let a = Double(i) * 0.7 + 0.2, far = 40 + 105 * (1 - pow(1 - t, 3)), size = (34 + Double(i % 3) * 9) * (1 - t * t) * min(1, since / 0.06)
                mesh.oval(far * cos(a), -90 + far * 0.72 * sin(a) - 26 * t, size, size * 0.86, i % 2 == 0 ? .cream : .white, line: 0.8, in: ground, detail: 20)
            }
        }
    }

    private func drawTanukiTail(_ mesh: inout Mesh, _ at: Frame) {
        let wave = 7 * sin(time * 2.4), high = 24 * (notice + act)
        let tail = Tube([Point(8, 2), Point(-26, 6 - high * 0.3), Point(-58, -8 + wave * 0.5 - high), Point(-84, -30 + wave - high)], [26, 50, 56, 30], in: at)
        mesh.tube(tail, .tabby, line: 0)
        mesh.patch(tail, 0.34, 0.52, .seal)
        mesh.patch(tail, 0.78, 1, .seal)
        mesh.outline(tail)
    }

    private func drawTanukiAwake(_ mesh: inout Mesh, _ ground: Frame) {
        let sit = clamp(stand.value) * (1 - pow(walk, 3)) * (1 - notice), up = 0.62 * sit
        let body = ground.part(26 * sit, 4 * trot - 4 * sit, turn: -up + tilt.value * 0.4)
        let flat = Frame(origin: ground.origin, across: ground.across, down: ground.down)
        drawTanukiTail(&mesh, body.part(-70, -76, turn: 0.6 * up))

        func legs(_ far: Bool) {
            for (hip, offset, front) in [(Point(-48, -62), far ? 0.5 : 0, false), (Point(44, -60), far ? 0.02 : 0.52, true)] {
                let step = foot(offset, lift: 20), spread = far ? 12.0 : 0
                // When it sits, its hind feet slide forward under it.
                let toe = Point(front ? 50 + spread - 12 * sit : -46 + spread + 38 * sit, -9) + step
                let a = body(hip), start = Point((a.x - flat.origin.x) / flat.across.x, (a.y - flat.origin.y) / flat.down.y)
                let paw = far || !front ? toe : toe + Point(16, -46) * notice
                leg(&mesh, from: start, to: paw, 34 + (front ? 16 * sit : 0), 32 + (front ? 12 * sit : 0), knee: front ? 1 : -1, widths: [36, 28, 22], .seal, in: flat)
                mesh.oval(paw.x + 6, paw.y + 1, 15, 9, .seal, in: flat, detail: 12)
            }
        }
        legs(true)
        let trunk = Tube([Point(-62, -80), Point(-20, -88), Point(26, -84), Point(54, -82)], [84, 116 + 3 * breath, 108 + 2 * breath, 84], in: body)
        mesh.tube(trunk, .tabby, line: 0)
        mesh.patch(trunk, 0.05, 0.96, across: 0.62, 1, .fawn)
        mesh.patch(trunk, 0.70, 0.95, across: 0, 0.62, .seal)
        mesh.outline(trunk)
        for x in [-44.0, -22, 0] { mesh.line([Point(x, -120), Point(x - 9, -108)], .seal, 1.2, in: body) }
        legs(false)

        let head = body.part(72, -112, turn: up * 0.9 + 0.14 * look.y - 0.10 * notice + 0.05 * sin(time * 0.9))
        for x in [-22.0, 16] {
            let ear = head.part(x, -30, turn: x * 0.012 + 0.1 * trail.value)
            mesh.oval(0, -8, 14, 16, .seal, in: ear, detail: 14)
            mesh.oval(1, -6, 7, 9, .ear, line: 0, in: ear, detail: 10)
        }
        mesh.blob([Point(-40, 8), Point(-34, -26), Point(-2, -40), Point(30, -28), Point(42, -2), Point(58, 12), Point(50, 26), Point(16, 32), Point(-22, 30)], .fawn, line: 0, in: head)
        mesh.blob([Point(-38, 4), Point(-32, -26), Point(-2, -39), Point(24, -30), Point(12, -20), Point(-14, -16)], .tabby, line: 0, in: head)
        // The mask round its eyes.
        mesh.blob([Point(6, -14), Point(24, -14), Point(32, 0), Point(24, 12), Point(2, 18), Point(-14, 22), Point(-6, 4)], .seal, line: 0, in: head)
        mesh.stroke(rounded([Point(-40, 8), Point(-34, -26), Point(-2, -40), Point(30, -28), Point(42, -2), Point(58, 12), Point(50, 26), Point(16, 32), Point(-22, 30)]).map { head($0) }, .key, 1, closed: true)
        let wide = 1 + 0.35 * notice
        mesh.oval(17, -2, 9.5 * wide, 10 * wide * max(eyes, 0.2), .cream, line: 0, in: head, detail: 12)
        mesh.eye(18, -1, 7 * wide, open: eyes, look: look, in: head)
        mesh.oval(57, 10, 7, 6, .dark, line: 0, in: head, detail: 10)
        mesh.line([Point(54, 18), Point(44, 23), Point(34, 20)], in: head)
        // The leaf goes on just before the trick.
        if notice > 0.15 { drawLeaf(&mesh, head.part(-4, -40 - 26 * (1 - notice), turn: 0.2 * sin(time * 20) * notice)) }
    }

    private func drawLeaf(_ mesh: inout Mesh, _ at: Frame) {
        mesh.blob([Point(-34, 2), Point(-14, -12), Point(12, -12), Point(36, -4), Point(14, 5), Point(-12, 7)], .moss, line: 0.9, in: at)
        mesh.line([Point(-42, 6), Point(-10, -2), Point(28, -4)], .key, 0.6, in: at)
    }

    private func drawTeapot(_ mesh: inout Mesh, _ base: Frame) {
        drawTanukiTail(&mesh, base.part(-62, -44))
        mesh.tube(Tube([Point(58, -58), Point(88, -66), Point(100, -96)], [34, 26, 17], in: base), .wood2)
        // The handle over the top.
        let handle = Tube((0...8).map { i in let a = .pi * (1 + Double(i) / 8); return Point(62 * cos(a), -112 + 66 * sin(a)) }, [9, 12, 9], in: base, detail: 2)
        mesh.tube(handle, .wood)
        for x in [-34.0, 0, 34] { mesh.oval(x, -8, 12, 11, .wood2, in: base, detail: 10) }
        mesh.blob([Point(-80, -62), Point(-62, -106), Point(0, -122), Point(62, -106), Point(80, -62), Point(56, -20), Point(0, -10), Point(-56, -20)], .wood2, in: base)
        // Cast iron bumps, and a light along the shoulder.
        for (row, y) in [-84.0, -66, -48].enumerated() { for i in 0..<7 {
            mesh.oval(-57 + 19 * Double(i) + (row == 1 ? 8 : 0), y, 3.2, 3.2, .slate, line: 0, in: base, detail: 6)
        } }
        mesh.line([Point(-60, -96), Point(-30, -110), Point(8, -114)], .slate, 1.6, in: base)
        // The lid lifts for a peek once things are quiet.
        let peek = ramp(1.4, 1.8, moodTime) * act * (0.5 + 0.5 * sin(time * 1.3)) * 14
        if peek > 5 {
            mesh.oval(0, -120, 33, 15, .dark, line: 0, in: base)
            for x in [-11.0, 11] { mesh.oval(x + 4 * look.x, -124, 6, 5 * eyes, .glowCore, line: 0, in: base, detail: 10); mesh.oval(x + 6 * look.x, -124, 2.4, 3.6 * eyes, .dark, line: 0, in: base, detail: 8) }
        }
        let lid = base.part(0, -peek * 1.3, turn: -0.012 * peek)
        mesh.blob([Point(-40, -114), Point(-22, -130), Point(0, -134), Point(22, -130), Point(40, -114), Point(0, -110)], .wood2, in: lid)
        mesh.oval(0, -139, 8, 8, .gold, in: lid, detail: 10)
        drawLeaf(&mesh, lid.part(4, -150, turn: 0.10 * sin(time * 2)))
    }
}
