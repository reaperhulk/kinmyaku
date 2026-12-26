import Foundation
import GameCore

/// Somebody who lives in the village. They work at their place, stroll a little, and wave when the miner comes by. Call `update` once for each drawn frame, then `draw`.
public struct Villager: Sendable {
    public let person: Townsperson
    /// The middle of the ground under their feet, in tiles.
    public var position: Vec2 { Vec2(x, -hopHeight) }
    /// They step out of the door, and they are away while there is no ground left to stand on.
    public private(set) var opacity: Double
    /// Just above the head, in tiles, for a speech bubble.
    public var speechPoint: SIMD2<Double> { SIMD2(x, -hopHeight - (440 * look.height + (look.isSeated ? -50 : 0)) / Puppet.unitsPerTile) }

    let look: VillagerLook
    var time: Double
    private(set) var x: Double
    /// Where they work now. It moves aside when the ground there is dug away.
    private(set) var home: Double
    private var hop: (from: Double, time: Double)?
    var hopHeight: Double { hop.map { 4 * $0.time * (1 - $0.time) * 0.45 } ?? 0 }

    /// The bench goes along when they move to new ground.
    var benchPlace: Double { hop.map { lerp($0.from, home, ramp(0, 1, $0.time)) } ?? home }

    private enum Plan: Equatable { case work, stand, stroll(Double), greet, thank }
    private var plan = Plan.work
    private var left: Double
    private var turns = 0
    private var wantsToThank: Bool
    private var sinceGreeting = 99.0
    private var talkLeft = 0.0

    /// 1 facing right and -1 facing left.
    private var side: Double
    private(set) var turn: Double
    private(set) var stride = 0.0
    private var pace = 0.0
    private(set) var walk = 0.0
    /// 0 with empty hands, 1 at work. The tools are picked up halfway.
    private(set) var engaged: Double
    private(set) var waving = 0.0, thanking = 0.0, talking = 0.0
    private(set) var worked: Double
    /// How many strokes of the trade have landed that should be heard.
    public private(set) var strokes = 0
    private(set) var sees = 0.0
    private(set) var gaze = Point(1, 0)
    private(set) var blink = 2.0
    private(set) var hair = Spring(hertz: 1.8, damping: 0.3)
    private(set) var cloth = Spring(hertz: 2.2, damping: 0.35)
    private(set) var arms = [Swing(), Swing()]

    /// - Parameter arrives: true for somebody who came a moment ago. They step out to say thank you.
    public init(_ person: Townsperson, arrives: Bool = false) {
        self.person = person
        look = person.look
        home = person.workplace.x
        x = home
        side = person.workplace.facing
        turn = side
        let seed = Double(person.index)
        // Nobody works, breathes or blinks in step with anybody else.
        time = seed * 7.31
        worked = seed * 1.7
        left = 6 + (seed * 3.7).truncatingRemainder(dividingBy: 7)
        opacity = arrives ? 0 : 1
        engaged = arrives ? 0 : 1
        wantsToThank = arrives
        if arrives { plan = .thank; left = 4 }
    }

    public init(_ repair: Repair, arrives: Bool = false) { self.init(.keeper(repair), arrives: arrives) }

    /// They stop work, turn to the miner and wave.
    public mutating func greet() { begin(.greet, for: 3.9) }
    /// They thank the miner in their own way.
    public mutating func thank() { begin(.thank, for: 3) }
    /// Moves the mouth and a hand while their words are on the screen.
    public mutating func speak(for seconds: Double) {
        talkLeft = seconds
        if plan == .work || plan == .stand { begin(.stand, for: seconds) }
    }

    /// - Parameters:
    ///   - miner: where the miner is drawn.
    ///   - isGround: whether there is firm ground in this column of the top row.
    public mutating func update(_ dt: Double, miner: Vec2, isGround: (Int) -> Bool) {
        let dt = min(dt, 0.1), count = max(1, Int((dt * 240).rounded()))
        settle(isGround)
        let room = strollRoom(isGround)
        for _ in 0..<count { step(dt / Double(count), miner, room) }
    }

    // MARK: Ground

    private func isFirm(_ place: Double, _ isGround: (Int) -> Bool) -> Bool {
        // The feet, and the bench or stand in front of them.
        isGround(Int((place - 0.3).rounded(.down))) && isGround(Int((place + person.workplace.facing * 0.35).rounded(.down)))
    }

    /// Finds a new place to work when somebody digs here.
    private mutating func settle(_ isGround: (Int) -> Bool) {
        guard hop == nil else { return }
        let wanted = person.workplace.x
        let spots = [0, -0.4, 0.4, -0.8, 0.8, -1.2, 1.2, -1.6, 1.6].map { wanted + $0 }
        // They stay where they are as long as they can.
        let best = isFirm(home, isGround) ? home : spots.first { isFirm($0, isGround) }
        guard let best else { opacity = min(opacity, 0.999); leaves = true; return }
        leaves = false
        let standsFirm = isGround(Int(x.rounded(.down)))
        guard best != home || !standsFirm else { return }
        home = best
        hop = (from: x, time: 0)
        begin(.stand, for: 1.5)
    }
    private var leaves = false

    private func strollRoom(_ isGround: (Int) -> Bool) -> ClosedRange<Double> {
        func edge(_ way: Double) -> Double {
            var at = home
            while abs(at - home) < 0.9, isGround(Int((at + way * 0.35).rounded(.down))) { at += way * 0.1 }
            return at
        }
        return min(edge(-1), home)...max(edge(1), home)
    }

    // MARK: Time

    private mutating func begin(_ next: Plan, for seconds: Double) { plan = next; left = seconds }

    /// A number from 0 to 1 that differs each time and is the same in every run.
    private mutating func chance() -> Double {
        turns += 1
        let s = sin(Double(turns) * 12.9898 + person.workplace.x * 78.233) * 43758.5453
        return s - s.rounded(.down)
    }

    private mutating func choose(_ room: ClosedRange<Double>) {
        switch plan {
        case .work where !look.sits && chance() < 0.55 && room.upperBound - room.lowerBound > 0.5:
            let goal = lerp(room.lowerBound, room.upperBound, chance())
            begin(abs(goal - x) > 0.3 ? .stroll(goal) : .stand, for: 6)
        case .stroll(let goal) where goal != home: begin(.stand, for: 1.5 + 2.5 * chance())
        case .stand where abs(x - home) > 0.02: begin(.stroll(home), for: 8)
        case .greet where abs(x - home) > 0.02: begin(.stand, for: 1.5)
        case .thank where abs(x - home) > 0.02: begin(.stand, for: 1.5)
        case .stroll, .stand, .greet, .thank: begin(.work, for: 9 + 9 * chance())
        case .work: begin(.stand, for: 2 + 2 * chance())
        }
    }

    private mutating func step(_ dt: Double, _ miner: Vec2, _ room: ClosedRange<Double>) {
        time += dt
        opacity = clamp(opacity + (leaves ? -dt : dt) / 0.6)
        if let now = hop {
            let t = min(1, now.time + dt / 0.55)
            x = lerp(now.from, home, ramp(0, 1, t))
            hop = t < 1 ? (now.from, t) : nil
            cloth.velocity += dt * 14
        }

        let gap = miner.x - x, near = abs(gap) < 1.7 && abs(miner.y) < 1.2
        sinceGreeting += dt
        if near, sinceGreeting > 25, plan == .work || plan == .stand, hop == nil {
            sinceGreeting = 0
            if wantsToThank { thank(); wantsToThank = false } else { greet() }
        }
        if plan == .thank { wantsToThank = false; sinceGreeting = 0 }
        left -= dt
        if left < 0, hop == nil { choose(room) }

        // Walking. Nobody sets off with a tool in the hands.
        var speed = 0.0
        if case .stroll(let goal) = plan, hop == nil {
            let far = goal - x
            if abs(far) < 0.01 { x = goal; left = 0 } else if engaged < 0.02 {
                side = far < 0 ? -1 : 1
                speed = side * look.pace * ramp(0, 0.30, abs(far) + 0.05) * (abs(turn - side) < 0.6 ? 1 : 0)
            }
        }
        pace += (speed - pace) * share(8, dt)
        // Stops on the spot, never past it.
        if case .stroll(let goal) = plan, abs(pace) * dt > abs(goal - x) { x = goal; pace = 0 } else { x += pace * dt }
        stride += abs(pace) / look.stride * dt
        walk += (clamp(abs(pace) / (0.4 * look.pace)) - walk) * share(9, dt)

        let isHome = abs(x - home) < 0.02
        let social = plan == .greet || plan == .thank || (plan == .stand && near)
        if social, engaged < 0.3, abs(gap) > 0.15 { side = gap < 0 ? -1 : 1 }
        if plan == .work { side = person.workplace.facing }
        turn += clamp(side - turn, -dt / 0.16, dt / 0.16)
        let works = plan == .work && isHome && hop == nil && abs(turn - side) < 0.01
        engaged = clamp(engaged + (works ? dt : -dt) / 1.1)
        if engaged > 0.9 {
            let (period, share) = person.stroke, before = (worked / period - share).rounded(.down)
            worked += dt
            let now = (worked / period - share).rounded(.down)
            // Every second stroke of a quick trade is enough for the ear.
            if now > before, period > 2 || Int(now) % 2 == 0 { strokes += 1 }
        }

        func ease(_ value: inout Double, _ on: Bool, _ seconds: Double) { value = clamp(value + (on ? dt : -dt) / seconds) }
        let free = engaged < 0.05
        ease(&waving, plan == .greet && left > 0.5 && free, 0.42)
        ease(&thanking, plan == .thank && left > 0.7 && left < 2.6 && free, 0.55)
        talkLeft = max(0, talkLeft - dt)
        ease(&talking, talkLeft > 0, 0.3)
        ease(&sees, abs(gap) < 3 && abs(miner.y) < 2, 0.4)
        let goal = engaged > 0.4 && sees < 0.5 ? Point(1, 0.5) : Point(gap * turn < 0 ? -0.6 : 1, 0.1 * sin(time * 0.7))
        gaze += (goal - gaze) * share(6, dt)
        blink -= dt
        if blink < -0.14 { blink = 1.5 + 3 * chance() }

        hair.step(toward: -abs(pace) * 0.35, dt)
        cloth.step(toward: -abs(pace) * 0.30 + 0.03 * sin(time * 1.3), dt)
        followArms(dt)
    }

    // MARK: Pose

    /// The joints of one moment, for an adult of height 1.0 facing right.
    struct Pose {
        var hips = Point.zero
        var lean = 0.0
        var nod = 0.0
        var near = Point.zero, far = Point.zero
        var nearHand = Hand.relaxed, farHand = Hand.relaxed
        /// 1 while the hand is closed round something, so that it sits square on the handle.
        var nearHolds = 0.0, farHolds = 0.0
        var nearHandle = 0.0, farHandle = 0.0
        /// 1 with the palm turned to be seen, for a wave.
        var palm = 0.0
        var task = Task()

        func chest(_ p: Point) -> Point { back(p) }

        /// `chest` for many points.
        var back: Back { Back(hips: hips, way: Turn(lean)) }
        struct Back {
            fileprivate let hips: Point, way: Turn
            func callAsFunction(_ p: Point) -> Point { hips + way(p - Villager.hips) }
        }
    }

    static let hips = Point(0, -196)
    static let shoulders = (near: Point(-9, -301), far: Point(17, -299))
    static let arm = (upper: 56.0, lower: 62.0)
    /// Beyond this an arm is nearly straight and the elbow would snap.
    static let easyReach = 109.0

    /// Slows a hand down as the arm gets straight.
    static func soft(_ arm: Point) -> Point {
        let far = length(arm), spare = 6.0
        return far <= easyReach ? arm : arm * ((easyReach + spare * tanh((far - easyReach) / spare)) / far)
    }

    private func easing(_ t: Double) -> Double { ramp(0, 1, t) }

    var pose: Pose { pose(shapesHands: true) }

    /// Without the shapes of the hands it is cheaper, and they do not matter for where the arms go.
    private func pose(shapesHands: Bool) -> Pose {
        var pose = Pose()
        let swing = 2 * .pi * stride, breath = sin(time * 1.9)
        let still = 1 - walk, w = easing(waving), b = easing(thanking), talk = easing(talking)
        let pick = ramp(0.5, 1, engaged), touch = ramp(0, 0.5, engaged)
        let task = person.task(worked), laid = person.laidDown
        pose.task = task
        pose.task.tool = .mix(laid.tool, task.tool, pick)
        if let second = task.second { pose.task.second = .mix(laid.second ?? second, second, pick) }

        // The weight shifts from foot to foot, and rises and falls twice in each stride.
        let sway = 3 * sin(time * 0.61) * still * (1 - touch)
        let jump = look.thanks == .jump ? b * abs(sin(time * 7)) * 16 : 0
        let sit = look.isSeated ? 62.0 : 0
        pose.hips = Self.hips + Point(sway - (look.thanks == .bow ? 10 * b : 0), sit + walk * (2.5 + 3 * cos(swing * 2)) + task.crouch * pick - jump)
        pose.lean = look.stoop + task.lean * pick + 0.03 * walk + 0.008 * breath - 0.02 * w
        // Nobody can reach a bench with a straight back.
        pose.lean += 0.26 * ramp(0.1, 0.5, engaged) * (1 - pick)
        pose.nod = -0.6 * look.stoop + task.nod * pick + 0.02 * sin(time * 0.9) + 0.03 * talk * sin(time * 5.1) - 0.05 * w
        switch look.thanks {
        case .bow: pose.lean += 0.52 * b; pose.nod += 0.10 * b
        case .heart: pose.lean += 0.12 * b; pose.nod += 0.10 * b
        case .jump: pose.nod -= 0.08 * b
        }

        // Empty hands. They hang from the shoulders and swing against the legs.
        func hang(_ shoulder: Point, _ step: Double) -> Point {
            let a = (84 - 3 * step * walk) * degrees - 0.30 * walk * step - 0.012 * breath
            return pose.chest(shoulder) + Point(cos(a), sin(a)) * (102 - 6 * walk)
        }
        let step = cos(swing)
        var near = hang(Self.shoulders.near, -step), far = hang(Self.shoulders.far, step)
        let calm = easing(clamp(1 - walk * 1.6))
        switch look.stance {
        case .easy: break
        case .folded:
            near = lerp(near, pose.chest(Point(24, -226 + breath)), calm); far = lerp(far, pose.chest(Point(33, -230 + breath)), calm)
        case .behind:
            near = lerp(near, pose.chest(Point(-24, -212 + breath)), calm); far = lerp(far, pose.chest(Point(-10, -214 + breath)), calm)
        case .hip:
            near = lerp(near, pose.chest(Point(6 * look.girth, -226)), calm)
        }
        if look.rolls {
            // The hands push the rims of the wheels.
            let push = Point(6 + 20 * sin(swing), -158 + 5 * cos(swing))
            near = lerp(pose.chest(Point(26, -230 + breath)), push + Point(0, sit * 0.2), walk)
            far = lerp(pose.chest(Point(36, -232 + breath)), push + Point(12, sit * 0.2), walk)
        }

        // Free hands go round the shoulder in an arc, the way arms do, and not straight through the body.
        let shoulders = (near: pose.chest(Self.shoulders.near), far: pose.chest(Self.shoulders.far))
        func arc(_ shoulder: Point, _ a: Point, _ b: Point, _ t: Double) -> Point {
            if t == 0 { return a }
            let one = a - shoulder, two = b - shoulder
            let angle = lerp(atan2(one.y, one.x), atan2(two.y, two.x), t)
            return shoulder + Point(cos(angle), sin(angle)) * lerp(length(one), length(two), t)
        }

        // Talking: the far hand opens and turns with the words.
        let say = talk * (1 - touch) * (1 - w) * (1 - b)
        far = arc(shoulders.far, far, pose.chest(Point(66 + 5 * sin(time * 2.7), -250 + 7 * sin(time * 3.4))), say)
        if shapesHands { pose.farHand = pose.farHand.mixed(.open, say * 0.7) }

        // Waving, from the elbow: the hand stays beside the head and rocks.
        let rock = sin(time * 9.5)
        near = arc(shoulders.near, near, pose.chest(Point(87 + 11 * rock, -351 + 3 * abs(rock))), w)
        if shapesHands { pose.nearHand = pose.nearHand.mixed(.open, w) }
        pose.palm = w

        switch look.thanks {
        case .bow:
            near = arc(shoulders.near, near, pose.chest(Point(29, -226)), b); far = arc(shoulders.far, far, pose.chest(Point(36, -228)), b)
            if shapesHands { pose.nearHand = pose.nearHand.mixed(.flat, b); pose.farHand = pose.farHand.mixed(.flat, b) }
        case .heart:
            near = arc(shoulders.near, near, pose.chest(Point(27, -276)), b)
            if shapesHands { pose.nearHand = pose.nearHand.mixed(.flat, b) }
        case .jump:
            near = arc(shoulders.near, near, pose.chest(Point(86, -346)), b); far = arc(shoulders.far, far, pose.chest(Point(82, -384)), b)
            if shapesHands { pose.nearHand = pose.nearHand.mixed(.open, b); pose.farHand = pose.farHand.mixed(.open, b) }
            pose.palm = max(pose.palm, b)
        }

        // Work. The hands go to the tool where it lies, and then the tool goes with the hands.
        // A tool that would be out of reach comes nearer, so that the hands stay on it.
        let firm = ramp(0, 0.4, pick)
        func pulled(_ tool: Placement, _ grips: [(Point, Point)]) -> Placement {
            var tool = tool
            for _ in 0..<4 {
                for (shoulder, grip) in grips {
                    let arm = tool(grip) - shoulder, far = length(arm)
                    tool.at -= arm * (max(0, far - Self.easyReach) / (far + 1e-6) * firm)
                }
            }
            return tool
        }
        var grips: [(Point, Point)] = []
        if case .tool(let p) = task.near { grips.append((shoulders.near, p)) }
        if case .tool(let p) = task.far { grips.append((shoulders.far, p)) }
        pose.task.tool = pulled(pose.task.tool, grips)
        if case .second(let p) = task.far, let second = pose.task.second { pose.task.second = pulled(second, [(shoulders.far, p)]) }
        let tool = pose.task.tool, second = pose.task.second ?? pose.task.tool
        func hold(_ hold: Task.Hold, _ goal: Point, _ hand: Hand) -> (goal: Point, hand: Hand, holds: Double, handle: Double) {
            switch hold {
            case .tool(let p): (lerp(goal, tool(p), touch), shapesHands ? hand.mixed(.grip, touch) : hand, touch, tool.angle)
            case .second(let p): (lerp(goal, second(p), touch), shapesHands ? hand.mixed(.grip, touch) : hand, touch, second.angle)
            case .at(let p, let shape): (lerp(goal, p, touch), shapesHands ? hand.mixed(shape, touch) : hand, 0, 0)
            case .free: (goal, hand, 0, 0)
            }
        }
        (pose.near, pose.nearHand, pose.nearHolds, pose.nearHandle) = hold(task.near, near, pose.nearHand)
        (pose.far, pose.farHand, pose.farHolds, pose.farHandle) = hold(task.far, far, pose.farHand)
        return pose
    }

    /// Free hands go round the shoulder with some weight. Hands on a tool stay on it.
    private mutating func followArms(_ dt: Double) {
        let pose = pose(shapesHands: false), quick = ramp(0.35, 0.5, engaged)
        let shoulders = [pose.chest(Self.shoulders.near), pose.chest(Self.shoulders.far)]
        for (i, goal) in [pose.near, pose.far].enumerated() {
            _ = arms[i].follow(goal - shoulders[i], quick: quick, dt)
        }
    }

    /// Where an arm ends, measured from its shoulder.
    func hand(_ i: Int) -> Point { Point(cos(arms[i].angle), sin(arms[i].angle)) * arms[i].reach }
}
