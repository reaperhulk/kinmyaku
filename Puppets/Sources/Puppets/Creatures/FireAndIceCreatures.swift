import Foundation

/// Fire and Ice: an ember newt, a sliding penguin and an Arctic fox.
extension CreaturePuppet {
    /// Black as basalt, with embers down its back that brighten well before it is too hot to touch.
    func drawNewt(_ mesh: inout Mesh, _ ground: Frame) {
        let heat = clamp(0.18 + 0.05 * breath + notice * ramp(0, 0.9, moodTime) * 0.8 + act * 0.9 + settle * 0.7 * (1 - ramp(0, 1.2, moodTime)))
        let curve = 9.0 + 3 * walk, swim = stride * 2 * .pi + (1 - walk) * 0.4 * sin(time * 0.8)
        func side(_ x: Double) -> Double { curve * sin(swim - x * 0.018) }
        let lift = 6 * (notice + act), body = ground.part(0, -lift + 4 * bounce.value)

        func legs(_ far: Bool) {
            for (x, offset) in [(-42.0, far ? 0.5 : 0), (44.0, far ? 0 : 0.5)] {
                let hip = Point(x + (far ? 8 : 0), -30 - lift), toe = Point(x + (far ? 14 : -2), -5) + foot(offset, lift: 13)
                leg(&mesh, from: hip, to: toe, 21, 20, knee: x > 0 ? -1 : 1, widths: [22, 16, 12], far ? .dark : .wood2, in: ground)
                for k in [-6.0, 1, 8] { mesh.line([toe, toe + Point(k + 4, 4)], .key, 1.6, in: ground) }
            }
        }
        legs(true)
        let tailTip = 10 * sin(time * 1.6) - 26 * (notice + act)
        let line = [Point(-168, -14 + tailTip), Point(-128, -14 + tailTip * 0.4 + side(-128)), Point(-88, -30 + 0.4 * side(-88)), Point(-44, -38), Point(0, -40 + 0.15 * side(0)), Point(46, -40)]
        let trunk = Tube(line, [9, 20, 36, 52 + 1.5 * breath, 56 + 2 * breath, 46], in: body)
        mesh.tube(trunk, .wood2, line: 0)
        mesh.patch(trunk, 0, 1, across: 0.70, 1, heat > 0.75 ? .glowLava : .ginger)
        mesh.outline(trunk)
        // Embers: dull red, then orange, then nearly white.
        let (rim, core): (Ink, Ink) = heat > 0.72 ? (.glowLava, .glowCore) : heat > 0.36 ? (.ginger, .glowLava) : (.tartan2, .ginger)
        for i in 0..<8 {
            let t = 0.14 + 0.107 * Double(i), size = (7 + 3.5 * sin(.pi * t)) * (0.8 + 0.5 * heat + 0.10 * heat * sin(time * 9 + Double(i) * 1.7))
            let at = trunk.point(t, across: 0.30)
            for (ink, k) in [(rim, 1.0), (core, 0.55)] { mesh.round(ellipse(.zero, size * k * 1.15, size * k * 0.9, detail: 10).map { at + $0 }, ink, line: 0) }
        }
        let head = body.part(56, -42, turn: 0.10 * look.y + 0.05 * sin(swim) * walk - 0.12 * notice)
        mesh.blob([Point(-20, 4), Point(-14, -20), Point(12, -26), Point(40, -16), Point(52, 0), Point(40, 14), Point(8, 20), Point(-14, 18)], .wood2, line: 0, in: head)
        mesh.blob([Point(-12, 14), Point(14, 6), Point(50, 4), Point(40, 14), Point(8, 20)], heat > 0.75 ? .glowLava : .ginger, line: 0, in: head)
        mesh.stroke(rounded([Point(-20, 4), Point(-14, -20), Point(12, -26), Point(40, -16), Point(52, 0), Point(40, 14), Point(8, 20), Point(-14, 18)]).map { head($0) }, .key, 1, closed: true)
        mesh.line([Point(50, 4), Point(34, 7), Point(20, 4)], in: head)
        mesh.oval(20, -16, 11, 11, .wood2, line: 0.8, in: head, detail: 12)
        mesh.oval(22, -16, 8, 8.5 * max(eyes, 0.15), .glowCore, line: 0, in: head, detail: 12)
        mesh.oval(23 + 2 * look.x, -16, 3, 6 * max(eyes, 0.15), .dark, line: 0, in: head, detail: 8)
        legs(false)
        // The air shivers above it.
        if heat > 0.5 {
            for i in 0..<4 {
                let x = -78.0 + 44 * Double(i), t = (time * 0.9 + Double(i) * 0.31).truncatingRemainder(dividingBy: 1), high = -82 - 52 * t
                mesh.line((0...4).map { k in Point(x + 6 * sin(time * 7 + Double(k) * 1.5 + Double(i)), high - 9 * Double(k)) }, act > 0.4 ? .glowCore : .glowLava, 1.5 * sin(.pi * t) * heat, in: ground)
            }
        }
    }

    /// Waddles, honks, flops on its belly and tobogganed away it goes.
    func drawPenguin(_ mesh: inout Mesh, _ ground: Frame) {
        let slide = act > 0.02 ? ramp(0.05, 0.32, mood == .act ? moodTime : 1) * act : 0
        let rock = 0.12 * walk * sin(stride * 2 * .pi)
        let honk = notice * max(0, sin(moodTime * 16))
        // It turns about its feet, then lies along the ice with its belly down.
        let body = ground.part(-46 * slide, -52 * slide + 4 * abs(rock) * -20, turn: rock + 1.42 * slide - 0.12 * notice + 0.5 * settle * exp(-moodTime * 4) + 0.03 * slide * sin(time * 13),
                               high: 1 - 0.03 * bounce.value)

        // Feet: walking, or trailing behind.
        for (k, x) in [(0.0, 12.0), (0.5, -14.0)] {
            if slide < 0.5 {
                let step = foot(k, lift: 13), at = ground.part(x + step.x, step.y - 4, turn: -0.4 * step.y / -13 * 0.5)
                mesh.blob([Point(-14, -4), Point(4, -11), Point(24, -2), Point(22, 5), Point(-12, 5)], .apricot, in: at)
            } else {
                let kick = 0.4 * sin(time * 15 + k * 6)
                mesh.blob([Point(-9, -2), Point(9, -2), Point(12, 24), Point(-11, 24)], .apricot, in: body.part(x, -4, turn: kick))
            }
        }
        let far = body.part(30, -160, turn: -0.35 - 0.9 * notice - 0.4 * slide - 0.20 * sin(time * 1.6) - honk * 0.7)
        flipper(&mesh, far, .dark)
        mesh.blob([Point(-28, -8), Point(-54, -22), Point(-36, -34)], .dark, line: 0.9, in: body)
        let fat = 2 * breath
        let shape = [Point(-34, -6), Point(-56 - fat, -60), Point(-50, -130), Point(-34, -196), Point(-6, -226), Point(24, -216), Point(38, -190), Point(44, -130), Point(56 + fat, -66), Point(36, -8), Point(0, 0)]
        mesh.blob(shape, .dark, line: 0, in: body)
        mesh.blob([Point(-14, -8), Point(-20, -70), Point(-4, -130), Point(20, -168), Point(38, -150), Point(43, -120), Point(54 + fat, -66), Point(35, -10), Point(8, -3)], .white, line: 0, in: body)
        mesh.blob([Point(10, -170), Point(26, -186), Point(39, -176), Point(42, -148), Point(24, -150)], .gold, line: 0, in: body)
        mesh.stroke(rounded(shape).map { body($0) }, .key, 1, closed: true)

        let head = body.part(8, -196, turn: 0.18 * look.y - 0.35 * notice * (0.5 + 0.5 * honk) - 0.85 * slide)
        mesh.oval(-6, -8, 40, 35, .dark, line: 0, in: head, detail: 20)
        mesh.stroke(ellipse(Point(-6, -8), 40, 35, detail: 26).enumerated().filter { !(3...9).contains($0.offset) }.map { head($0.element) }.rotated(by: 7), .key, 1)
        mesh.blob([Point(2, -16), Point(16, -24), Point(28, -12), Point(24, 6), Point(6, 10)], .white, line: 0, in: head)
        mesh.oval(-12, 6, 11, 14, .gold, line: 0, in: head, detail: 12)
        mesh.eye(14, -8, 8.5, open: slide > 0.5 ? 0 : eyes, look: look, in: head)
        // The beak opens to honk.
        let gape = 0.42 * honk
        mesh.blob([Point(-2, 0), Point(18, 2), Point(34, 7), Point(14, 9), Point(-3, 8)], .nose, line: 0.8, in: head.part(28, -8, turn: gape))
        mesh.blob([Point(-3, -7), Point(16, -6), Point(38, 5), Point(16, 5), Point(-3, 4)], .apricot, line: 0.8, in: head.part(28, -8, turn: -gape))
        let near = body.part(-14, -158, turn: 0.18 + 1.0 * notice + 0.75 * slide + 0.14 * sin(time * 1.6 + 1) + rock * 1.4 + honk * 0.8)
        flipper(&mesh, near, .dark)

        // Snow thrown up in front of the slide.
        if slide > 0.5 {
            for i in 0..<6 {
                let t = (time * 2.6 + Double(i) * 0.17).truncatingRemainder(dividingBy: 1)
                let x = lerp(150, -140, t) - 10 * Double(i % 2), size = (15 - 9 * t) * clamp(pace / 2)
                if size > 1 { mesh.oval(x, -6 - 58 * t * (1 - t) - Double(i % 3) * 7, size, size * 0.8, .white, line: 0.7, in: ground, detail: 10) }
            }
        }
    }

    private func flipper(_ mesh: inout Mesh, _ at: Frame, _ ink: Ink) {
        mesh.blob([Point(-11, -8), Point(10, -8), Point(17, 34), Point(9, 78), Point(-3, 86), Point(-14, 44)], ink, in: at)
        mesh.line([Point(6, 8), Point(9, 40), Point(3, 66)], .slate, 1.2, in: at)
    }

    /// Trots after the light, sits with its tail round its feet, and dives nose first into the snow.
    func drawFox(_ mesh: inout Mesh, _ ground: Frame) {
        let leap = act * (isGrounded ? 0 : 1), buried = mood == .act && isGrounded && moodTime > 0.3 ? 1.0 : settle * (moodTime < 0.25 ? 1 : 0)
        let shake = settle * ramp(0.25, 0.4, moodTime) * (1 - ramp(0.75, 1, moodTime))
        let sit = clamp(stand.value, 0, 1.05) * (1 - walk) * (1 - act) * (1 - settle)
        let dive = leap * clamp(rise * 0.16, -0.6, 0.95) + 0.80 * buried
        let gallop = clamp(pace - 2, 0, 1)
        let body = ground.part(-26 * sit, -18 * leap - 7 * trot * (0.4 + gallop) + 8 * bounce.value - 20 * buried, turn: dive - 0.62 * sit + 0.10 * gallop * sin(stride * 2 * .pi))
        func local(_ p: Point) -> Point { let a = body(p) - ground.origin; return Point(a.x / ground.across.x, a.y) }

        // The tail is as long as the fox.
        let wave = 9 * sin(time * 1.8), curl = sit
        func tail() {
            let line = [
                Point(-72, -96), lerp(Point(-112, -104 - 22 * trail.value), Point(-104, -52), curl),
                lerp(Point(-156, -92 + wave - 50 * trail.value + 34 * buried), Point(-92, -10), curl),
                lerp(Point(-200, -100 + wave * 1.7 - 80 * trail.value - 40 * buried), Point(-38, 2 + wave * 0.2), curl),
            ]
            let brush = Tube(line.enumerated().map { i, p in curl > 0.5 && i > 0 ? lerp(p, unsit(p), curl) : p }, [22, 46, 58, 26], in: body)
            mesh.tube(brush, .white, line: 0)
            mesh.patch(brush, 0, 0.9, across: 0.66, 1, .steel)
            mesh.outline(brush)
        }
        // Undoes the slope of a sitting body, so that the tail lies along the ground.
        func unsit(_ p: Point) -> Point { turned(p + Point(0, 0), 0.62) + Point(8, 0) }
        tail()

        func legs(_ far: Bool) {
            for (hip, offset, front) in [(Point(-50, -78), far ? 0.5 : 0, false), (Point(46, -76), far ? 0.05 + 0.3 * gallop : 0.55 + 0.1 * gallop, true)] {
                let start = local(hip), step = foot(offset, lift: 26 + 12 * gallop), x = far ? 13.0 : 0
                var toe = Point(front ? 52 + x : -54 + x, -7) + step
                toe = lerp(toe, front ? Point(44 + x, -7) : Point(-24 + x, -7), sit)
                // Front feet reach for the snow, and hind feet trail.
                toe = lerp(toe, start + turned(front ? Point(40, 44) : Point(-34, 50), dive * 0.4), leap)
                if buried > 0.5, !front { toe = start + turned(Point(-30 + 12 * sin(time * 22 + offset * 6), 46), 0.3) }
                leg(&mesh, from: start, to: toe, 40 + (front ? 10 * sit : 0), 40 + (front ? 8 * sit : 0), knee: front ? 1 : -1, widths: [40, 23, 17], far ? .steel : .white, in: ground)
                mesh.oval(toe.x + 6, toe.y + 1, 13, 8, far ? .steel : .white, line: 0.9, in: ground, detail: 12)
            }
        }
        legs(true)
        let trunk = Tube([Point(-60, -92), Point(-20, -96), Point(24, -94), Point(56, -96)], [66, 74 + 2 * breath, 76 + 2 * breath, 66], in: body)
        mesh.tube(trunk, .white, line: 0)
        mesh.patch(trunk, 0.04, 0.86, across: 0.70, 1, .steel)
        mesh.outline(trunk)
        legs(false)
        // Fur on its chest.
        mesh.plate([Point(42, -118), Point(70, -110), Point(74, -92), Point(64, -88), Point(66, -76), Point(54, -78), Point(50, -66), Point(40, -80)], .white, line: 0, in: body)
        mesh.line([Point(74, -98), Point(70, -86), Point(66, -88)], .steel, 1, in: body)

        let cock = 0.22 * sit * pow(max(0, sin(time * 0.6)), 4)
        let head = body.part(74, -126, turn: 0.58 * sit - 0.5 * dive + 0.18 * look.y + cock + 0.45 * shake * sin(time * 32) + 0.05 * sin(time * 1.1))
        guard buried < 0.5 else { return snow(&mesh, ground, local(Point(76, -112))) }
        for (x, late) in [(-16.0, 0.0), (6, 1)] {
            let ear = head.part(x, -26, turn: -0.18 + 0.02 * x - 0.35 * gallop + 0.12 * sin(time * 1.3 + late) - 0.3 * trail.value)
            mesh.blob([Point(-14, 6), Point(-14, -16), Point(-1, -38), Point(12, -16), Point(14, 6)], .white, in: ear)
            mesh.blob([Point(-6, 2), Point(-6, -12), Point(0, -26), Point(6, -12), Point(6, 2)], .ear, line: 0, in: ear)
        }
        let face = [Point(-34, 4), Point(-28, -24), Point(0, -34), Point(26, -22), Point(44, -2), Point(66, 10), Point(62, 20), Point(30, 24), Point(0, 28), Point(-24, 24)]
        mesh.blob(face, .white, in: head)
        mesh.line([Point(-22, 22), Point(-10, 16), Point(-6, 24), Point(6, 18)], .steel, 1, in: head)
        mesh.eye(22, -6, 8, open: shake > 0.3 ? 0 : eyes * (1 - 0.35 * sit), look: look, in: head)
        mesh.oval(64, 11, 6.5, 5.5, .dark, line: 0, in: head, detail: 10)
        mesh.line([Point(58, 19), Point(46, 20), Point(36, 15)], in: head)
        if shake > 0.1 {
            for i in 0..<8 {
                let a = Double(i) * 0.8 + 3.3, t = clamp((moodTime - 0.25) / 0.7), far = 40 + 90 * t
                mesh.oval(far * cos(a), -10 + far * 0.7 * sin(a) + 70 * t * t, 7 * (1 - t) + 1, 7 * (1 - t) + 1, .white, line: 0.6, in: head, detail: 8)
            }
        }
    }

    private func snow(_ mesh: inout Mesh, _ ground: Frame, _ at: Point) {
        mesh.blob([Point(-56, 8), Point(-40, -14), Point(-14, -26), Point(16, -24), Point(42, -12), Point(58, 8), Point(0, 10)], .white, in: ground.part(at.x + 8, -4))
        let t = clamp(moodTime < 0.3 ? 1 : (moodTime - 0.45) / 0.5)
        for i in 0..<7 where t < 1 {
            let a = .pi * (1.1 + 0.8 * Double(i) / 6), far = 30 + 80 * t
            mesh.oval(at.x + 8 + far * cos(a), -20 + far * sin(a) + 90 * t * t, 10 * (1 - t) + 1, 10 * (1 - t) + 1, .white, line: 0.7, in: ground, detail: 8)
        }
    }
}

private extension Array {
    /// The same ring, starting somewhere else.
    func rotated(by n: Int) -> [Element] { Array(self[(n % count)...] + self[..<(n % count)]) }
}
