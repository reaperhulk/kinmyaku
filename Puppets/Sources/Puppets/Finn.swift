import Foundation
import GameCore

/// Finn, a toddler. He plays on the floor beside his bear until he sees the miner, then gets up and
/// toddles over with his arms out for a hug. Keep him for as long as his room is on screen:
/// he follows the miner about the room, waves when she leaves, and goes back to his bear.
/// Call `update` once for each drawn frame, then `draw`.
public struct Finn: Sendable {
    /// Where a foot came down since the last update, in tiles, for small footstep sounds.
    public private(set) var footfalls: [SIMD2<Double>] = []
    /// The middle of the ground under his feet, in tiles. Pass it to `miner.update` as `friend`.
    public var position: Vec2 { Vec2(x, floor) }

    enum Arms: CaseIterable { case rest, balance, reach, up, wave, clap, hug, floor, pat, hold, point }

    var time: Double
    var x: Double
    let floor: Double
    let home: Double
    private let room: ClosedRange<Double>
    private var pace = 0.0
    private var walks = false
    private var hugging: Double?
    private var isFound = false
    private var facing = 1.0
    private var seen = 0.0
    private var alone = 9.0
    private var plop = 0.0
    private var walked = 0.0
    private var together = 0.0
    private var reachesFor = 0.0

    /// Whole numbers are steps of the same foot.
    var stride = 0.0
    var walk = 0.0
    /// 1 sitting on the floor, 0 standing.
    var sit = 1.0
    var turn = 1.0
    var arms: [Arms: Double] = [.rest: 1]
    /// The left hand, then the right.
    var hands = [Follower(), Follower()]
    var elbows = [1.0, -1.0]
    var smile = 0.0
    var cuddle = 0.0
    var look = Point.zero
    var blinkIn = 1.0
    var lean = Spring(hertz: 1.9, damping: 0.32)
    var bounce = Spring(hertz: 3.2, damping: 0.3)
    var curls = Spring(hertz: 3.6, damping: 0.22)
    var bear = Spring(hertz: 2.2, damping: 0.2)
    /// From his shoulder to what he shows somebody, one unit long.
    var pointWay = Point(1, 0)
    /// Which way his face is turned. On somebody's back it can look behind them.
    var gazeTurn = 1.0
    /// 1 fast asleep.
    var sleep = 0.0
    private var calm = 0.0
    private var hasHugged = false

    /// - Parameters:
    ///   - position: the middle of the floor of the tile where the game hides him.
    ///   - room: how far left and right he may walk, in tiles. The nursery is open 3.5 tiles to each side.
    public init(at position: Vec2, room: ClosedRange<Double>? = nil) {
        x = position.x
        home = position.x
        floor = position.y
        self.room = room ?? (position.x - 2.9)...(position.x + 2.9)
        time = position.x.truncatingRemainder(dividingBy: 10)
    }

    /// Call when the game sends `.found(.finn)`.
    public mutating func found() {
        isFound = true
        hugging = 0
    }

    /// - Parameter miner: where the miner is drawn.
    public mutating func update(_ dt: Double, miner: Vec2) {
        footfalls.removeAll(keepingCapacity: true)
        let dt = min(dt, 0.1), count = max(1, Int((dt * 240).rounded()))
        for _ in 0..<count { step(dt / Double(count), miner) }
    }

    /// Riding on somebody's shoulders. `jolt` is how hard a step of theirs landed since the last call.
    mutating func ride(_ dt: Double, facing: Double, looking: Point, jolt: Double, waving: Bool, walking: Bool) {
        time += dt
        turn = facing
        gazeTurn = facing
        bounce.velocity += jolt
        curls.velocity += 4 * jolt
        let mood = sin(time * 0.62)
        let now: Arms = if waving { .up } else if walking { .hold } else if mood > 0.72 { .up } else if mood < -0.86 { .clap } else { .hold }
        if now == .up, sin(time * 9) > 0.99 { bounce.velocity -= 0.5 }
        for arm in Arms.allCases { arms[arm, default: 0] += ((arm == now ? 1 : 0) - arms[arm, default: 0]) * share(8, dt) }
        smile += ((now == .hold ? 0.82 : 1) - smile) * share(5, dt)
        look += (looking - look) * share(5, dt)
        blinkIn -= dt
        if blinkIn < -0.13 { blinkIn = 1.2 + 2.6 * (sin(time * 77.3) + 1) / 2 }
        bounce.step(dt)
        curls.step(dt)
        moveArms(dt)
    }

    /// She has found him since this one was made.
    var wasMet: Bool { isFound }
    var bearPlace: Vec2 { Vec2(home, floor) }
    /// He has had his hug and would like to come along.
    var wantsUp: Bool { isFound && hasHugged && hugging == nil }

    /// Tied on somebody's back. Long quiet walks put him to sleep.
    /// - Parameters:
    ///   - jolt: how hard a step landed since the last call.
    ///   - points: from him to what he points at.
    ///   - lifted: he is on his way up or down.
    mutating func rideOnBack(_ dt: Double, facing: Double, jolt: Double, cheers: Bool, points: Point?, wakes: Bool, lifted: Bool) {
        time += dt
        (turn, sit, walk, cuddle) = (facing, 0, 0, 0)
        bounce.velocity += jolt * 0.7
        curls.velocity += 3 * jolt
        calm = points != nil || cheers || wakes || lifted ? 0 : calm + dt
        // Nearly half a minute awake, then a nap for as long as nothing happens.
        sleep += ((calm > 25 ? 1 : 0) - sleep) * share(calm > 25 ? 0.9 : 6, dt)
        if let points {
            pointWay = points / max(length(points), 1e-6)
            if sin(time * 7) > 0.99 { bounce.velocity -= 0.35 }
        }
        let ahead: Double = if let points, abs(points.x) > 40 { points.x < 0 ? -1 : 1 } else { facing < 0 ? -1 : 1 }
        gazeTurn += clamp(ahead - gazeTurn, -dt / 0.12, dt / 0.12)
        let mood = sin(time * 0.53)
        let now: Arms = if lifted { .up } else if points != nil { .point } else if cheers { .up } else if sleep < 0.1, mood > 0.86 { .clap } else { .hold }
        for arm in Arms.allCases { arms[arm, default: 0] += ((arm == now ? 1 : 0) - arms[arm, default: 0]) * share(8, dt) }
        smile += ((sleep > 0.3 ? 0 : now == .hold ? 0.55 : 1) - smile) * share(5, dt)
        look += ((points != nil ? Point(1, clamp(pointWay.y, -1, 1)) : Point(0.6 + 0.4 * sin(time * 0.7), -0.2 + 0.4 * sin(time * 0.41))) - look) * share(5, dt)
        blinkIn -= dt
        if blinkIn < -0.13 { blinkIn = sleep > 0.4 ? -0.05 : 1.2 + 2.6 * (sin(time * 77.3) + 1) / 2 }
        if sleep > 0.4 { blinkIn = -0.05 }
        bounce.step(dt)
        curls.step(dt)
        moveArms(dt)
    }

    /// The hands follow their goals with a little weight, so that a change of mind never makes them jump.
    private mutating func moveArms(_ dt: Double) {
        for (i, which) in [-1.0, 1].enumerated() {
            hands[i].step(toward: handGoal(which), dt)
            elbows[i] += (elbowGoal(which) - elbows[i]) * share(9, dt)
        }
    }

    private mutating func step(_ dt: Double, _ miner: Vec2) {
        time += dt
        let gap = miner.x - x, sees = abs(gap) < 5 && abs(miner.y - floor) < 1.6
        seen = sees ? seen + dt : 0
        alone = sees ? 0 : alone + dt

        // Until he is found he stays near his spot, so that the hug happens where the game expects it.
        let limits = isFound ? room : max(room.lowerBound, home - 0.3)...min(room.upperBound, home + 0.3)
        let beside = miner.x - (gap < 0 ? -1 : 1) * (hugging == nil ? 0.42 : 0.31)
        let goal = clamp(sees ? beside : home, limits.lowerBound, limits.upperBound)
        let left = goal - x
        let wantsToWalk = sees ? seen > 0.45 : alone > 2.2
        if walks ? abs(left) < 0.03 : abs(left) > (hugging == nil ? 0.16 : 0.06) { walks.toggle() }
        plop = max(0, plop - dt)
        let sits = plop > 0.35 || (!sees && alone > 2.2 && abs(home - x) < 0.2)
        // Getting up takes a toddler a moment.
        let before = sit
        sit = clamp(sit + (sits ? dt / 0.35 : seen > 0.35 || alone < 2.2 || abs(home - x) >= 0.2 ? -dt / 0.75 : 0))
        if before < 1, sit == 1 { bounce.velocity -= 1.3; curls.velocity += 4 }

        let steps = walks && wantsToWalk && sit < 0.12 && plop == 0
        let speed = steps ? (left < 0 ? -1 : 1) * 0.58 * clamp(abs(left) / 0.22, 0.3, 1) : 0
        let faster = speed - pace
        pace += faster * share(7, dt)
        x += pace * dt
        lean.step(toward: clamp(faster * 0.10, -0.12, 0.12) + pace * 0.05, dt)
        walk += ((abs(pace) > 0.12 ? 1 : 0) - walk) * share(12, dt)
        if abs(pace) > 0.05 {
            let old = stride
            stride += max(abs(pace), 0.25) / Self.strideLength * dt
            if (old * 2).rounded(.down) != (stride * 2).rounded(.down) {
                footfalls.append(SIMD2(x, floor))
                curls.velocity += 1.6
            }
            walked += abs(pace) * dt
            // Now and then a long walk ends on his bottom. He thinks it is funny.
            if isFound, walked > 1.5, abs(left) > 0.5 { plop = 1.5; walked = 0 }
        } else if abs(left) < 0.1 { walked = 0 }

        if sees { facing = gap < 0 ? -1 : 1 } else if walks { facing = left < 0 ? -1 : 1 }
        turn += clamp(facing - turn, -dt / 0.09, dt / 0.09)
        gazeTurn = turn

        let close = abs(gap) < 0.62 && abs(miner.y - floor) < 0.4 && sit < 0.2
        // The hug waits for him if she has walked past, and is off if she leaves.
        if let t = hugging, t > 2.4 { hasHugged = true }
        if let t = hugging { hugging = t > 2.4 || abs(gap) > 2.5 ? nil : close ? t + dt : 0 }
        together = close ? together + dt : 0
        let hugs = hugging != nil && close
        cuddle += ((hugs ? 1 : 0) - cuddle) * share(7, dt)
        reachesFor = miner.x
        gesture(dt, sees: sees, close: close, hugs: hugs, far: isFound && sees && !walks && abs(gap) > 1)
    }

    private mutating func gesture(_ dt: Double, sees: Bool, close: Bool, hugs: Bool, far: Bool) {
        let excited = sees && !hugs && sit < 0.1 && walk < 0.3
        // Little jumps that never quite leave the ground.
        if excited, sin(time * 9) > 0.995 { bounce.velocity -= 0.9; curls.velocity += 3 }
        let pats = !sees && sit > 0.9 && sin(time * 0.7) > 0.35
        if pats, sin(time * 8) > 0.99 { bear.velocity += 0.25 }

        let now: Arms = if sit > 0.12, sit < 0.88 { .floor }
            else if plop > 0 { .clap }
            else if hugs { .hug }
            else if walk > 0.4 { sees && abs(reachesFor - x) < 1 ? .reach : .balance }
            else if far { .wave }
            else if close, !isFound || together < 0.8 { .reach }
            else if close { isFound && together > 4 && sin(time * 0.8) > 0 ? .clap : .up }
            else if sees, sit < 0.12 { .reach }
            else if pats { .pat }
            else { .rest }
        for arm in Arms.allCases { arms[arm, default: 0] += ((arm == now ? 1 : 0) - arms[arm, default: 0]) * share(8, dt) }

        let happy = sees || plop > 0 ? 1.0 : 0.25 + 0.25 * sin(time * 0.5)
        smile += (happy - smile) * share(6, dt)
        let gaze = sees ? Point(1, close ? -1 : -0.35) : Point(pats ? -0.9 : sin(time * 0.43), 0.35 + 0.5 * sin(time * 0.31))
        look += (gaze - look) * share(6, dt)
        blinkIn -= dt
        if blinkIn < -0.13 { blinkIn = 1.2 + 2.6 * (sin(time * 77.3) + 1) / 2 }
        bounce.step(dt)
        curls.step(toward: -pace * turn * 0.25, dt)
        bear.step(dt)
        moveArms(dt)
    }
}
