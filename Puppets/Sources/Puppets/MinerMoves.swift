import Foundation

/// Where the body, hands and feet go. The joints between are worked out from these.
struct Pose {
    struct Foot {
        /// The ball of the foot, measured from the middle of the stance on the ground.
        var ball: Point
        /// Degrees. Positive lifts the heel.
        var angle: Double
        init(_ x: Double, _ y: Double = 0, _ angle: Double = 0) { ball = Point(x, y); self.angle = angle }
    }
    /// Moves the hips from their usual height. Positive is lower.
    var hips = Point.zero
    var lean = 0.0, bend = 0.0, head = 0.0
    var near = Foot(42), far = Foot(6)
    var hand = Point(4, -206)
    var lampHand = Point(62, -252)
    /// Angle of the lantern's stick in degrees.
    var stick = -24.0
    /// Turns the hips one way and the shoulders the other. Positive brings the near leg forward.
    var twist = 0.0

    /// Where the near hand is when the arm is held this way, in degrees: the upper arm away from straight down,
    /// positive to the front, and how far the elbow is bent.
    func hand(upper: Double, elbow: Double) -> Point {
        let waist = hips + turned(Point(0, MinerArt.waist - MinerArt.hips), lean) + Point(0, MinerArt.hips)
        let shoulder = waist + turned(Point(-2 - twist * 0.6, -67), lean + bend), a = upper * degrees, b = (upper + elbow) * degrees
        let reach = Point(sin(a), cos(a)) * Self.upperArm + Point(sin(b), cos(b)) * Self.forearm
        // The arm follows the hips by itself.
        return shoulder + reach - Point(hips.x * 0.5, hips.y * 0.6)
    }
    static let upperArm = 60.0, forearm = 62.0

    func mixed(_ other: Pose, _ t: Double) -> Pose {
        guard t > 0.001 else { return self }
        func foot(_ a: Foot, _ b: Foot) -> Foot {
            let p = lerp(a.ball, b.ball, t)
            return Foot(p.x, p.y, lerp(a.angle, b.angle, t))
        }
        var out = Pose()
        out.hips = lerp(hips, other.hips, t)
        out.lean = lerp(lean, other.lean, t)
        out.bend = lerp(bend, other.bend, t)
        out.head = lerp(head, other.head, t)
        out.near = foot(near, other.near)
        out.far = foot(far, other.far)
        out.hand = lerp(hand, other.hand, t)
        out.lampHand = lerp(lampHand, other.lampHand, t)
        out.stick = lerp(stick, other.stick, t)
        out.twist = lerp(twist, other.twist, t)
        return out
    }
}

/// The solved skeleton, facing right, with the feet at 0,0.
struct Joints {
    struct Limb { var root = Point.zero, middle = Point.zero, end = Point.zero }
    var hips = Point.zero, waist = Point.zero, neck = Point.zero
    var lean = 0.0, chestAngle = 0.0, headAngle = 0.0, squash = 0.0
    var nearLeg = Limb(), farLeg = Limb(), nearArm = Limb(), farArm = Limb()
    var nearFoot = 0.0, farFoot = 0.0
    var pickAngle = 0.0, pickTip = Point.zero
    /// 1 when both hands are on the pickaxe.
    var twoHanded = 0.0
    var stick = Point.zero, stickAngle = 0.0, stickEnd = Point.zero, lamp = Point.zero
}

// MARK: Walking and running

extension Miner {
    private static let topSpeed = 5.5

    struct Gait {
        /// 0 standing to 1 at full speed.
        let effort: Double
        /// 0 walking to 1 running.
        let running: Double
        /// Share of each stride that a foot spends on the ground, and how far the body travels over it.
        let ground: Double, reach: Double

        init(_ pace: Double) {
            effort = clamp(pace / topSpeed)
            running = ramp(1.1, 2.6, pace)
            let walk = clamp(pace / 1.3)
            ground = lerp(lerp(0.64, 0.58, walk), lerp(0.38, 0.24, effort), running)
            reach = lerp(lerp(120, 196, walk), lerp(170, 236, effort), running)
        }
    }
    /// Strides a second, chosen so that a foot on the ground never slides.
    static func cadence(_ pace: Double) -> Double {
        let gait = Gait(pace)
        return gait.ground * pace * Puppet.unitsPerTile / gait.reach
    }
    static func reachAhead(_ pace: Double) -> Double { Gait(pace).reach / 2 + MinerArt.ballOfFoot }

    static func foot(at phase: Double, _ gait: Gait) -> Pose.Foot {
        let g = gait.running, reach = gait.reach
        let pushOff = lerp(34, 44, g)
        let p = phase - phase.rounded(.down)
        if p < gait.ground {
            // Heel down, roll over the flat foot, then push off from the toes.
            let t = p / gait.ground
            let angle = lerp(lerp(-24, -10, g), 0, ramp(0, 0.22, t)) + pushOff * pow(ramp(lerp(0.62, 0.5, g), 1, t), 1.4)
            return .init(reach * (0.5 - t) + MinerArt.ballOfFoot, 0, angle)
        }
        // Swing through, leaving and meeting the ground at close to the speed it moves at.
        let q = (p - gait.ground) / (1 - gait.ground)
        let slope = -reach * (1 - gait.ground) / gait.ground * lerp(0.9, 0.5, g)
        let h = q * q * (3 - 2 * q)
        let x = lerp(-reach / 2, reach / 2, h) + (2 * q * q * q - 3 * q * q + q) * slope
        let lift = lerp(13, lerp(46, 104, gait.effort), g) * pow(sin(.pi * pow(q, lerp(0.7, 0.74, g))), 1.2)
        let curl = lerp(16, lerp(30, 58, gait.effort), g) * sin(.pi * min(q * 1.4, 1))
        return .init(x + MinerArt.ballOfFoot, -lift, pushOff + curl - ramp(0.3, 0.95, q) * lerp(58, 54, g))
    }

    /// A walk is tall and level, highest as the legs pass, with loose arms.
    /// A run drives forward and is highest in flight.
    private func moving(_ pace: Double) -> Pose {
        let gait = Gait(pace), e = gait.effort, g = gait.running, p = stride
        let swing = cos(2 * .pi * (p - 0.02)), bob = cos(4 * .pi * p)
        var out = Pose()
        let flight = lerp(12, 17, e) + lerp(6, 10, e) * cos(4 * .pi * (p - 0.11))
        out.hips = Point(lerp(2, 8, g), lerp(8 + 4.5 * bob, flight, g))
        out.lean = lerp(0.035, lerp(0.10, 0.24, e), g)
        out.bend = lerp(0, lerp(0.04, 0.09, e), g) + 0.02 * g * bob
        out.head = lerp(-0.01, lerp(-0.07, -0.20, e), g) - 0.012 * bob
        out.twist = lerp(7, 11, g) * swing
        out.near = Self.foot(at: p, gait)
        out.far = Self.foot(at: p + 0.5, gait)
        // The arm swings from the shoulder. The elbow stays nearly straight in a walk and square in a run.
        let upper = lerp(-5 - 21 * swing, -14 - lerp(34, 44, e) * swing, g), elbow = lerp(20 - 9 * swing, 88 - 14 * swing, g)
        out.hand = out.hand(upper: upper, elbow: elbow)
        out.lampHand = lerp(Point(62 + 5 * swing, -252 + 2 * bob), Point(68 + 8 * swing, -262 + 5 * bob), g)
        return out
    }
}

// MARK: The other moves

extension Miner {
    private func standing() -> Pose {
        let breath = sin(time * 2.1)
        var out = Pose()
        out.near = .init(44)
        out.far = .init(8)
        out.hips = Point(3 * sin(time * 0.7), -1 + 1.5 * breath)
        out.bend = 0.02 + 0.012 * breath
        out.head = 0.03 * sin(time * 0.9) - 0.01 * breath + 0.32 * look
        out.hand = Point(6 + 1.5 * sin(time * 1.05), -206 + 2 * breath)
        out.lampHand = Point(62, -252 + 2 * breath - 34 * max(-look, 0) + 30 * max(look, 0))

        // Left alone, the miner looks about with the lantern up, then wipes a brow, then taps a foot.
        let cycle = idleTime.truncatingRemainder(dividingBy: 17)
        let glance = ramp(2.5, 3.1, cycle) * (1 - ramp(5.2, 5.9, cycle))
        out.head -= 0.14 * glance * sin((cycle - 2.5) * 1.6)
        out.lampHand += Point(8, -34) * glance
        let wipe = ramp(8, 8.5, cycle) * (1 - ramp(9.7, 10.2, cycle))
        out.hand = lerp(out.hand, Point(36 + 6 * sin(cycle * 7), -392), wipe)
        out.head -= 0.08 * wipe
        let tap = ramp(13, 13.3, cycle) * (1 - ramp(15, 15.3, cycle))
        out.near.angle = -13 * tap * max(sin(cycle * 11), 0)
        out.hips.x -= 5 * tap

        // Without light it is cold and close.
        let dark = 1 - lampLit
        out.hand = lerp(out.hand, Point(40 + 1.4 * sin(time * 38), -282), dark)
        out.bend += 0.10 * dark
        out.head += 0.10 * dark * (1 + sin(time * 0.7))
        return out
    }

    /// Puts the hips on the seat and lets the lower legs swing, whatever the arms are doing.
    private func seated(_ pose: Pose) -> Pose {
        var out = pose
        let drop = 192.0, swing = 0.10 * sin(time * 1.7), other = 0.10 * sin(time * 1.7 + 2.4)
        out.hips = Point(pose.hips.x * 0.3, drop)
        out.lean = pose.lean * 0.4 - 0.03
        // The hands keep their height above the hips. At rest, one lies on her knee.
        out.hand.y += drop * 0.4
        out.lampHand.y += drop * 0.24
        if act == nil { out.hand = Point(66, -156 + 1.5 * sin(time * 2.1)) }
        func foot(_ knee: Double, _ angle: Double) -> Pose.Foot {
            let ankle = Point(knee + 88 * sin(angle), -8 + 88 * cos(angle)), turn = -0.4 * angle + 0.12
            let ball = ankle + turned(Point(MinerArt.ballOfFoot, MinerArt.sole), turn)
            return .init(ball.x, ball.y, turn / degrees)
        }
        out.near = foot(92, swing + 0.05)
        out.far = foot(80, other - 0.10)
        return pose.mixed(out, weights.sit)
    }

    private func skidding() -> Pose {
        var out = Pose(hips: Point(-12, 30), lean: 0.22, bend: 0.12, head: -0.16)
        out.near = .init(80, 0, -8)
        out.far = .init(-88, 0, 18)
        out.hand = out.hand(upper: -72, elbow: 48)
        out.lampHand = Point(88, -278)
        return out
    }

    private func flying() -> Pose {
        let rise = 1 - ramp(-9, 4, speed.y), fall = ramp(3, 15, speed.y)
        let flutter = sin(time * 17) * 5 * fall
        var out = Pose(hips: Point(0, -3), lean: lerp(0.04, 0.12, rise), bend: lerp(0.06, -0.04, rise), head: lerp(0.10, -0.12, rise))
        out.near = .init(lerp(48, 66, rise), lerp(-42, -92, rise) + 24 * fall + flutter, lerp(4, 10, rise))
        out.far = .init(lerp(-14, -44, rise), lerp(-34, -10, rise) + 14 * fall - flutter, lerp(30, 62, rise))
        out.hand = out.hand(upper: lerp(lerp(-40, -98, fall), 22, rise), elbow: lerp(42, 96, rise)) + Point(0, flutter)
        out.lampHand = Point(lerp(82, 66, rise), lerp(-296, -262, rise) - 34 * fall)
        return out
    }

    private func onSteam() -> Pose {
        let sway = sin(time * 6)
        var out = Pose(hips: Point(4 * sway, -6), lean: 0.05 * sway, bend: -0.10, head: -0.24)
        out.near = .init(50 + 7 * sway, -36 + 10 * sway, 48)
        out.far = .init(-30 + 7 * sway, -14 - 10 * sway, 60)
        out.hand = out.hand(upper: -50 - 6 * sway, elbow: 22)
        out.lampHand = Point(108, -322 - 10 * sway)
        return out
    }

    private func slidingDownWall() -> Pose {
        let shake = sin(time * 23) * 1.5
        var out = Pose(hips: Point(44, 4), lean: -0.16, bend: 0.06, head: 0.18)
        // Soles and a palm against the rock, which is 146 units from the middle.
        out.near = .init(140, -104 + shake, -78)
        out.far = .init(140, -34 - shake, -66)
        out.hand = Point(114, -334 + shake)
        out.lampHand = Point(6, -250)
        return out
    }

    /// 0 with the pickaxe raised and 1 as it lands. The game hits in an even rhythm, starting
    /// the moment the player pushes, so the swing is timed backward from the next hit.
    var swing: Double {
        let t = sinceHit
        if t < 0.125 { return 1 - ramp(bounced ? 0 : 0.015, bounced ? 0.09 : 0.115, t) }
        if t < rhythm { return pow(ramp(rhythm - 0.075, rhythm, t), 2.2) }
        if t < rhythm + 0.02 { return 1 }
        return 0.16 * (1 - ramp(rhythm + 0.02, rhythm + 0.3, t))
    }

    private func digging(over pose: Pose, _ k: Double) -> Pose {
        var side = Pose(
            hips: Point(lerp(-12, 22, k), lerp(12, 24, k)), lean: lerp(-0.10, 0.20, k), bend: lerp(-0.12, 0.20, k), head: lerp(0.12, -0.16, k))
        side.twist = lerp(-8, 10, k)
        side.near = .init(84)
        side.far = .init(-38, 0, lerp(4, 24, k))
        side.hand = Point(lerp(4, 74, k), lerp(-306, -262, k))
        // Between tiles the legs keep running.
        side = pose.mixed(side, 1 - 0.75 * weights.run * Gait(abs(speed.x)).effort)

        var down = Pose(
            hips: Point(lerp(0, -22, k), lerp(8, 62, k)), lean: lerp(0.02, 0.46, k), bend: lerp(-0.10, 0.48, k), head: lerp(0.06, -0.10, k))
        down.near = .init(82)
        down.far = .init(-34, 0, lerp(0, 14, k))
        down.hand = Point(lerp(30, 72, k), lerp(-318, -128, k))

        var up = Pose(hips: Point(0, lerp(30, -2, k)), lean: lerp(0.12, -0.08, k), bend: lerp(0.12, -0.12, k), head: lerp(-0.22, -0.42, k))
        up.near = .init(62)
        up.far = .init(-26, 0, lerp(0, 16, k))
        up.hand = Point(lerp(62, 52, k), lerp(-222, -326, k))

        let total = max(weights.side + weights.down + weights.up, 1e-3)
        return side.mixed(down, weights.down / total).mixed(up, weights.up / total)
    }

    private func playing(_ act: Act, _ t: Double, over pose: Pose) -> Pose {
        let end = act.duration
        func hold(_ rise: Double, _ fall: Double) -> Double { ramp(0, rise, t) * (1 - ramp(end - fall, end, t)) }
        switch act {
        case .hurt:
            var out = Pose(hips: Point(-8, 12), lean: -0.22, bend: -0.10, head: -0.20)
            out.hand = Point(-34, -330)
            out.lampHand = Point(88, -310)
            return pose.mixed(out, ramp(0, 0.05, t) * (1 - ramp(0.30, end, t)))
        case .shrug:
            var out = pose
            out.head += 0.16 * sin(t * 22) * hold(0.1, 0.2)
            out.hand = lerp(pose.hand, Point(54, -286), hold(0.12, 0.25))
            return out
        case .cheer, .showStamp:
            // Down a little, then up on the toes with a hand high.
            let dip = ramp(0, 0.10, t) * (1 - ramp(0.10, 0.26, t))
            let bob = abs(sin(t * 9)) * (1 - ramp(0.5, 0.9, t))
            var out = Pose(hips: Point(0, 30 * dip - 4 - 6 * bob), lean: -0.03, bend: -0.06, head: -0.16)
            out.near = .init(42, 0, 12 + 12 * bob)
            out.far = .init(4, 0, 14 + 12 * bob)
            out.hand = Point(80 + 5 * sin(t * 6), -404 + 40 * dip - 6 * bob)
            out.lampHand = Point(70, -270)
            return pose.mixed(out, hold(0.18, 0.3))
        case .kneel:
            var out = Pose(hips: Point(2, 108), lean: 0.18, bend: 0.22, head: 0.06)
            out.near = .init(92)
            out.far = .init(-44, 0, 52)
            let stroke = ramp(0.4, 0.6, t) * sin((t - 0.4) * 8)
            out.hand = Point(148 + 13 * stroke, -138 + 5 * stroke)
            out.lampHand = Point(2, -262)
            return pose.mixed(out, hold(0.28, 0.35))
        case .hug:
            // Down on one knee, with an arm round him and a pat on the back.
            var out = Pose(hips: Point(-6, 112), lean: 0.20 + 0.02 * sin(t * 3), bend: 0.20, head: 0.16)
            out.near = .init(70)
            out.far = .init(-60, 0, 52)
            out.hand = Point(176, -104 + 9 * max(0, sin(t * 9)) * ramp(0.6, 0.9, t))
            out.lampHand = Point(-2, -262)
            return pose.mixed(out, hold(0.35, 0.45))
        case .pickUp:
            // Down with her back to him, a hand behind her to help, and up again with the weight.
            var out = Pose(hips: Point(4, 104), lean: 0.26, bend: 0.12, head: -0.10)
            out.near = .init(84)
            out.far = .init(-46, 0, 50)
            out.hand = lerp(Point(-64, -190), Point(28, -230), ramp(0.95, 1.2, t))
            out.lampHand = Point(70, -262)
            return pose.mixed(out, hold(0.4, 0.55))
        case .wake:
            // Sitting dazed in the village, a shake of the head, then up.
            var out = Pose(hips: Point(-34, 170), lean: -0.14, bend: 0.40, head: 0.32 - 0.27 * ramp(0.9, 1.1, t))
            out.head += 0.17 * sin(t * 19) * ramp(1.0, 1.15, t) * (1 - ramp(1.4, 1.6, t))
            out.near = .init(150, 0, -24)
            out.far = .init(126, 0, -16)
            out.hand = lerp(Point(56, -178), Point(40, -318), ramp(0.5, 0.8, t))
            out.lampHand = Point(72, -232)
            return pose.mixed(out, 1 - ramp(1.65, 2.3, t))
        }
    }

    mutating func pose() -> Pose {
        let w = weights, k = swing
        var out = standing().mixed(moving(abs(speed.x)), w.run).mixed(skidding(), w.skid)
        out = out.mixed(flying(), w.air).mixed(slidingDownWall(), w.wall).mixed(onSteam(), w.steam)
        out = out.mixed(drifting(), umbrella).mixed(rocketing(), rocket * w.air)
        out = out.mixed(swimming(), w.swim).mixed(hanging(), w.line)
        if let act { out = playing(act.kind, act.time, over: out) }
        if w.sit > 0 { out = seated(out) }
        if carry > 0 { out = out.mixed(carried, ramp(0, 1, carry)) }
        posed = out
        out = out.mixed(digging(over: out, k), w.dig * (1 - 0.55 * w.air))
        out = throwing(over: out.mixed(shining(over: out), w.beam))

        // The pickaxe swings out past the face, and shivers as it lands.
        let arc = sin(.pi * clamp(k)) * w.dig
        let shiver = exp(-sinceHit * (bounced ? 13 : 28)) * sin(sinceHit * 90) * (bounced ? 7 : 3) * w.dig
        out.hand += Point(30, -20) * arc + Point(shiver, shiver)
        let total = max(w.side + w.down + w.up, 1e-3)
        // With Finn on her back she never swings it past her shoulder.
        let back = passenger == nil ? (-156.0, -136.0) : (-98, -94)
        let aim = (lerp(back.0, -14, k) * w.side + lerp(back.1, 54, k) * w.down + lerp(56, -34, k) * w.up) / total
        joints.pickAngle = lerp(passenger == nil ? -146 : -96, aim, clamp(w.dig * 1.4)) * degrees + shiver * 0.02

        // Reach over the shoulder while the pickaxe comes off the back or goes on.
        out.hand = lerp(out.hand, Point(-26, -334), 3.2 * pickOut * (1 - pickOut))
        return out
    }

    // MARK: From a pose to joints

    mutating func solve(_ pose: Pose, _ dt: Double) {
        let dip = crouch.value * 0.55
        var j = joints
        j.squash = clamp(stretch.value, -0.3, 0.3)
        j.hips = Point(pose.hips.x, MinerArt.hips + pose.hips.y + clamp(dip, -14, 74) * (1 - weights.air * 0.6))
        j.lean = pose.lean + tilt.value
        j.chestAngle = j.lean + pose.bend + clamp(dip, -20, 60) * 0.006 - kick.value * 0.08
        j.waist = j.hips + turned(Point(0, MinerArt.waist - MinerArt.hips), j.lean)
        j.neck = j.waist + turned(Point(2, MinerArt.neck - MinerArt.waist - 12), j.chestAngle)
        j.headAngle = pose.head + j.chestAngle * 0.35 + nod.value - kick.value * 0.05

        func leg(_ foot: Pose.Foot, _ side: Double) -> (Joints.Limb, Double) {
            let angle = foot.angle * degrees, root = j.hips + turned(Point(side * pose.twist * 0.7, 0), j.lean)
            let ankle = foot.ball + turned(Point(-MinerArt.ballOfFoot, -MinerArt.sole), angle)
            let r = reach(from: root, to: ankle, 98, 95, bend: -1)
            return (.init(root: root, middle: r.joint, end: r.end), angle)
        }
        (j.nearLeg, j.nearFoot) = leg(pose.near, 1)
        (j.farLeg, j.farFoot) = leg(pose.far, -1)

        let follow = Point(j.hips.x * 0.5, (j.hips.y - MinerArt.hips) * 0.6)
        // Swings of the pickaxe keep the time of the rules. Everything else moves as fast as an arm can.
        let quick = weights.dig * ramp(0.6, 1, pickOut)
        func arm(_ shoulder: Point, _ hand: Point, _ swing: inout Swing) -> Joints.Limb {
            let root = j.waist + turned(shoulder, j.chestAngle)
            let r = reach(from: root, to: root + swing.follow(hand - root, quick: quick, dt), Pose.upperArm, Pose.forearm, bend: 1)
            return .init(root: root, middle: r.joint, end: r.end)
        }
        j.nearArm = arm(Point(-2 - pose.twist * 0.6, -67), pose.hand + follow, &nearSwing)
        // Digging takes both hands, so the lantern goes on a hook at the back of the sash.
        j.twoHanded = weights.dig * ramp(0.6, 1, pickOut)
        let grip = j.nearArm.end + turned(MinerArt.secondGrip, j.pickAngle)
        j.farArm = arm(Point(2 + pose.twist * 0.6, -65), lerp(pose.lampHand + follow, grip, j.twoHanded), &farSwing)
        j.pickTip = j.nearArm.end + turned(MinerArt.pickTip, j.pickAngle)
        let hook = j.waist + turned(Point(-26, 2), j.lean)
        j.stick = lerp(j.farArm.end, hook, j.twoHanded)
        j.stickAngle = lerp(pose.stick, 172, j.twoHanded) * degrees
        j.stickEnd = j.stick + turned(Point(42, 0), j.stickAngle)
        j.lamp = j.stickEnd + turned(Point(0, 45), lantern.value)
        joints = j
    }

    func headPoint(_ p: Point) -> Point { joints.neck + turned(p, joints.headAngle) }

    // MARK: From facing right to the world

    /// These hold all that a moment needs to put the many points of a drawing in their places. Working that out again for each
    /// point, out of everything the miner knows, took a quarter of the time of drawing her.
    var stand: Stand { Stand(self) }
    var body: BodyPlace { BodyPlace(self) }
    var head: HeadPlace { HeadPlace(self, least: 0.78) }
    var face: HeadPlace { HeadPlace(self, least: 0.5) }

    func place(_ p: Point, about middle: Double, least: Double) -> Point { stand(p, about: middle, least: least) }
    func place(_ p: Point) -> Point { stand(p) }
    func placeBody(_ p: Point) -> Point { body(p) }
    func placeHead(_ p: Point) -> Point { head(p) }
    func placeFace(_ p: Point) -> Point { face(p) }
    /// Where Elara sits. When Finn has the back, she looks out of the cloth behind him.
    var riderSeat: Point { passenger == nil ? Point(-62, -318) : Point(-128, -262) }

    /// Where Finn's hips are when he is tied on her back, or on his way there.
    var backSeat: Point {
        let seat = placeBody(Point(-80, -226)) + Point(0, 10 * (passenger?.bounce.value ?? 0))
        guard lift < 1 else { return seat }
        // Up her back while she kneels.
        let t = ramp(0, 1, lift), from = liftedFrom + Point(0, -56), top = Point((from.x + seat.x) / 2, min(seat.y, from.y) - 46)
        return lerp(lerp(from, top, t), lerp(top, seat, t), t)
    }
    var backLean: Double { side * (0.08 + joints.chestAngle * 0.8) * ramp(0.4, 1, lift) }
}

/// Joints cross over as the miner turns, while each part keeps some of its own width,
/// so that the body swings round instead of flattening like paper.
struct Stand {
    /// Smooth turn, from 1 to -1.
    private let quarter: Double
    private let side: Double, origin: Point, size: Point

    init(_ miner: Miner) {
        quarter = sin(miner.turn * .pi / 2)
        side = miner.turn < 0 ? -1 : 1
        origin = miner.origin
        size = Point(1 - miner.joints.squash * 0.45, 1 + miner.joints.squash * 0.45)
    }

    func callAsFunction(_ p: Point, about middle: Double, least: Double) -> Point {
        let x = middle * quarter + (p.x - middle) * (side * max(least, abs(quarter)))
        return origin + Point(x, p.y) * size
    }
    func callAsFunction(_ p: Point) -> Point { self(p, about: p.x, least: 0) }
}

/// Bends a point of the drawn body between the hips and the chest, and lets the hem swing.
struct BodyPlace {
    private let stand: Stand, hips: Point, waist: Point, low: Turn, high: Turn
    private let hem: Point, front: Double, back: Double, bell: Double, wet: Double

    init(_ miner: Miner) {
        let j = miner.joints
        stand = miner.stand
        (hips, waist, low, high) = (j.hips, j.waist, Turn(j.lean), Turn(j.chestAngle))
        hem = Point(miner.hem.value * 20, abs(miner.hem.value) * 6)
        // The coat opens round the knees.
        front = clamp(max(j.nearLeg.middle.x, j.farLeg.middle.x) - 24, 0, 80)
        back = clamp(min(j.nearLeg.middle.x, j.farLeg.middle.x) + 4, -60, 0)
        bell = 9 + 4 * sin(miner.time * 2.1)
        wet = miner.weights.wet
    }

    func callAsFunction(_ p: Point) -> Point {
        var out = lerp(hips + low(p - Point(0, MinerArt.hips)), waist + high(p - Point(0, MinerArt.waist)), ramp(-246, -276, p.y))
        let h = ramp(-240, -186, p.y)
        if h > 0 {
            out -= hem * h
            out.x += h * (p.x > 0 ? front : back) * 0.34 * abs(p.x) / 37
            // Water fills it like a bell.
            out += Point(p.x / 37 * bell, -7) * (h * wet)
        }
        return stand(out, about: waist.x, least: 0.72)
    }
}

struct HeadPlace {
    private let stand: Stand, neck: Point, angle: Turn, least: Double

    init(_ miner: Miner, least: Double) {
        (stand, neck, angle, self.least) = (miner.stand, miner.joints.neck, Turn(miner.joints.headAngle), least)
    }

    func callAsFunction(_ p: Point) -> Point { stand(neck + angle(p), about: neck.x, least: least) }
}
