import Foundation
import GameCore

/// The grapple line, swimming, the diving helmet and the mirror lamp.
extension Miner {
    /// The hook, on its way out, holding, or coming back.
    struct Hook {
        /// Where it holds. When it misses, the way it was thrown, as a direction.
        var goal = Point.zero
        /// 0 in the hand and 1 at the goal.
        var out = 0.0
        var isHeld = false
        /// Seconds since it was thrown.
        var age = 9.0
        var missed = false

        static let throwTime = 0.46
        var isShown: Bool { missed ? age < Self.throwTime : out > 0.02 }
    }

    struct Bubble {
        var point: Point, size: Double, age: Double, sway: Double
        static let life = 1.5
    }

    // MARK: Grapple line

    static func aim(_ input: Input, facing: Double) -> Point {
        let stick = Point(input.move.x, input.move.y)
        return length(stick) > 0.35 ? stick / length(stick) : Point(facing * 0.5, -0.866)
    }

    mutating func updateHook(_ player: Player, _ dt: Double) {
        hook.age += dt
        hook.isHeld = player.line != nil
        if let end = player.line?.end {
            hook.goal = Point(end.x, end.y) * Puppet.unitsPerTile
            hook.missed = false
        }
        hook.out += clamp((hook.isHeld ? 1 : 0) - hook.out, -dt / 0.12, dt / 0.06)
        let forward = speed.x * facing
        dangle.step(toward: weights.line * (clamp(forward * 0.075, -0.6, 0.6) + 0.06 * sin(time * 1.9)), dt)
    }

    /// Where the line leaves the body. While both hands are on the pickaxe it is tied to the sash.
    private var lineStart: Point { lerp(place(joints.nearArm.end), placeBody(Point(18, -250)), ramp(0.3, 0.8, pickOut)) }
    var hookPoint: Point {
        guard hook.missed else { return lerp(lineStart, hook.goal, hook.out) }
        let s = clamp(hook.age / Hook.throwTime)
        return lineStart + hook.goal * (720 * sin(.pi * pow(s, 0.65))) + Point(0, 190 * sin(.pi * s) * s)
    }

    /// Hands, legs and lantern while she hangs. The body lines up with the line and the legs trail.
    func hanging() -> Pose {
        let gap = hook.goal - origin
        let toward = clamp(atan2(gap.x * turn, max(-gap.y - 236, 40)), -1.2, 1.2)
        let tilt = clamp(toward * 0.55, -0.55, 0.62)
        let rising = ramp(2, 8, -speed.y)
        // Straight under the hook she hangs a little behind it, so that her arm is not hidden by her head.
        let under = 48 * max(0, 1 - abs(toward) * 1.6)
        var out = Pose(hips: Point(-sin(tilt) * 92 - under, -6), lean: tilt + 0.004 * under, bend: -0.05 - 0.05 * rising, head: -0.20 - tilt * 0.4)
        let legs = tilt * 0.8 + dangle.value
        let kick = 0.07 * sin(time * 2.3) * (1 - rising)
        out.near = Self.hangingFoot(out.hips, legs - 0.20 * (1 - rising) + kick, lerp(174, 186, rising), lerp(26, 52, rising))
        out.far = Self.hangingFoot(out.hips, legs + lerp(0.22, 0.10, rising) - kick, lerp(150, 172, rising), 58)
        out.hand = reaching(from: out, toward: gap)
        out.lampHand = Point(out.hips.x * 0.5 + 60, -246 + 10 * rising)
        return out
    }

    /// The ball of a foot at the end of a leg that swings freely. Positive angles trail behind.
    static func hangingFoot(_ hips: Point, _ angle: Double, _ length: Double, _ toes: Double) -> Pose.Foot {
        let ankle = Point(hips.x - sin(angle) * length, MinerArt.hips + hips.y + cos(angle) * length)
        let turn = toes * degrees + max(angle, -0.3) * 0.8
        let ball = ankle + turned(Point(MinerArt.ballOfFoot, MinerArt.sole), turn)
        return .init(ball.x, ball.y, turn / degrees)
    }

    /// Where the near hand goes when that arm points straight at something. `gap` is measured from the feet, in the world.
    private func reaching(from pose: Pose, toward gap: Point) -> Point {
        let hips = Point(pose.hips.x, MinerArt.hips + pose.hips.y)
        let waist = hips + turned(Point(0, MinerArt.waist - MinerArt.hips), pose.lean)
        let shoulder = waist + turned(Point(-2, -67), pose.lean + pose.bend)
        let way = Point(gap.x * turn, gap.y) - shoulder
        return shoulder + way / max(length(way), 1) * 122 - Point(pose.hips.x * 0.5, pose.hips.y * 0.6)
    }

    /// The arm goes out after the hook when a throw catches nothing.
    func throwing(over pose: Pose) -> Pose {
        guard hook.missed, hook.age < Hook.throwTime else { return pose }
        let k = ramp(0, 0.05, hook.age) * (1 - ramp(0.26, Hook.throwTime, hook.age))
        var out = pose
        out.hand = lerp(pose.hand, reaching(from: pose, toward: Point(0, -320) + hook.goal * 400), k)
        out.bend += 0.06 * k
        out.head -= 0.12 * k
        return out
    }

    func drawLine(_ mesh: inout Mesh) {
        guard hook.isShown else { return }
        let start = lineStart, end = hookPoint, gap = end - start, far = length(gap)
        guard far > 4 else { return }
        let way = gap / far, across = Point(-way.y, way.x)
        // It snakes as it flies, then hangs a little slack.
        let snake = hook.missed ? 26 * (1 - ramp(0.1, 0.4, hook.age)) + 10 : 24 * exp(-hook.age * 9)
        let slack = min(far * 0.05, 16) + (hook.isHeld ? 0 : 20)
        let line = (0...20).map { i -> Point in
            let t = Double(i) / 20, belly = sin(.pi * t)
            return start + gap * t + across * (snake * belly * sin(t * 15 - hook.age * 40)) + Point(0, slack * belly)
        }
        mesh.band(ribbon(line, width: { _ in 5.5 }), .straw, line: 0.8)
        // The spare end hangs from her hand.
        let sway = dangle.value * -30 * side + 4 * sin(time * 3)
        let spare = [start, start + Point(sway * 0.4 - 5 * side, 26), start + Point(sway - 2 * side, 58)]
        mesh.band(ribbon(smooth(spare, detail: 5), width: { 5 * (1 - 0.3 * $0) }), .straw, line: 0.7)

        let tip = line[20] - line[18], angle = atan2(tip.y, tip.x)
        func move(_ p: Point) -> Point { end + turned(p, angle) }
        for prong in MinerArt.prongs { mesh.band(ribbon(prong, width: { 8 * (1 - 0.75 * $0 * $0) }).map(move), .steel, line: 0.9) }
        mesh.round(ellipse(Point(-17, 0), 6, 5, detail: 12).map(move), .wood2, line: 0.8)
    }

    // MARK: Swimming

    /// `swimAngle` is measured from straight down, forward and up.
    private func swimHand(_ pose: Pose, _ angle: Double, _ far: Double) -> Point {
        let hips = Point(pose.hips.x, MinerArt.hips + pose.hips.y)
        let waist = hips + turned(Point(0, MinerArt.waist - MinerArt.hips), pose.lean)
        let chest = pose.lean + pose.bend
        return waist + turned(Point(0, -67) + Point(sin(angle), cos(angle)) * far, chest) - Point(pose.hips.x * 0.5, pose.hips.y * 0.6)
    }

    /// Treads water at rest, levels out as she moves along, and pulls with her arm at each stroke.
    func swimming() -> Pose {
        let along = ramp(0.8, 4, abs(speed.x)), sinking = ramp(1, 3.2, speed.y), rising = ramp(1, 5, -speed.y)
        let s = sinceStroke
        // The knees come up, then both legs kick out and stay long while she glides.
        let tuck = ramp(0, 0.09, s) * (1 - ramp(0.10, 0.26, s)), glide = ramp(0.12, 0.26, s) * (1 - ramp(0.45, 0.95, s))
        let level = along * (1 - 0.45 * rising)
        let bob = sin(paddle)
        var out = Pose(hips: Point(-26 * level, 5 * bob - 10 * tuck), lean: 0.12 + 0.72 * level, bend: -0.06 + 0.16 * tuck - 0.06 * glide)
        out.head = -0.08 - 0.42 * level - 0.10 * rising + 0.12 * sinking
        let trail = out.lean * 1.05
        let beat = lerp(0.42, 0.26, along) * (1 - glide)
        func leg(_ phase: Double, _ open: Double) -> Pose.Foot {
            let swing = sin(paddle + phase)
            // Each knee bends as its foot comes forward.
            let long = lerp(lerp(152, 176, along) + 20 * cos(paddle + phase) * (1 - glide), 104, tuck)
            return Self.hangingFoot(out.hips, trail - 0.10 + open * (1 - along) * (1 - glide) + beat * swing - 0.35 * tuck, lerp(long, 186, glide), lerp(38, 62, max(along, glide)))
        }
        out.near = leg(0, -0.16)
        out.far = leg(.pi, 0.16)
        // At rest the hand sculls to and fro. At a stroke it goes from overhead down to the hip.
        let rest = 1.15 + 0.34 * sin(paddle * 0.5 + 0.6) + 0.55 * sinking
        let cruise = 1.3 + 1.05 * sin(paddle * 0.5)
        var angle = lerp(rest, cruise, along)
        angle = lerp(angle, 2.7, ramp(0, 0.07, s) * (1 - ramp(0.07, 0.10, s)))
        let pull = lerp(2.7, -0.35, ramp(0.07, 0.34, s))
        angle = lerp(angle, pull, ramp(0.07, 0.10, s) * (1 - ramp(0.45, 0.95, s)))
        out.hand = swimHand(out, angle, 108)
        out.lampHand = swimHand(out, 1.45 - 0.2 * along + 0.08 * bob, 104)
        out.stick = lerp(-24, 4, along)
        out.twist = 6 * bob * along
        return out
    }

    mutating func updateSwimming(_ player: Player, _ dt: Double) {
        sinceStroke += dt
        paddle += dt * lerp(3.6, 11, ramp(0.8, 4, abs(speed.x)))
        // Bubbles come in breaths and rise to the surface.
        if surface != nil {
            breath -= dt
            if breath < 0 { breath = 2.1 + 0.6 * sin(time * 77); blow(4, from: placeFace(MinerArt.onHead(292, 146)), spread: 9) }
        }
        let top = surface ?? .infinity
        for i in bubbles.indices {
            bubbles[i].age += dt
            let age = bubbles[i].age
            guard age > 0 else { continue }
            bubbles[i].point += Point(50 * cos(age * 7 + bubbles[i].sway), -260 * min(1, 0.3 + age * 2)) * dt
        }
        bubbles.removeAll { $0.age > Bubble.life || surface != nil && $0.point.y < top || $0.age > 0.05 && surface == nil && !player.isSwimming }
    }

    mutating func blow(_ count: Int, from point: Point, spread: Double) {
        for i in 0..<count where bubbles.count < 28 {
            func roll(_ salt: Double) -> Double { let v = sin(time * 131 + Double(i) * salt) * 4375.5; return v - v.rounded(.down) }
            bubbles.append(Bubble(point: point + Point(roll(12.9) - 0.5, roll(78.2) - 0.5) * (2 * spread), size: 5 + 9 * roll(37.7), age: -0.07 * Double(i), sway: 6 * roll(5.3)))
        }
    }

    func drawBubbles(_ mesh: inout Mesh) {
        for bubble in bubbles where bubble.age > 0 {
            let size = bubble.size * ramp(0, 0.12, bubble.age) * (1 - ramp(Bubble.life - 0.2, Bubble.life, bubble.age))
            guard size > 0.5 else { continue }
            mesh.stroke(ellipse(bubble.point, size, size, detail: 12), .white, 0.9, closed: true)
            mesh.round(ellipse(bubble.point + Point(-0.35, -0.35) * size, size * 0.2, size * 0.2, detail: 6), .white, line: 0)
        }
    }

    // MARK: Diving helmet

    /// It comes down over her head as she goes under, and her face shows through the round window.
    func drawHelmet(_ mesh: inout Mesh) {
        guard helmet > 0.05 else { return }
        let size = lerp(0.86, 1, helmet)
        let head = head, lifted = Point(0, -80 * (1 - helmet))
        func move(_ p: Point) -> Point { head(p * size + lifted) }
        func ring(_ outer: [Point], _ inner: [Point], _ ink: Ink) {
            mesh.band((outer + [outer[0]] + ([inner[0]] + inner.reversed())).map(move), ink, line: 0)
        }
        mesh.fill(MinerArt.helmetValve, .wood, line: 0.8, by: move)
        ring(MinerArt.helmet, MinerArt.window, .gold)
        mesh.band(MinerArt.helmetShade.map(move), .copper, line: 0)
        mesh.band(MinerArt.helmetLight.map(move), .trim, line: 0)
        ring(MinerArt.windowFrame, MinerArt.window, .copper)
        for outline in [MinerArt.helmet, MinerArt.windowFrame, MinerArt.window] { mesh.stroke(outline.map(move), .key, 1, closed: true) }
        for bolt in MinerArt.bolts { mesh.round(ellipse(bolt, 2.6, 2.6, detail: 8).map(move), .trim, line: 0.5) }
        for glint in MinerArt.glints { mesh.band(glint.map(move), .white, line: 0) }
        mesh.fill(MinerArt.helmetCollar, .gold, by: move)
        mesh.stroke(MinerArt.collarLine.map(move), .key, 0.6)
    }

    // MARK: Mirror lamp

    /// Which way the beam goes. The rules send it along the stick, or the way she faces.
    static func beam(_ input: Input) -> Point {
        let isUpright = abs(input.move.y) > 0.5 && abs(input.move.y) > abs(input.move.x)
        return isUpright ? Point(0, input.move.y > 0 ? 1 : -1) : Point(1, 0)
    }

    /// Plants her feet and holds the lantern out at the end of her arm, with a tremble that grows until the seal gives way.
    func shining(over pose: Pose) -> Pose {
        var out = pose
        let planted = (1 - weights.run) * (1 - weights.air) * (1 - weights.swim) * (1 - weights.line)
        out.near = pose.mixed(Pose(near: .init(66)), planted).near
        out.far = pose.mixed(Pose(far: .init(-30, 0, 6)), planted).far
        out.lean = pose.lean + 0.07 * beamWay.x
        out.head = pose.head - 0.05 + 0.26 * beamWay.y
        let shake = Point(sin(time * 71), sin(time * 57)) * (3.5 * beamHeat)
        out.lampHand = Point(2, -300) + beamWay * 126 + Point(0, 14 * beamWay.x) + shake
        out.stick = lerp(0, 58 * beamWay.y, abs(beamWay.y))
        // The other hand steadies the arm that holds it.
        out.hand = out.lampHand + beamWay * -40 + Point(-6 * beamWay.y, 8 * beamWay.x)
        return out
    }
}

extension MinerArt {
    /// The hook points along x, with its prongs curling back.
    static let prongs: [[Point]] = [-1.0, 1].map { s in
        smooth([Point(-14, 0), Point(4, 3 * s), Point(9, 15 * s), Point(-3, 26 * s), Point(-13, 25 * s)], detail: 4)
    } + [[Point(-14, 0), Point(-2, 0), Point(12, 0)]]

    private static func circle(_ rx: Double, _ ry: Double, at middle: Point) -> [Point] { ellipse(middle, rx, ry, detail: 36) }
    static let helmet = circle(62, 61, at: Point(-6, -45))
    static let windowFrame = circle(38, 41, at: Point(16, -41))
    static let window = circle(31, 34, at: Point(17, -41))
    static let helmetValve = Shape("M-22,-101C-22,-114 4,-114 4,-101L6,-94L-24,-94Z")
    static let helmetCollar = Shape("M-40,2C-20,9 14,9 34,2L40,18C18,27 -24,27 -46,18Z")
    static let collarLine = outline("M-42,9C-20,17 16,17 37,9")
    static let helmetShade = ribbon(arc(54, from: 100, to: 215), width: { 15 * sin(.pi * $0) })
    static let helmetLight = ribbon(arc(50, from: 222, to: 292), width: { 7 * sin(.pi * $0) })
    static let bolts = stride(from: 20.0, to: 380, by: 60).map { Point(16, -41) + Point(cos($0 * degrees) * 34.5, sin($0 * degrees) * 37.5) }
    static let glints = [(24.0, 200.0, 262.0, 4.5), (16, 205, 245, 3)].map { r, a, b, w in
        ribbon((0...8).map { i in
            let t = lerp(a, b, Double(i) / 8) * degrees
            return Point(17, -41) + Point(cos(t) * r, sin(t) * r * 1.1)
        }, width: { w * sin(.pi * ($0 * 0.9 + 0.05)) })
    }
    private static func arc(_ r: Double, from a: Double, to b: Double) -> [Point] {
        (0...14).map { i in
            let t = lerp(a, b, Double(i) / 14) * degrees
            return Point(-6, -45) + Point(cos(t), sin(t)) * r
        }
    }
}
