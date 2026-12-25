import Foundation
import GameCore

/// The miner's companion, tall and bearded with round glasses, who carries Finn on their shoulders.
/// For the scene after the ending. Move them by changing `position`: they walk in step with it, so their feet never slide.
/// Call `update` once for each drawn frame, then `draw`.
public struct Companion: Sendable {
    /// Where a foot came down since the last update, in tiles, for footstep sounds.
    public private(set) var footfalls: [SIMD2<Double>] = []

    /// Sits down, with the seat at `position` and the lower legs hanging below it. Finn stays on the shoulders.
    public var sits = false

    private var sit: Double?
    private var time = 0.0
    private var place: Point?
    private var facing: Double
    private var turn: Double
    private var stride = 0.0
    private var walk = 0.0
    private var pace = 0.0
    private var waving = 0.0
    private var waveLeft = 0.0
    private var look = Point.zero
    private var blinkIn = 1.6
    private var lean = Spring(hertz: 1.6, damping: 0.4)
    private var sink = Spring(hertz: 3.4, damping: 0.4)
    private var tails = Spring(hertz: 2.3, damping: 0.25)
    private var finn: Finn

    private static let seatDrop = 180.0
    /// One stride is a step with each foot.
    private static let strideLength = 0.84

    /// - Parameter facing: 1 for right and -1 for left.
    public init(facing: Double = 1) {
        self.facing = facing < 0 ? -1 : 1
        turn = self.facing
        finn = Finn(at: Vec2(0, 0))
    }

    /// Both of them wave for a moment.
    public mutating func wave() { waveLeft = 2.2 }

    /// - Parameters:
    ///   - position: the middle of the ground under their feet, in tiles.
    ///   - friend: whom to look at. They turn to them when they stand still.
    public mutating func update(_ dt: Double, position: Vec2, friend: Vec2? = nil) {
        footfalls.removeAll(keepingCapacity: true)
        let dt = min(dt, 0.1), end = Point(position.x, position.y), start = place ?? end
        guard dt > 0 else { return }
        let speed = (end.x - start.x) / dt, count = max(1, Int((dt * 240).rounded()))
        for i in 1...count {
            place = lerp(start, end, Double(i) / Double(count))
            step(dt / Double(count), speed, friend)
        }
    }

    private mutating func step(_ dt: Double, _ speed: Double, _ friend: Vec2?) {
        time += dt
        let here = place ?? .zero, moving = abs(speed) > 0.05 && !sits
        let goal = sits ? 1.0 : 0
        sit = sit.map { $0 + (goal - $0) * share(7, dt) } ?? goal
        if moving { facing = speed < 0 ? -1 : 1 } else if let friend, abs(friend.x - here.x) > 0.1 { facing = friend.x < here.x ? -1 : 1 }
        turn += clamp(facing - turn, -dt / 0.15, dt / 0.15)
        let faster = speed - pace
        pace += faster * share(9, dt)
        walk += ((moving ? 1 : 0) - walk) * share(9, dt)
        var jolt = 0.0
        if moving {
            let before = stride
            stride += abs(speed) / Self.strideLength * dt
            if (before * 2).rounded(.down) != (stride * 2).rounded(.down) {
                footfalls.append(SIMD2(here.x + facing * Self.strideLength * 0.28, here.y))
                jolt = 0.35 + 0.2 * min(abs(speed), 3)
                sink.velocity += 30
                tails.velocity += 1.4
            }
        }
        lean.step(toward: clamp(faster * 0.05, -0.1, 0.1) + pace * 0.02, dt)
        sink.step(dt)
        tails.step(toward: -pace * facing * 0.10, dt)

        waveLeft = max(0, waveLeft - dt)
        waving += ((waveLeft > 0 ? 1 : 0) - waving) * share(8, dt)
        // Now and then they glance up at Finn.
        let glance = !moving && sin(time * 0.47) > 0.8
        look += (Point(glance ? 0 : 1, glance ? -1 : friend == nil ? 0 : 0.35) - look) * share(4, dt)
        blinkIn -= dt
        if blinkIn < -0.14 { blinkIn = 1.6 + 3 * (sin(time * 83.1) + 1) / 2 }
        finn.ride(dt, facing: turn, looking: Point(1, friend == nil ? 0.1 : 0.7), jolt: jolt, waving: waveLeft > 0, walking: moving)
    }
}

// MARK: Drawing

private enum CompanionArt {
    static let hips = Point(0, -204)
    static let neck = Point(8, -362)
    private static let origin = Point(226, 166), scale = 0.65
    private static func head(_ path: String) -> Shape { Shape(path, origin: origin, scale: scale) }
    private static func line(_ path: String) -> [Point] { outline(path, origin: origin, scale: scale) }
    static func onHead(_ x: Double, _ y: Double) -> Point { (Point(x, y) - origin) * scale }

    static let coat = Shape(
        "M-16,-366C-38,-360 -48,-336 -46,-302C-44,-274 -40,-254 -42,-228C-44,-208 -46,-190 -47,-168C-16,-160 18,-160 47,-169"
            + "C46,-200 42,-232 41,-258C45,-288 49,-316 43,-340C38,-356 28,-364 18,-366Z")
    static let hem = Shape("M-46.5,-177C-16,-169 18,-169 46.7,-178L47,-169C18,-160 -16,-160 -47,-168Z")
    static let collar = Shape("M4,-366C14,-344 22,-310 18,-262L29,-261C35,-300 31,-342 18,-367Z")
    static let edge = Shape("M18,-240C22,-214 25,-190 26,-164L36,-166C35,-192 32,-218 28,-240Z")
    static let shirt = Shape("M4,-366C10,-352 15,-338 18,-322C24,-336 22,-354 18,-367Z")
    static let sash = Shape("M-42,-258C-14,-252 14,-252 42,-259L43,-236C14,-229 -14,-229 -42,-235Z")
    static let throat = Shape("M-34,-396C-30,-384 -25,-372 -24,-361C-8,-350 12,-352 20,-362L18,-390Z")

    static let face = head(
        "M204,104C202,70 226,50 250,51C270,54 277,82 278,106C283,113 289,119 287,125C286,129 280,128 279,133"
            + "C281,144 280,154 276,164C270,178 244,180 230,172C212,160 204,138 204,112Z")
    static let hair = head(
        "M277,72C280,58 270,44 256,40C240,30 214,28 194,38C172,48 163,74 165,102C166,112 169,122 176,130C184,134 194,132 201,126"
            + "C205,126 205,112 211,100C218,94 221,84 224,72C240,62 262,62 277,72Z")
    static let tufts = [
        "M262,44C254,42 246,46 242,54", "M244,37C234,36 226,42 222,52", "M222,35C210,38 204,46 202,58", "M200,42C190,48 184,58 184,72",
        "M184,58C177,68 174,80 175,94", "M177,104C177,112 179,118 183,124",
    ].map(line)
    /// Beard and moustache, trimmed close.
    static let beard = head(
        "M203,122C208,138 218,146 228,144C238,142 246,132 256,130C264,128 273,129 279,133C282,144 281,156 277,166"
            + "C271,182 243,184 229,176C212,165 203,146 203,122Z")
    static let bristles = ["M214,146L219,155", "M225,154L230,163", "M238,162L242,170", "M252,165L254,172", "M266,163L266,170", "M221,163L227,169"].map(line)
    static let ear = ellipse(onHead(203, 118), 6.5, 9.5, detail: 16)
    static let fold = line("M206,112C200,111 199,118 203,124")
    static let mouth = head("M247,142C257,147 268,146 277,141C277,152 270,158 262,157C254,156 249,150 247,142Z")
    static let teeth = head("M250,144.5C258,148 268,147.5 275.5,144C274,150 269,152 263,152C257,151.5 253,149 250,144.5Z")
    static let eye = onHead(258, 111)
    static let lens = ellipse(onHead(256, 112), 11.5, 11, detail: 24)
    static let farLens = ellipse(onHead(284, 110), 4, 10, detail: 18)
    static let bridge = line("M273.5,108C276,105 278,105 279,107")
    static let temple = line("M239,108L206,111")
    static let brow = line("M240,90C248,84 262,85 271,90")
    static let shut = line("M247,111C252,117 263,117 268,111")
}

extension Companion {
    /// Replaces the mesh with the current pose of both of them, in the same tile coordinates as the game.
    public func draw(into mesh: inout Mesh) {
        mesh.clear()
        typealias Art = CompanionArt
        let side = turn < 0 ? -1.0 : 1, across = side * max(0.4, abs(turn))
        let ground = (place ?? .zero) * Puppet.unitsPerTile, swing = 2 * .pi * stride
        let breath = sin(time * 1.9)
        let sway = 0.012 * sin(time * 0.8) * (1 - walk)
        let drop = walk * 6 * cos(swing * 2) + sink.value * 0.5 + 3 * walk + Self.seatDrop * (sit ?? 0)
        let bent = lean.value * side + sway
        func body(_ p: Point) -> Point {
            let q = turned(p - Art.hips, bent) + Art.hips
            return ground + Point(q.x * across, q.y + drop - (p.y < -300 ? 1.2 * breath : 0))
        }
        let nod = -0.10 * max(0, -look.y) + 0.05 * max(0, look.y) + 0.015 * sin(time * 1.1) - bent * 0.4
        func head(_ p: Point) -> Point { body(Art.neck + turned(p, nod)) }

        // Finn sits up behind the head with a leg on each side of the neck, a little late to every step.
        let seat = body(Point(-37, -424)) + Point(0, 14 * finn.bounce.value)
        let nearAnkle = body(Point(5, -322)), farAnkle = body(Point(43, -314))
        let finnLean = bent + side * 0.05 + 0.05 * sin(time * 1.3)

        drawLeg(&mesh, 0.5, .trousers2, .boot2, ground, across, drop)
        drawLeg(&mesh, 0, .wood2, .boot, ground, across, drop)

        mesh.fill(Art.coat, .pine, by: body)
        mesh.fill(Art.shirt, .trim, line: 0, by: body)
        mesh.fill(Art.hem, .trim, line: 0.7, by: body)
        mesh.fill(Art.edge, .trim, line: 0.6, by: body)
        mesh.fill(Art.collar, .trim, line: 0.8, by: body)
        for (root, long) in [(-30.0, 52.0), (-24, 42)] {
            let tail = (0...6).map { i -> Point in
                let t = Double(i) / 6
                return body(Point(root + (tails.value * 34 + 2 * sin(time * 1.7 - t * 2)) * t * t, -240 + long * t))
            }
            mesh.band(ribbon(tail, width: { lerp(8, 12, $0) }), .straw, line: 0.8)
        }
        mesh.fill(Art.sash, .straw, by: body)

        finn.drawRidingBehind(&mesh, seat: seat, ankle: farAnkle, lean: finnLean)
        // The hands hold his feet, and the arm in front goes up to wave, clear of the face.
        let hello = Point(98, -374) + turned(Point(0, -30), 0.45 * sin(time * 7.5))
        drawArm(&mesh, from: Point(26, -336), to: lerp(Point(47, -319), hello, waving), size: lerp(0.66, 1, waving), bend: 1, Hand.grip.mixed(.open, waving), .pine2, .skin2, body)
        mesh.fill(Art.throat, .skin2, line: 0.8, by: body)
        drawHead(&mesh, head)
        finn.drawRidingFront(&mesh, seat: seat, ankle: nearAnkle, lean: finnLean)

        drawArm(&mesh, from: Point(-22, -334), to: Point(8, -318), size: 0.92, bend: 1, .grip, .pine, .skin, body)
    }

    private func drawLeg(
        _ mesh: inout Mesh, _ offset: Double, _ cloth: Ink, _ leather: Ink, _ ground: Point, _ across: Double, _ drop: Double
    ) {
        let phase = (stride + offset).truncatingRemainder(dividingBy: 1), down = 0.58, on = phase < down
        let reachOver = Self.strideLength * Puppet.unitsPerTile * down
        let along = on ? 0.5 - phase / down : ramp(down, 1, phase) - 0.5
        let up = on ? 0 : sin(.pi * (phase - down) / (1 - down))
        let near = offset == 0
        var ankle = lerp(Point((near ? -13 : 15) * across, -24), Point(along * reachOver * turn, -24 - 30 * up), walk)
        let hip = Point((near ? -8 : 10) * across, -200 + drop)
        // Seated, the lower legs hang from the edge and swing a little.
        let low = sit ?? 0, sway = 0.09 * sin(time * 1.4 + (near ? 0 : 2.1))
        ankle = lerp(ankle, Point((near ? 84 : 98) * across + 84 * sin(sway) * across, 74 * cos(sway)), low)
        // Rolls from heel to toe.
        let toe = on ? 26 * pow(clamp((phase / down - 0.72) / 0.28), 2) - 16 * pow(clamp(1 - phase / down * 6), 2) : lerp(26, -16, ramp(down, 1, phase))
        let angle = turn * walk * toe * degrees
        ankle.y -= walk * max(0, toe) * 0.55
        // The knee swings across as they turn round.
        let limb = reach(from: hip, to: ankle, 94, 90, bend: -1), mirrored = reach(from: hip, to: ankle, 94, 90, bend: 1)
        let knee = lerp(mirrored.joint, limb.joint, (turn + 1) / 2)
        let line = bend(ground + hip, ground + knee, ground + limb.end, fullness: 0.82, detail: 20)
        let bare = low > 0.5
        if !bare { mesh.band(ribbon(line, width: { lerp(52, 33, ramp(-0.1, 0.55, $0)) }), cloth) }
        let shaft = ribbon(Array(line.suffix(9)), width: { lerp(37, 31, $0) }), end = line[line.count - 1]
        func foot(_ p: Point) -> Point { end + turned(Point(p.x * across * 1.1, p.y), angle) }
        if bare {
            drawBareLeg(&mesh, line, width: 1.15, skin: near ? .skin : .skin2, by: foot)
            mesh.band(ribbon(Array(line[...13]), width: { lerp(52, 35, ramp(-0.1, 0.55, $0 * 0.65)) }), cloth)
            mesh.band(ribbon(Array(line[12...14]), width: { _ in 42 }), cloth, line: 0.9)
            return
        }
        mesh.stroke(shaft, .key, 1.8, closed: true)
        mesh.stroke(MinerArt.foot.points.map(foot), .key, 1.8, closed: true)
        mesh.band(shaft, leather, line: 0)
        mesh.fill(MinerArt.foot, leather, line: 0, by: foot)
        mesh.stroke(MinerArt.soleLine.map(foot), .key, 0.6)
    }

    private func drawArm(_ mesh: inout Mesh, from shoulder: Point, to hand: Point, size: Double, bend way: Double, _ shape: Hand, _ sleeve: Ink, _ skin: Ink, _ body: (Point) -> Point) {
        let limb = reach(from: shoulder, to: hand, 58 * size, 54 * size, bend: way)
        let line = bend(shoulder, limb.joint, limb.end, fullness: 0.7, detail: 18).map(body)
        mesh.band(ribbon(Array(line[9...]), width: { lerp(20, 15, $0) }), skin, line: 0.9)
        let cloth = Array(line[..<15])
        mesh.band(ribbon(cloth, width: { lerp(32, 36, $0) * (0.5 + 0.5 * clamp($0 / 0.16).squareRoot()) }), sleeve)
        mesh.band(ribbon(Array(cloth.suffix(3)), width: { _ in 36 }), .trim, line: 0.7)
        let end = line[line.count - 1], along = end - line[line.count - 4]
        shape.draw(&mesh, at: end, way: along / max(length(along), 1e-6), side: turn < 0 ? -1 : 1, size: 1.2, skin)
    }

    private func drawHead(_ mesh: inout Mesh, _ head: (Point) -> Point) {
        typealias Art = CompanionArt
        mesh.fill(Art.face, .skin, by: head)
        mesh.fill(Art.beard, .bear, line: 0.7, by: head)
        for line in Art.bristles { mesh.stroke(line.map(head), .bear2, 0.6) }
        mesh.fill(Art.mouth, .lip, line: 0.5, by: head)
        mesh.fill(Art.teeth, .white, line: 0, by: head)
        if blinkIn < 0 {
            mesh.stroke(Art.shut.map(head), .key, 1.2)
        } else {
            func eye(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double) -> [Point] { ellipse(Art.eye + Point(x, y), rx, ry, detail: 14).map(head) }
            let gaze = Point(1.2 * look.x, 1.6 * look.y)
            mesh.round(eye(0, 0, 6.6, 4.8), .white, line: 0)
            mesh.round(eye(gaze.x, gaze.y, 4.2, 4.6), .boot2, line: 0)
            mesh.round(eye(gaze.x, gaze.y, 2.6, 3), .hair, line: 0)
            mesh.round(eye(gaze.x + 1.3, gaze.y - 1.6, 1.2, 1.3), .white, line: 0)
            mesh.stroke([Point(-7, -1.5), Point(-3, -5), Point(3, -5.2), Point(7, -2.5)].map { head(Art.eye + $0) }, .key, 0.8)
        }
        mesh.stroke(Art.brow.map(head), .bear2, 1.5)
        mesh.fill(Art.hair, .bear2, by: head)
        for line in Art.tufts { mesh.stroke(line.map(head), .bear, 0.6) }
        mesh.stroke(Art.temple.map(head), .key, 1.1)
        mesh.round(Art.ear.map(head), .skin, line: 0.8)
        mesh.stroke(Art.fold.map(head), .skin2, 0.7)
        mesh.stroke(Art.farLens.map(head), .key, 1.1, closed: true)
        mesh.stroke(Art.lens.map(head), .key, 1.25, closed: true)
        mesh.stroke(Art.bridge.map(head), .key, 1.2)
    }
}
