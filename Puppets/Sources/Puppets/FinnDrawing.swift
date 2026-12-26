import Foundation

private enum FinnArt {
    /// A high round forehead, and full cheeks that are the widest part.
    static let face = Shape("M0,-48C-26,-48 -42,-30 -42,-4C-42,13 -38,27 -26,36C-13,43 11,45 24,41C39,37 48,27 47,14C46,6 42,2 42,-6C43,-14 44,-22 40,-30C33,-44 18,-48 0,-48Z")
    /// Fine hair, smooth on top and combed forward to one side by nobody in particular.
    static let crown = Shape(
        "M42,-20C44,-36 30,-50 10,-54C-8,-58 -30,-52 -41,-37C-49,-26 -51,-10 -47,3C-45,10 -41,16 -36,18C-34,12 -30,8 -28,3"
            + "C-25,-4 -25,-12 -20,-19C-15,-21 -8,-23 -3,-27C6,-26 15,-28 21,-33C29,-33 37,-28 42,-20Z")
    /// Strands from the whorl at the back of the head, light and dark.
    static let light = lines([
        "M-22,-44C-10,-50 6,-48 18,-41", "M-28,-38C-16,-42 -4,-40 6,-34", "M-36,-28C-34,-20 -34,-10 -36,-2", "M-6,-51C10,-53 24,-47 33,-37"])
    static let dark = lines(["M-30,-34C-26,-26 -26,-18 -28,-8", "M-24,-40C-14,-38 -8,-34 -4,-29", "M-42,-20C-43,-10 -42,2 -39,9"])
    /// Loose ends that curl behind the ear and at the back of the neck, from the lowest up.
    static let nape = Shape("M-18,4C-26,-10 -36,-20 -43,-14C-49,-4 -48,14 -42,22C-37,32 -26,34 -19,28Z")
    static let curls = lines([
        "M-26,14C-33,22 -35,34 -28,39C-23,41 -19,37 -22,33", "M-33,8C-42,15 -47,27 -41,34C-36,37 -32,33 -34,28",
        "M-39,-4C-50,2 -55,14 -50,21C-46,24 -42,20 -43,16", "M-41,-18C-52,-15 -58,-3 -54,5C-50,9 -46,6 -47,1"])
    /// Fine wisps that will not lie down at the front.
    static let tuft = lines([
        "M3,-51C-2,-57 -2,-64 3,-69", "M30,-42C36,-49 45,-52 53,-48", "M11,-51C9,-60 14,-68 23,-71", "M24,-46C28,-54 37,-59 47,-58", "M17,-49C19,-58 26,-65 37,-66"])
    static let brow = outline("M-6,-15C-2,-18 4,-18 8,-15.5")
    static let nose = outline("M17,14C16,18 19,20 21.5,19.5C24.5,19 26,17 25,14")
    static let closed = outline("M13,27C17,31 25,30.5 29,26")
    static let mouth = Shape("M9,24C15,27 25,27 32,23C31,33 26,37 20,37C14,37 10,32 9,24Z")
    static let teeth = Shape("M15,26C18,27 23,27 26,26L25,30C22,31 18,31 16,30Z")
    /// A sock, seen from the side.
    static let foot = Shape("M-10,-11L10,-11C15,-10 22,-8 25,-2C26,3 23,6 17,6L-6,6C-12,4 -12,-5 -10,-11Z")
    static let toe = Shape("M14,-9.6C20,-8 24,-5 25,-2C26,3 23,6 17,6L12,6C11,0 12,-5 14,-9.6Z")
    static let heel = Shape("M-10.6,-6C-5,-5 -3,0 -4,6L-6,6C-12,4 -12,-1 -10.6,-6Z")
    static let dots = [Point(-2, -7), Point(6, -5), Point(2, 1), Point(9, 2)]
    /// A fox's face, about 24 across.
    static let fox = [(-12.0, -14.0), (-5, -8), (5, -8), (12, -14), (13, 0), (6, 7), (0, 12), (-6, 7), (-13, 0)].map { Point($0.0, $0.1) }
    static let foxCheek = [(-12.6, 0.0), (-6, 0.5), (-1, 7), (0, 12), (-6, 7)].map { Point($0.0, $0.1) }
    static let foxEar = [(-12.0, -14.0), (-7.5, -10), (-12.4, -7.5)].map { Point($0.0, $0.1) }

    private static func lines(_ paths: [String]) -> [[Point]] { paths.map { outline($0) } }
}

/// A patch of cloth: `u` runs across it from -1 to 1, and `v` runs down it from 0 to 1.
private struct Fabric {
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

    /// Key lines down both sides, and across the end.
    func edges(_ mesh: inout Mesh, end: Bool = true) {
        let one = (0...8).map { at(-1, Double($0) / 8) }, other = (0...8).map { at(1, Double($0) / 8) }
        if end { return mesh.stroke(one + [at(-0.5, 1), at(0, 1), at(0.5, 1)] + other.reversed(), .key, 1) }
        mesh.stroke(one, .key, 1)
        mesh.stroke(other, .key, 1)
    }
}

extension Finn {
    /// Bigger than the shapes above, on a body this small.
    static let headSize = 1.05
    /// In tiles: a step with each foot.
    static let strideLength = 0.24
    private static let hips = Point(0, -56)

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
        let sway = walk * (0.12 * sin(swing) + 0.05 * sin(time * 2.3)) + 0.02 * sin(time * 1.3) * (1 - walk)
        let dip = walk * -5 * abs(sin(swing)) + 26 * bounce.value + 1.2 * sin(time * 2.1)
        let ground = Point(x, floor) * Puppet.unitsPerTile
        let hips = Point(7 * sin(swing) * walk - 16 * rising * side, lerp(-56, -19, low) - 24 * rising + dip * (1 - 0.7 * low))
        let bent = lean.value + side * (0.85 * rising + 0.13 * cuddle) + sway + giggle
        func chest(_ p: Point) -> Point { ground + hips + turned(p - Self.hips, bent) }

        func legs() {
            for (i, foot) in [-1.0, 1].enumerated() {
                let phase = (stride + Double(i) * 0.5).truncatingRemainder(dividingBy: 1)
                // Flat on the ground for a little over half of each step, so that no foot ever slides.
                let down = 0.56, on = phase < down
                let along = on ? 0.5 - phase / down : ramp(down, 1, phase) - 0.5
                let up = on ? 0 : sin(.pi * (phase - down) / (1 - down))
                let reach = Self.strideLength * Puppet.unitsPerTile * down
                var ankle = Point(foot * 17, -6)
                ankle.x += walk * (along * reach * side - foot * 3)
                ankle.y -= walk * 15 * up
                let kick = 3 * sin(time * 5 + foot) * low * (0.4 + 0.6 * smile)
                ankle = lerp(ankle, Point(side * 18 + foot * 34, -15 + kick), low)
                let hip = hips + Point(foot * 12, 5)
                let limb = reachLeg(hip, ankle, side: lerp(-side, -foot, low))
                let line = Limb(root: ground + hip, joint: ground + limb.joint, end: ground + limb.end)
                let tip = lerp(side * walk * (up * 18 - (on ? 0 : 6)), foot * -52, low) * degrees
                let flip = low > 0.5 ? foot : turn
                if low > 0.5 { drawLeg(&mesh, line) }
                drawFoot(&mesh, line.end, angle: tip, flip: flip)
                if low <= 0.5 { drawLeg(&mesh, line) }
            }
        }
        if part == .body {
            drawSeat(&mesh, side, chest)
            if low < 0.5 { legs() }
            drawShirt(&mesh, side, chest)
            if low >= 0.5 { legs() }
            // The arm at his back passes under his chin, so that it never hides his face.
            return drawArm(&mesh, -side, chest)
        }

        let head = chest(Point(5 * side, -164)) + Point(0, 10 * bounce.value)
        let tilt = bent * 0.35 + 0.05 * sin(time * 0.9) + side * (0.16 * cuddle - 0.10 * look.y * -0.6) - sway * 0.8
        drawHead(&mesh, head, tilt)
        drawArm(&mesh, side, chest)
    }

    /// The back half of Finn on somebody's shoulders: his body, and the leg on the far side of their neck.
    /// `seat` is where he sits and `ankle` is where that foot is held.
    func drawRidingBehind(_ mesh: inout Mesh, seat: Point, ankle: Point, lean: Double) {
        drawSeat(&mesh, turn < 0 ? -1 : 1, riding(seat, lean))
        drawShirt(&mesh, turn < 0 ? -1 : 1, riding(seat, lean))
        drawRidingLeg(&mesh, seat: seat, ankle: ankle)
    }

    /// The front half, over their head: his other leg, his arms and his head.
    func drawRidingFront(_ mesh: inout Mesh, seat: Point, ankle: Point, lean: Double) {
        let side = turn < 0 ? -1.0 : 1, chest = riding(seat, lean)
        drawRidingLeg(&mesh, seat: seat, ankle: ankle)
        drawArm(&mesh, -side, chest)
        drawArm(&mesh, side, chest)
        drawHead(&mesh, chest(Point(5 * side, -164)) + Point(0, 10 * bounce.value), lean * 0.4 + 0.06 * sin(time * 0.9))
    }

    /// On somebody's back, tied on with a cloth. `seat` is where his hips are.
    /// - Parameters:
    ///   - duck: 1 when he has pulled his head in under the cloth.
    ///   - cloth: 0 while he is being lifted, 1 when he is tied on.
    func drawOnBack(_ mesh: inout Mesh, seat: Point, lean: Double, duck: Double, cloth: Double) {
        let side = turn < 0 ? -1.0 : 1, chest = riding(seat, lean), hides = duck > 0.45
        let nap = sleep * (1 - duck), breath = sin(time * lerp(2.1, 1.3, sleep))
        func leg(_ far: Double) {
            // Round her waist, with the foot hanging down.
            let hip = chest(Point(side * 8, -54)), swing = 0.10 * sin(time * 2.3 + far)
            let ankle = hip + turned(Point(side * lerp(12, 33, cloth), lerp(48, 30, cloth)), swing + 0.4 * bounce.value * side)
            let limb = reach(from: hip, to: ankle, 26, 26, bend: -side), line = Limb(root: hip, joint: limb.joint, end: limb.end)
            drawFoot(&mesh, line.end, angle: side * 0.35 + swing, flip: turn)
            drawLeg(&mesh, line)
        }
        func head() {
            // Asleep, his cheek lies on her shoulder.
            let place = chest(Point(side * (5 + 10 * nap), -164 + 12 * nap + 74 * duck + 0.8 * breath)) + Point(0, 10 * bounce.value)
            drawHead(&mesh, place, lean * 0.4 + side * 0.30 * nap + 0.05 * sin(time * 0.9) * (1 - sleep), size: Self.headSize * (1 - 0.22 * duck))
        }
        if cloth < 0.5 { leg(1.7) }
        drawSeat(&mesh, side, chest)
        drawShirt(&mesh, side, chest)
        if !hides, !isPointing || gazeTurn * side > 0 { drawArm(&mesh, -side, chest) }
        if hides { head() }
        if cloth > 0.05 { drawCarrier(&mesh, side, chest, duck, cloth) }
        leg(0)
        if !hides {
            // He holds on over her shoulder, and what he points at lies past his face.
            let front = gazeTurn < 0 ? -1.0 : 1
            if front != side || !isPointing { drawArm(&mesh, side, chest) }
            head()
        }
    }

    private var isPointing: Bool { arms[.point, default: 0] > 0.3 }

    /// The arm that points goes over everything, so that it can be seen.
    func drawPointingArm(_ mesh: inout Mesh, seat: Point, lean: Double) {
        if isPointing { drawArm(&mesh, gazeTurn < 0 ? -1 : 1, riding(seat, lean)) }
    }

    /// The cloth round his back and under his seat, as babies are carried in the village.
    private func drawCarrier(_ mesh: inout Mesh, _ side: Double, _ chest: @escaping (Point) -> Point, _ duck: Double, _ size: Double) {
        let top = lerp(-60, lerp(-104, -128, duck), size)
        let cloth = Fabric { u, v in
            let round = sin(.pi * (0.16 + 0.70 * v)), half = 24 + (11 + 12 * duck) * round
            return chest(Point(-3 * side + u * half, lerp(top, -40, v) + 9 * (1 - u * u) * (v - (1 - v) * (0.3 + 1.4 * duck))))
        }
        cloth.patch(-1...1, 0...1, down: true, .teal, &mesh)
        for (u, v) in [(-0.5, 0.36), (0.1, 0.30), (0.62, 0.42), (-0.2, 0.62), (0.4, 0.68), (-0.62, 0.72)] {
            mesh.round(ellipse(cloth.at(u, v), 3, 3, detail: 8), .trim, line: 0)
        }
        cloth.patch(-1...1, 0...0.13, down: false, .trim, &mesh)
        cloth.edges(&mesh)
        mesh.stroke((0...4).map { cloth.at(Double($0) / 2 - 1, 0) }, .key, 1)
    }

    /// Where his words come from, on somebody's back.
    func mouthOnBack(seat: Point, lean: Double) -> Point {
        riding(seat, lean)(Point((turn < 0 ? -5 : 5) + gazeTurn * 24, -138))
    }

    private func riding(_ seat: Point, _ lean: Double) -> (Point) -> Point {
        { p in seat + turned(p - Self.hips, lean) }
    }

    private func drawRidingLeg(_ mesh: inout Mesh, seat: Point, ankle: Point) {
        let side = turn < 0 ? -1.0 : 1, hip = seat + Point(side * 5, 8)
        // Down behind the ear, then forward onto the chest.
        let half = max(26, length(ankle - hip) * 0.54)
        let limb = reach(from: hip, to: ankle, half, half, bend: side)
        let line = Limb(root: hip, joint: limb.joint, end: limb.end)
        let kick = 0.25 + 0.12 * sin(time * 3.1 + ankle.x)
        drawFoot(&mesh, line.end, angle: side * kick, flip: turn)
        drawLeg(&mesh, line)
    }

    private var plopLaugh: Double { arms[.clap, default: 0] * 0.05 * sin(time * 15) * sit }

    private func reachLeg(_ hip: Point, _ ankle: Point, side: Double) -> (joint: Point, end: Point) {
        reach(from: hip, to: ankle, 26, 26, bend: side)
    }

    // MARK: Parts

    /// The seat of the trousers, roomy enough for a nappy.
    private func drawSeat(_ mesh: inout Mesh, _ side: Double, _ chest: (Point) -> Point) {
        mesh.round(ellipse(Point(-2 * side, -56), 27, 18, detail: 20).map(chest), .sage)
    }

    private func drawShirt(_ mesh: inout Mesh, _ side: Double, _ chest: @escaping (Point) -> Point) {
        let breath = 0.6 * sin(time * 2.1)
        let cloth = Fabric { u, v in
            // Narrow shoulders on a long back, and a round tummy that goes first.
            let belly = pow(sin(.pi * pow(v, 1.25) * 0.86), 1.4), front = max(0, u * side)
            let sag = 4 * (1 - u * u) * v
            return chest(Point(u * (19 + 7 * belly + breath * v) + side * (9 * front * belly), lerp(-124, -64, v) + sag))
        }
        cloth.patch(-1...1, 0...1, down: true, .caramel, &mesh)
        cloth.patch(-1...1, 0.90...1, down: false, .caramel2, &mesh)
        cloth.edges(&mesh)
        cloth.patch(-0.72...0.72, 0...0.07, down: false, .caramel2, &mesh)
        mesh.stroke((0...6).map { cloth.at(side * (0.25 + 0.05 * Double($0)), 0.50 + 0.04 * sin(Double($0) * 0.5)) }, .caramel2, 0.6)
    }

    private func drawLeg(_ mesh: inout Mesh, _ limb: Limb) {
        // Soft and chubby, with the knee low and the cuff loose.
        let leg = limb.cloth(to: 1.92, cap: true, point: 0.06, width: Limb.width(31, 29, 24, swell: 0.05))
        mesh.limb(leg, .sage, creased: true)
        drawFox(&mesh, at: limb.at(0.92), angle: atan2(limb.end.y - limb.root.y, limb.end.x - limb.root.x) - .pi / 2)
        mesh.limb(limb.cloth(from: 1.72, to: 1.94, width: { _ in 26 }), .sage2, line: 0.5)
    }

    /// A fox's face, printed on the cloth.
    private func drawFox(_ mesh: inout Mesh, at place: Point, angle: Double) {
        func put(_ points: [Point], _ ink: Ink, flip: Double = 1) {
            mesh.round(points.map { place + turned(Point($0.x * flip, $0.y), angle) }, ink, line: 0)
        }
        put(FinnArt.fox, .ginger2)
        for flip in [-1.0, 1] {
            put(FinnArt.foxCheek, .cream, flip: flip)
            put(FinnArt.foxEar, .dark, flip: flip)
            put(ellipse(Point(5, 0.5), 1.8, 2.1, detail: 6), .dark, flip: flip)
        }
        put(ellipse(Point(0, 10.6), 2.4, 1.9, detail: 6), .dark)
    }

    /// A sock, with another colour at the toes and the heel.
    private func drawFoot(_ mesh: inout Mesh, _ ankle: Point, angle: Double, flip: Double) {
        let across = (flip < 0 ? -1.0 : 1) * max(0.4, abs(flip))
        func move(_ p: Point) -> Point { ankle + turned(Point(p.x * across, p.y), angle) }
        mesh.fill(FinnArt.foot, .coat, by: move)
        mesh.fill(FinnArt.toe, .mustard, line: 0, by: move)
        mesh.fill(FinnArt.heel, .mustard, line: 0, by: move)
        for dot in FinnArt.dots { mesh.round(ellipse(dot, 1.5, 1.5, detail: 6).map(move), .opal, line: 0) }
    }

    /// Where each hand wants to be. `turn` carries him round smoothly, so that no hand changes sides in one frame.
    func handGoal(_ which: Double) -> Point {
        let front = (1 + which * turn) / 2, swing = 2 * .pi * stride
        func goal(_ arms: Arms) -> Point {
            switch arms {
            case .rest: Point(which * 35 + 2 * sin(time * 1.1 + which), -76)
            // Both hands up to keep his balance, as new walkers do.
            case .balance: Point(which * 60, -120 - 8 * which * sin(swing) - 3 * sin(time * 5 + which))
            case .reach: Point(turn * (50 + 8 * front), -126 + 18 * front + 4 * sin(swing + which * 1.5))
            case .up: Point(which * 53 + turn * 6, -146 + 5 * sin(time * 6.5 + which * 0.6))
            case .wave: lerp(Point(which * 35, -78), Point(which * 54, -138) + turned(Point(0, -9), 0.9 * sin(time * 6.5)), front)
            case .clap: Point(turn * 16 + which * (11 - 8 * cos(time * 11)), -92)
            case .hug: Point(turn * (56 - 5 * front), -130 + 14 * front + 2 * sin(time * 3))
            // On somebody's shoulders, with both hands on their hair.
            case .hold: Point(turn * (32 + 11 * front), -108 + 2 * sin(time * 2 + which))
            case .floor: Point(which * 20 + turn * 46, -78)
            // One arm straight out with a finger at the end. The other hand holds on.
            case .point:
                lerp(Point(turn * 36, -108), Point(which * 18, -113) + pointWay * (44 + 3 * sin(time * 7)), (1 + which * gazeTurn) / 2)
            case .pat: which < 0 ? Point(-64, -96 + 8 * sin(time * 8)) : Point(26, -78)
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
            case .point: Point(gazeTurn, 0)
            }
        }.x
    }

    private func handShape(_ which: Double) -> Hand {
        var shape = Hand.relaxed, total = arms[.rest, default: 0]
        let shapes: [(Arms, Hand)] = [
            (.balance, .open), (.reach, .open), (.up, .open), (.wave, .open), (.clap, .flat), (.hug, .flat), (.floor, .flat), (.pat, .flat), (.hold, .grip), (.point, which * gazeTurn > 0 ? .point : .grip)]
        for (arm, hand) in shapes {
            let weight = arms[arm, default: 0]
            total += weight
            if total > 1e-6 { shape = shape.mixed(hand, weight / total) }
        }
        return shape
    }

    /// Shoulder, elbow and hand, before he leans.
    func armLimb(_ i: Int) -> Joints.Limb {
        let which = i == 0 ? -1.0 : 1, shoulder = Point(which * 18, -113)
        let r = reach(from: shoulder, to: hands[i].place, 23, 23, bend: elbows[i])
        return .init(root: shoulder, middle: r.joint, end: r.end)
    }

    private func drawArm(_ mesh: inout Mesh, _ which: Double, _ chest: @escaping (Point) -> Point) {
        let limb = armLimb(which < 0 ? 0 : 1)
        let arm = Limb(root: chest(limb.root), joint: chest(limb.middle), end: chest(limb.end))
        handShape(which).draw(&mesh, at: arm.end + arm.way * 3, way: arm.way, side: which, size: 0.72, chubby: true, .fair)
        // A short sleeve over a long one, on a chubby arm.
        mesh.limb(arm.cloth(from: 0.5, to: 1.9, point: 0.06, width: Limb.width(22, 21.5, 17)), .cream, creased: true)
        mesh.limb(arm.cloth(from: 1.72, to: 1.95, width: { _ in 18.5 }), .fawn, line: 0.7)
        mesh.limb(arm.cloth(to: 0.72, cap: true, width: { lerp(25, 28, $0) }), .caramel)
        mesh.limb(arm.cloth(from: 0.58, to: 0.74, width: { _ in 28 }), .caramel2, line: 0.7)
    }

    private func drawHead(_ mesh: inout Mesh, _ centre: Point, _ tilt: Double, size: Double = Finn.headSize) {
        // A quick turn of the head keeps some width, so it never looks like a card.
        let across = (gazeTurn < 0 ? -1.0 : 1) * max(0.56, abs(gazeTurn))
        func move(_ p: Point) -> Point { centre + turned(Point(p.x * across, p.y), tilt) * size }
        func features(_ p: Point) -> Point { move(p + 3.5 * look) }

        // Outlines first, so that the locks of each bunch join. They bounce a moment after the head.
        func locks(_ lines: [[Point]], width: Double, from root: Point, loose: Double, long: Double) {
            let edges = lines.enumerated().map { i, line in
                let bent = line.map { p -> Point in
                    let q = p - root, late = clamp(length(q) / long)
                    return move(root + turned(q, loose * late * late + 0.05 * late * sin(time * 1.8 + Double(i) * 1.9)))
                }
                return ribbon(bent, width: { width * (1 - pow($0, 2.2)) })
            }
            for edge in edges { mesh.stroke(edge, .key, 1.2, closed: true) }
            for edge in edges {
                mesh.band(edge, .ginger, line: 0)
                let half = edge.count / 2
                mesh.stroke((1..<(half - 1)).map { lerp(edge[$0], edge[edge.count - 1 - $0], 0.38) }, .ginger2, 0.7)
            }
        }
        mesh.fill(FinnArt.nape, .ginger, line: 0.75, by: move)
        locks(FinnArt.curls, width: 12, from: Point(-30, -4), loose: curls.value * 0.22, long: 50)
        mesh.fill(FinnArt.face, .fair, by: move)
        for x in [-6.0, 37] { mesh.round(ellipse(Point(x, 21), x < 0 ? 10 : 7, 7.5, detail: 16).map(features), .blush, line: 0) }

        let closed = blinkIn < 0 || cuddle > 0.6
        for x in [3.0, 32] {
            func eye(_ p: Point) -> Point { features(Point(x, 5) + p) }
            if closed {
                mesh.stroke((0...8).map { let a = (200 + 17.5 * Double($0)) * degrees; return eye(Point(8 * cos(a), 5.5 * sin(a) + 3)) }, .key, 1)
            } else {
                let gaze = Point(1.6 * look.x, 1.2 * look.y), narrow = x > 20 ? 0.88 : 1
                mesh.round(ellipse(.zero, 8.8 * narrow, 9, detail: 16).map(eye), .white, line: 0)
                mesh.round(ellipse(gaze, 7 * narrow, 8, detail: 14).map(eye), .bear2, line: 0)
                mesh.round(ellipse(gaze, 5 * narrow, 6, detail: 12).map(eye), .dark, line: 0)
                mesh.round(ellipse(gaze + Point(1.8, -3), 2.2, 2.4, detail: 8).map(eye), .white, line: 0)
                mesh.stroke((0...8).map { let a = (200 + 17.5 * Double($0)) * degrees; return eye(Point(9.2 * narrow * cos(a), 9.4 * sin(a))) }, .key, 0.9)
            }
            mesh.stroke(FinnArt.brow.map { eye($0 - Point(0, 1.5 * smile)) }, .ginger2, 0.7)
        }
        // A button of a nose.
        mesh.stroke(FinnArt.nose.map(features), .skin2, 1)
        let open = ramp(0.45, 1, smile) * (1 - cuddle)
        if open > 0.1 {
            func lips(_ p: Point) -> Point { features(Point(p.x, 24 + (p.y - 24) * open)) }
            mesh.fill(FinnArt.mouth, .lip, line: 0.7, by: lips)
            mesh.fill(FinnArt.teeth, .white, line: 0, by: lips)
        } else {
            mesh.stroke(FinnArt.closed.map(features), .lip, 0.9)
        }

        locks(FinnArt.tuft, width: 8, from: Point(16, -42), loose: -curls.value * 0.16, long: 30)
        mesh.fill(FinnArt.crown, .ginger, line: 0.75, by: move)
        for line in FinnArt.light { mesh.stroke(line.map(move), .ginger2, 0.7) }
        for line in FinnArt.dark { mesh.stroke(line.map(move), .rib, 0.6) }
        mesh.round(ellipse(Point(-27, 13), 8.5, 11.5, detail: 16).map(move), .fair, line: 0.8)
        mesh.stroke([Point(-24, 7), Point(-29, 8), Point(-30, 14), Point(-26, 18)].map(move), .skin2, 0.7)
    }

    /// The bear stays in the nursery when Finn comes along.
    func drawBear(alone mesh: inout Mesh) {
        mesh.clear()
        drawBear(&mesh)
    }

    /// A brown bear nearly half his height, always sitting where he left it.
    func drawBear(_ mesh: inout Mesh) {
        let seat = Point(home - 0.29, floor) * Puppet.unitsPerTile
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
