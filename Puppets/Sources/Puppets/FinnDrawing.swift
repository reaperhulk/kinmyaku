import Foundation

private enum FinnArt {
    static let face = Shape("M2,-44C-24,-44 -38,-24 -37,0C-37,14 -33,24 -24,31C-14,39 2,42 14,39C29,37 40,28 41,14C42,4 38,-4 39,-14C39,-32 24,-44 2,-44Z")
    /// Short, soft baby hair, close to the head, with an uneven wisp of fringe and a tousled back.
    static let crown = Shape(
        "M38,-20C40,-34 30,-46 16,-48C10,-53 -2,-53 -8,-49C-17,-52 -28,-46 -31,-39C-39,-37 -44,-28 -42,-20C-47,-13 -46,-4 -41,0"
            + "C-43,7 -39,14 -33,14C-34,6 -33,-2 -28,-9C-25,-14 -22,-19 -21,-25C-16,-24 -11,-26 -8,-30C-3,-26 4,-27 8,-32C13,-28 20,-29 23,-33C29,-31 35,-27 38,-20Z")
    static let shine = [
        [Point(-4, -46), Point(-15, -42), Point(-20, -34), Point(-14, -31)],
        [Point(-24, -38), Point(-33, -30), Point(-34, -21), Point(-28, -20)],
        [Point(-34, -16), Point(-40, -9), Point(-37, -2)],
        [Point(16, -45), Point(8, -43), Point(4, -36)],
        [Point(24, -43), Point(31, -37), Point(33, -29)],
    ]
    /// Loose curls at the back of the head, down to the nape, as one soft cloud behind the ear.
    static let nape = Shape(
        "M-30,-24C-42,-26 -51,-20 -50,-11C-56,-7 -57,2 -52,7C-55,14 -51,22 -44,22C-44,30 -36,36 -29,32C-24,36 -17,33 -16,27L-18,0Z")
    static let napeCurls = [
        [Point(-40, -14), Point(-47, -9), Point(-45, -2), Point(-39, -3)],
        [Point(-41, 4), Point(-48, 9), Point(-45, 16), Point(-38, 13)],
        [Point(-33, 17), Point(-38, 24), Point(-32, 29), Point(-26, 25)],
    ]
    static let mouth = Shape("M6,20C12,23 22,23 28,19C27,28 22,32 17,32C11,32 7,28 6,20Z")
    static let teeth = Shape("M8,21.5C14,24 21,24 26.5,21L25,25C20,27 14,27 10,26Z")
    static let foot = Shape("M-9,-10L10,-11C14,-9 26,-9 30,-1C31,4 27,6 20,6L-7,6C-12,3 -11,-5 -9,-10Z")
    static let toe = Shape("M17,-7C24,-7 29,-4 30,-1C31,4 27,6 20,6L14,6C14,1 15,-4 17,-7Z")
    static let antlers = [Shape("M13,-19C7,-22 6,-30 9,-33C12,-32 12,-28 14,-28C15,-32 18,-32 18,-28C18,-24 17,-20 13,-19Z"),
                          Shape("M25,-18C32,-20 35,-27 32,-31C29,-30 28,-27 27,-27C26,-30 22,-31 22,-27C22,-22 22,-19 25,-18Z")]
}

/// A patch of cloth: `u` runs across it from -1 to 1, and `v` runs down it from 0 to 1.
private struct Cloth {
    let at: (Double, Double) -> Point

    func patch(_ u: ClosedRange<Double>, _ v: ClosedRange<Double>, down: Bool, _ ink: Ink, _ mesh: inout Mesh) {
        let steps = down ? 8 : 4
        let one = (0...steps).map { i -> Point in
            let t = Double(i) / Double(steps)
            return down ? at(u.lowerBound, lerp(v.lowerBound, v.upperBound, t)) : at(lerp(u.lowerBound, u.upperBound, t), v.lowerBound)
        }
        let other = (0...steps).map { i -> Point in
            let t = Double(i) / Double(steps)
            return down ? at(u.upperBound, lerp(v.lowerBound, v.upperBound, t)) : at(lerp(u.lowerBound, u.upperBound, t), v.upperBound)
        }
        mesh.band(one + other.reversed(), ink, line: 0)
    }

    /// Red tartan. The pattern is part of the cloth, so it bends with it.
    func tartan(columns: [Double], rows: [Double], wide: Double, high: Double, _ mesh: inout Mesh) {
        patch(-1...1, 0...1, down: true, .tartan, &mesh)
        for u in columns { patch((u - wide)...(u + wide), 0...1, down: true, .tartan2, &mesh) }
        for v in rows { patch(-1...1, (v - high)...(v + high), down: false, .tartan2, &mesh) }
        for u in columns { for v in rows { patch((u - wide)...(u + wide), (v - high)...(v + high), down: false, .dark, &mesh) } }
        for u in columns { mesh.stroke((0...8).map { at(u, Double($0) / 8) }, .trim, 0.38) }
        for v in rows { mesh.stroke((0...4).map { at(Double($0) / 2 - 1, v) }, .moss, 0.38) }
    }

    /// Key lines down both sides, and across the end.
    func edges(_ mesh: inout Mesh, end: Bool = true) {
        let one = (0...8).map { at(-1, Double($0) / 8) }, other = (0...8).map { at(1, Double($0) / 8) }
        if end { return mesh.stroke(one + [at(-0.5, 1), at(0, 1), at(0.5, 1)] + other.reversed(), .key, 1) }
        mesh.stroke(one, .key, 1)
        mesh.stroke(other, .key, 1)
    }
}

extension Finn {
    private static let hips = Point(0, -74)

    /// Replaces the mesh with the current pose and his bear, in the same tile coordinates as the game.
    public func draw(into mesh: inout Mesh) {
        mesh.clear()
        drawBear(&mesh)
        draw(.body, &mesh)
        draw(.head, &mesh)
    }

    /// Someone who holds him puts an arm between the two, so that it goes round him but never over his face.
    enum Part { case body, head }

    /// Draws a part of him over what is already in the mesh.
    func draw(_ part: Part, _ mesh: inout Mesh) {

        let low = ramp(0, 1, sit), rising = sin(.pi * sit), swing = 2 * .pi * stride
        let side = turn < 0 ? -1.0 : 1
        let giggle = plopLaugh
        // He waddles: his weight goes over each foot in turn, a little too far.
        let sway = walk * 0.085 * sin(swing) + 0.02 * sin(time * 1.3) * (1 - walk)
        let dip = walk * 4 * abs(sin(swing)) + 26 * bounce.value + 1.2 * sin(time * 2.1)
        let ground = Point(x, floor) * Puppet.unitsPerTile
        let hips = Point(8 * sway / 0.085 * walk - 16 * rising * side, lerp(-70, -20, low) - 6 * rising + dip * (1 - 0.7 * low))
        let bent = lean.value + side * (0.85 * rising + 0.13 * cuddle) + sway + giggle
        func chest(_ p: Point) -> Point { ground + hips + turned(p - Self.hips, bent) }

        func legs() {
            for (i, foot) in [-1.0, 1].enumerated() {
                let phase = (stride + Double(i) * 0.5).truncatingRemainder(dividingBy: 1)
                // Flat on the ground for a little over half of each step, so that no foot ever slides.
                let down = 0.56, on = phase < down
                let along = on ? 0.5 - phase / down : ramp(down, 1, phase) - 0.5
                let up = on ? 0 : sin(.pi * (phase - down) / (1 - down))
                let reach = 0.34 * Puppet.unitsPerTile * down
                var ankle = Point(foot * 15, -6)
                ankle.x += walk * (along * reach * side - foot * 5)
                ankle.y -= walk * 19 * up
                let kick = 3 * sin(time * 5 + foot) * low * (0.4 + 0.6 * smile)
                ankle = lerp(ankle, Point(side * 20 + foot * 32, -20 + kick), low)
                let hip = hips + Point(foot * 12, 4)
                let limb = reachLeg(hip, ankle, side: lerp(-side, -foot, low))
                let line = bend(ground + hip, ground + limb.joint, ground + limb.end, fullness: 0.5)
                let tip = lerp(side * walk * (up * 18 - (on ? 0 : 6)), foot * -52, low) * degrees
                let flip = low > 0.5 ? foot : turn
                if low > 0.5 { drawLeg(&mesh, line) }
                drawFoot(&mesh, line[14], angle: tip, flip: flip)
                if low <= 0.5 { drawLeg(&mesh, line) }
                drawMoose(&mesh, line[14], angle: tip, flip: flip)
            }
        }
        if part == .body {
            if low < 0.5 { legs() }
            drawShirt(&mesh, side, chest)
            if low >= 0.5 { legs() }
            // The arm at his back passes under his chin, so that it never hides his face.
            return drawArm(&mesh, -side, chest)
        }

        let head = chest(Point(4 * side, -181)) + Point(0, 10 * bounce.value)
        let tilt = bent * 0.35 + 0.05 * sin(time * 0.9) + side * (0.16 * cuddle - 0.10 * look.y * -0.6) - sway * 0.8
        drawHead(&mesh, head, tilt)
        drawArm(&mesh, side, chest)
    }

    /// The back half of Finn on somebody's shoulders: his body, and the leg on the far side of their neck.
    /// `seat` is where he sits and `ankle` is where that foot is held.
    func drawRidingBehind(_ mesh: inout Mesh, seat: Point, ankle: Point, lean: Double) {
        drawShirt(&mesh, turn < 0 ? -1 : 1, riding(seat, lean))
        drawRidingLeg(&mesh, seat: seat, ankle: ankle)
    }

    /// The front half, over their head: his other leg, his arms and his head.
    func drawRidingFront(_ mesh: inout Mesh, seat: Point, ankle: Point, lean: Double) {
        let side = turn < 0 ? -1.0 : 1, chest = riding(seat, lean)
        drawRidingLeg(&mesh, seat: seat, ankle: ankle)
        drawArm(&mesh, -side, chest)
        drawArm(&mesh, side, chest)
        drawHead(&mesh, chest(Point(4 * side, -181)) + Point(0, 10 * bounce.value), lean * 0.4 + 0.06 * sin(time * 0.9))
    }

    private func riding(_ seat: Point, _ lean: Double) -> (Point) -> Point {
        { p in seat + turned(p - Self.hips, lean) }
    }

    private func drawRidingLeg(_ mesh: inout Mesh, seat: Point, ankle: Point) {
        let side = turn < 0 ? -1.0 : 1, hip = seat + Point(side * 5, 8)
        // Down behind the ear, then forward onto the chest.
        let half = max(31, length(ankle - hip) * 0.54)
        let limb = reach(from: hip, to: ankle, half, half, bend: side)
        let line = bend(hip, limb.joint, limb.end, fullness: 0.6)
        let kick = 0.25 + 0.12 * sin(time * 3.1 + ankle.x)
        drawFoot(&mesh, line[14], angle: side * kick, flip: turn)
        drawLeg(&mesh, line)
        drawMoose(&mesh, line[14], angle: side * kick, flip: turn)
    }

    private var plopLaugh: Double { arms[.clap, default: 0] * 0.05 * sin(time * 15) * sit }

    private func reachLeg(_ hip: Point, _ ankle: Point, side: Double) -> (joint: Point, end: Point) {
        reach(from: hip, to: ankle, 31, 31, bend: side)
    }

    // MARK: Parts

    private func drawShirt(_ mesh: inout Mesh, _ side: Double, _ chest: @escaping (Point) -> Point) {
        let breath = 0.6 * sin(time * 2.1)
        let cloth = Cloth { u, v in
            // Narrow shoulders and a round belly.
            let half = 21 + 9 * sin(.pi * min(v * 0.62 + 0.06, 1)) + breath * v
            let sag = 5 * (1 - u * u) * v
            return chest(Point(u * half + side * 4 * sin(.pi * v * 0.7), lerp(-146, -64, v) + sag))
        }
        mesh.round(ellipse(Point(0, -146), 12, 9, detail: 12).map(chest), .fair, line: 0.8)
        cloth.tartan(columns: [-0.62, 0.12, 0.86], rows: [0.24, 0.56, 0.88], wide: 0.19, high: 0.075, &mesh)
        cloth.edges(&mesh)
        cloth.patch(-0.72...0.72, -0.01...0.07, down: false, .dark, &mesh)
    }

    private func drawLeg(_ mesh: inout Mesh, _ line: [Point]) {
        let edges = ribbon(line, width: { lerp(28, 21, $0) })
        let n = line.count
        let cloth = Cloth { u, v in
            let at = v * Double(n - 1), i = min(Int(at), n - 2), t = at - Double(i)
            return lerp(lerp(edges[i], edges[i + 1], t), lerp(edges[2 * n - 1 - i], edges[2 * n - 2 - i], t), (u + 1) / 2)
        }
        cloth.tartan(columns: [0.1], rows: [0.2, 0.52], wide: 0.28, high: 0.085, &mesh)
        // Checked socks, pulled up over the cuffs.
        cloth.patch(-1...1, 0.70...1, down: false, .tartan, &mesh)
        for (u, v) in [(-1.0, 0.76), (0, 0.76), (-0.5, 0.88), (0.5, 0.88)] { cloth.patch(u...(u + 0.5), v...(v + 0.12), down: false, .dark, &mesh) }
        cloth.patch(-1...1, 0.68...0.76, down: false, .bear2, &mesh)
        cloth.edges(&mesh, end: false)
    }

    /// A sock foot. The moose on its toe goes on last, over the leg.
    private func drawFoot(_ mesh: inout Mesh, _ ankle: Point, angle: Double, flip: Double) {
        let across = (flip < 0 ? -1.0 : 1) * max(0.4, abs(flip))
        func move(_ p: Point) -> Point { ankle + turned(Point(p.x * across, p.y), angle) }
        mesh.fill(FinnArt.foot, .tartan, by: move)
        mesh.fill(FinnArt.toe, .bear2, line: 0, by: move)
    }

    private func drawMoose(_ mesh: inout Mesh, _ ankle: Point, angle: Double, flip: Double) {
        let across = (flip < 0 ? -1.0 : 1) * max(0.4, abs(flip))
        func move(_ p: Point) -> Point { ankle + turned(Point(p.x * across, p.y), angle) }
        for antler in FinnArt.antlers { mesh.fill(antler, .bear, line: 0.4, by: move) }
        mesh.round(ellipse(Point(19, -11), 11, 9, detail: 14).map(move), .tan, line: 0.6)
        for x in [16.0, 23] { mesh.round(ellipse(Point(x, -13), 1.5, 1.9, detail: 8).map(move), .dark, line: 0) }
    }

    /// Where each hand wants to be. `turn` carries him round smoothly, so that no hand changes sides in one frame.
    func handGoal(_ which: Double) -> Point {
        let front = (1 + which * turn) / 2, swing = 2 * .pi * stride
        func goal(_ arms: Arms) -> Point {
            switch arms {
            case .rest: Point(which * 33 + 2 * sin(time * 1.1 + which), -92)
            // Both hands up to keep his balance, as new walkers do.
            case .balance: Point(which * 54, -138 - 6 * sin(swing + which))
            case .reach: Point(turn * (60 + 6 * front), -142 + 22 * front + 4 * sin(swing + which * 1.5))
            case .up: Point(which * 50 + turn * 8, -164 + 5 * sin(time * 6.5 + which * 0.6))
            case .wave: lerp(Point(which * 34, -96), Point(which * 58, -160) + turned(Point(0, -10), 0.9 * sin(time * 6.5)), front)
            case .clap: Point(turn * 14 + which * (11 - 8 * cos(time * 11)), -112)
            case .hug: Point(turn * (66 - 5 * front), -150 + 16 * front + 2 * sin(time * 3))
            // On somebody's shoulders, with both hands on their hair.
            case .hold: Point(turn * (32 + 11 * front), -129 + 2 * sin(time * 2 + which))
            case .floor: Point(which * 22 + turn * 56, -96)
            case .pat: which < 0 ? Point(-76, -108 + 9 * sin(time * 8)) : Point(24, -92)
            }
        }
        return blended(goal)
    }

    private func blended(_ value: (Arms) -> Point) -> Point {
        var sum = Point.zero, total = 0.0
        for arm in Arms.allCases { let weight = arms[arm, default: 0]; sum += value(arm) * weight; total += weight }
        return sum / max(total, 1e-6)
    }

    /// Which way the elbow goes: out from his sides when an arm hangs, and down when it is held up or out.
    func elbowGoal(_ which: Double) -> Double {
        blended { arms in
            switch arms {
            case .rest, .pat, .clap: Point(-which, 0)
            case .balance, .up: Point(which, 0)
            case .wave: Point(lerp(-which, which, (1 + which * turn) / 2), 0)
            case .reach, .hug, .hold, .floor: Point(turn, 0)
            }
        }.x
    }

    private func handShape(_ which: Double) -> Hand {
        var shape = Hand.relaxed, total = arms[.rest, default: 0]
        let shapes: [(Arms, Hand)] = [
            (.balance, .open), (.reach, .open), (.up, .open), (.wave, .open), (.clap, .flat), (.hug, .flat), (.floor, .flat), (.pat, .flat), (.hold, .grip)]
        for (arm, hand) in shapes {
            let weight = arms[arm, default: 0]
            total += weight
            if total > 1e-6 { shape = shape.mixed(hand, weight / total) }
        }
        return shape
    }

    /// Shoulder, elbow and hand, before he leans.
    func armLimb(_ i: Int) -> Joints.Limb {
        let which = i == 0 ? -1.0 : 1, shoulder = Point(which * 20, -134)
        let r = reach(from: shoulder, to: hands[i].place, 27, 27, bend: elbows[i])
        return .init(root: shoulder, middle: r.joint, end: r.end)
    }

    private func drawArm(_ mesh: inout Mesh, _ which: Double, _ chest: @escaping (Point) -> Point) {
        let limb = armLimb(which < 0 ? 0 : 1)
        let line = bend(limb.root, limb.middle, limb.end, fullness: 0.6).map(chest)
        let end = line[14], along = (line[14] - line[12]) / (length(line[14] - line[12]) + 1e-6)
        handShape(which).draw(&mesh, at: end + along * 4, way: along, side: which, size: 0.8, .fair)
        let edges = ribbon(line, width: { lerp(24, 19, $0) }), n = line.count
        let cloth = Cloth { u, v in
            let at = v * Double(n - 1), i = min(Int(at), n - 2), t = at - Double(i)
            return lerp(lerp(edges[i], edges[i + 1], t), lerp(edges[2 * n - 1 - i], edges[2 * n - 2 - i], t), (u + 1) / 2)
        }
        cloth.tartan(columns: [0], rows: [0.24, 0.6], wide: 0.3, high: 0.1, &mesh)
        cloth.patch(-1.08...1.08, 0.82...1, down: false, .dark, &mesh)
        cloth.edges(&mesh)
    }

    private func drawHead(_ mesh: inout Mesh, _ centre: Point, _ tilt: Double) {
        // A quick turn of the head keeps some width, so it never looks like a card.
        let across = (turn < 0 ? -1.0 : 1) * max(0.56, abs(turn))
        func move(_ p: Point) -> Point { centre + turned(Point(p.x * across, p.y), tilt) }
        func features(_ p: Point) -> Point { move(p + 3.5 * look) }

        // The curls hang from behind the ear and bounce a moment after the head.
        let root = Point(-28, -14)
        func curl(_ p: Point) -> Point {
            let q = p - root, late = clamp(length(q) / 44)
            return move(root + turned(q, (curls.value * 0.22 + 0.03 * sin(time * 1.8 + p.y * 0.05)) * late))
        }
        mesh.fill(FinnArt.nape, .ginger, line: 0.75, by: curl)
        for line in FinnArt.napeCurls { mesh.stroke(smooth(line, detail: 5).map(curl), .ginger2, 0.6) }
        mesh.fill(FinnArt.face, .fair, by: move)
        for x in [-6.0, 30] { mesh.round(ellipse(Point(x, 17), 7.5, 6, detail: 14).map(features), .blush, line: 0) }

        let closed = blinkIn < 0 || cuddle > 0.6
        for x in [2.0, 28] {
            func eye(_ p: Point) -> Point { features(Point(x, 3) + p) }
            if closed {
                mesh.stroke([Point(-7, 2), Point(-3, -2), Point(3, -2), Point(7, 2)].map(eye), .key, 1)
            } else {
                let gaze = Point(1.6 * look.x, 1.2 * look.y)
                mesh.round(ellipse(.zero, 8.4, 8.2, detail: 16).map(eye), .white, line: 0)
                mesh.round(ellipse(gaze, 6.3, 7.2, detail: 14).map(eye), .bear2, line: 0)
                mesh.round(ellipse(gaze, 4.4, 5.2, detail: 12).map(eye), .dark, line: 0)
                mesh.round(ellipse(gaze + Point(1.6, -2.6), 1.9, 1.9, detail: 8).map(eye), .white, line: 0)
                mesh.stroke([Point(-7, -5), Point(-3, -8), Point(3, -8), Point(7, -5)].map(eye), .key, 0.75)
            }
            mesh.stroke([Point(-7, -15), Point(-2, -18), Point(3, -18), Point(7, -15.5)].map { eye($0 - Point(0, 1.5 * smile)) }, .ginger2, 0.7)
        }
        mesh.stroke([Point(12, 12), Point(14, 15.5), Point(19, 15.5), Point(21, 12)].map(features), .skin2, 1)
        let open = ramp(0.45, 1, smile) * (1 - cuddle)
        if open > 0.1 {
            func lips(_ p: Point) -> Point { features(Point(p.x, 20 + (p.y - 20) * open)) }
            mesh.fill(FinnArt.mouth, .lip, line: 0.7, by: lips)
            mesh.fill(FinnArt.teeth, .white, line: 0, by: lips)
        } else {
            mesh.stroke([Point(10, 23), Point(15, 25.5), Point(20, 25.5), Point(25, 22.5)].map(features), .lip, 0.9)
        }

        mesh.fill(FinnArt.crown, .ginger, line: 0.75, by: move)
        for line in FinnArt.shine { mesh.stroke(smooth(line, detail: 5).map(move), .ginger2, 0.6) }
        mesh.round(ellipse(Point(-29, 9), 7.5, 10.5, detail: 14).map(move), .fair, line: 0.8)
        mesh.stroke([Point(-27, 4), Point(-31, 6), Point(-30, 12)].map(move), .skin2, 0.7)
    }

    /// A brown bear nearly half his height, always sitting where he left it.
    func drawBear(_ mesh: inout Mesh) {
        let seat = Point(home - 0.33, floor) * Puppet.unitsPerTile
        let tilt = -0.06 + 0.10 * bear.value
        func move(_ p: Point) -> Point { seat + turned(p, tilt) }
        func part(_ centre: Point, _ rx: Double, _ ry: Double, _ ink: Ink, angle: Double = 0, line: Double = 1) {
            mesh.round(ellipse(.zero, rx, ry, detail: 20).map { move(centre + turned($0, angle)) }, ink, line: line)
        }
        for x in [-1.0, 1] { part(Point(x * 32, -46), 12, 25, .bear, angle: x * -0.38) }
        part(Point(0, -40), 34, 40, .bear)
        mesh.stroke([Point(0, -66), Point(1, -46), Point(0, -24)].map(move), .bear2, 0.6)
        for x in [-1.0, 1] {
            part(Point(x * 25, -14), 17, 15, .bear)
            part(Point(x * 26, -13), 10.5, 9.5, .rib, line: 0.4)
        }
        for x in [-1.0, 1] { part(Point(x * 24, -121), 10, 10, .bear); part(Point(x * 24, -120), 5, 5, .bear2, line: 0) }
        part(Point(0, -97), 33, 30, .bear)
        part(Point(2, -87), 15, 13, .tan, line: 0.6)
        part(Point(2, -94), 5.5, 3.8, .dark, line: 0)
        mesh.stroke([Point(2, -92), Point(2, -84)].map(move), .dark, 0.6)
        for x in [-14.0, 18] { part(Point(x, -101), 3, 3.4, .dark, line: 0) }
    }
}
