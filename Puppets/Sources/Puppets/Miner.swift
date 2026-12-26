import Foundation
import GameCore

/// The main character. Call `update` once for each drawn frame, then `draw`.
///
/// Every pose is worked out for the exact moment it is drawn, so motion is smooth at any refresh rate.
/// Moves are blended by weight, so no change between them ever jumps.
public struct Miner: Sendable {
    // MARK: For the renderer

    /// Centre of the lantern, in tiles. Put the light here so that it swings with the lantern.
    public var lamp: SIMD2<Double> { lampPoint / Puppet.unitsPerTile }
    /// Strength of the lantern's light. It gutters when little is left, then goes out.
    public private(set) var lampBrightness = 1.0
    /// Tip of the pickaxe, in tiles. On the frame of a hit event this is where chips should fly from.
    public var pickTip: SIMD2<Double> { place(joints.pickTip) / Puppet.unitsPerTile }
    /// Drops and returns while the miner cannot be hurt again. Multiply the character's opacity by it.
    public private(set) var fade = 1.0
    /// Where a foot came down since the last update, in tiles, for dust and footstep sounds.
    public private(set) var footfalls: [SIMD2<Double>] = []
    /// Elara rides home in the miner's basket. Turns itself off at the surface.
    /// Whether Finn rides on her back. Setting it puts him there at once.
    /// He ducks under the cloth when she is hurt or faints, and comes out when all is well again.
    public var carriesFinn: Bool {
        get { passenger != nil }
        set {
            guard newValue != (passenger != nil) else { return }
            passenger = newValue ? Finn(at: .zero) : nil
            lift = 1
        }
    }
    /// What Finn points at from her back, in tiles.
    public var finnPointsAt: Vec2?
    /// Where to put Finn's words, in tiles, while he can be heard.
    public var finnsMouth: SIMD2<Double>? {
        guard let passenger, lift == 1, duck < 0.2 else { return nil }
        return passenger.mouthOnBack(seat: backSeat, lean: backLean) / Puppet.unitsPerTile
    }
    /// He is under the cloth, and nothing is seen of him.
    public var finnHides: Bool { passenger != nil && duck > 0.5 }
    public var finnSleeps: Bool { (passenger?.sleep ?? 0) > 0.5 }
    var passenger: Finn?
    /// Below 0 he waits on the ground until she kneels, and at 1 he is on her back.
    var lift = 1.0
    var liftedFrom = Point.zero
    /// 1 when Finn hides under the cloth.
    var duck = 0.0
    private var hideFor = 0.0
    private var jolt = 0.0
    public var carriesElara = false
    /// Sits her down, with the seat at `position` and her lower legs hanging below it. For the scenes in the village.
    public var sits = false
    /// Where Elara jumps to, in tiles.
    public var basketRim: SIMD2<Double> { placeBody(riderSeat) / Puppet.unitsPerTile }

    // MARK: State

    /// How much of each move is in the pose, from 0 to 1.
    struct Weights {
        var run = 0.0, air = 0.0, wall = 0.0, skid = 0.0, steam = 0.0
        var dig = 0.0, side = 0.0, down = 0.0, up = 0.0
        var sit = 0.0, line = 0.0, swim = 0.0, beam = 0.0
        /// In the water, whether she swims or walks on the bottom.
        var wet = 0.0
    }
    enum Direction { case side, down, up }
    /// A short move that plays over the others.
    enum Act { case hurt, wake, pickUp, shrug, cheer, showStamp, kneel, hug }

    var time = 0.0
    var origin = Point.zero
    var speed = Point.zero
    var weights = Weights()
    var facing = 1.0
    /// 1 facing right, -1 facing left, and between while turning round.
    var turn = 1.0
    var stride = 0.0
    var sinceHit = 9.0
    /// Seconds from one hit to the next, which a better pickaxe makes shorter.
    var rhythm = 0.2
    /// Seconds since the pickaxe button was pressed.
    private var sinceSwing = 9.0
    var hits = 0
    var bounced = false
    var pickOut = 0.0
    var idleTime = 0.0
    var act: (kind: Act, time: Double)?
    /// The last pose, and the one that a new short move still has to leave behind, with how much of it is left.
    var posed = Pose(), carried = Pose(), carry = 0.0
    var look = 0.0
    var blinkIn = 2.0
    var lampLit = 1.0
    private var airTime = 0.0
    private var pickHold = 0.0
    private var steadySpeed = Point.zero
    private var last: Point?
    /// How far to the right Elara or Finn is, in tiles.
    private var toFriend: Double?

    var crouch = Spring(hertz: 4.2, damping: 0.42)
    var stretch = Spring(hertz: 5, damping: 0.4)
    var kick = Spring(hertz: 9, damping: 0.45)
    var tilt = Spring(hertz: 3.4, damping: 0.5)
    var nod = Spring(hertz: 3.2, damping: 0.4)
    var lantern = Spring(hertz: 1.55, damping: 0.16)
    var hem = Spring(hertz: 2.6, damping: 0.28)
    var basket = Spring(hertz: 4, damping: 0.3)

    /// How far the waves in her hair are pulled out, or gathered up when negative.
    var curl = Spring(hertz: 2.9, damping: 0.22)

    var nearHand = Hand.relaxed, farHand = Hand.grip
    var nearSwing = Swing(), farSwing = Swing()
    /// 1 when the near hand is turned to fit what it holds.
    var fitted = 0.0
    var hook = Hook()
    /// How far the legs swing behind while she hangs on the line.
    var dangle = Spring(hertz: 1.3, damping: 0.22)
    var sinceStroke = 9.0
    var paddle = 0.0
    var bubbles: [Bubble] = []
    var breath = 0.5
    /// Height of the water's surface when her head is under it.
    var surface: Double?
    /// 0 off and 1 on.
    var helmet = 0.0
    /// How far the umbrella is open and the rocket is out, from 0 to 1.
    var umbrella = 0.0, rocket = 0.0
    var isDrifting = false, isFlying = false
    var canopy = Spring(hertz: 1.7, damping: 0.3)
    private var sinceSwim = 9.0
    private var hasStepped = false
    var beamWay = Point(1, 0)
    private var beamGoal = Point(1, 0)
    var beamHeat = 0.0

    var hair: [Chain]
    var bandEnds: [Chain]
    var sashEnds: [Chain]
    var joints = Joints()
    var smear: [(point: Point, age: Double)] = []
    var rider = Elara(riding: true)
    var lampPoint = Point.zero
    /// The ore on show in the basket.
    var load: [Ore] = []
    static let sashRoots = [Point(-22, -250), Point(-19, -250)]

    public init() {
        hair = MinerArt.locks.enumerated().map { i, lock in
            Chain(length: lock.length, links: 8, from: lock.from, to: lock.to, stiffness: (0.34, 0.010), wind: 1, seed: Double(i) * 0.7)
        }
        bandEnds = [(45.0, 170.0, 120.0), (38, 200, 130)].enumerated().map { i, band in
            Chain(length: band.0, links: 5, from: band.1, to: band.2, stiffness: (0.10, 0.01), wind: 1.7, seed: Double(i) * 2.1)
        }
        sashEnds = [(48.0, 100.0, 92.0), (40, 84, 88)].enumerated().map { i, band in
            Chain(length: band.0, links: 4, from: band.1, to: band.2, stiffness: (0.10, 0.02), wind: 0.7, seed: Double(4 + i))
        }
    }

    // MARK: Update

    /// Plays a short cheer, for buying a tool or mending part of the village.
    public mutating func cheer() { begin(.cheer) }

    /// - Parameters:
    ///   - dt: seconds since the last drawn frame.
    ///   - position: where to draw the feet, interpolated between the last two game steps.
    ///   - pack: `game.progress.pack`, and its capacity, to fill the basket.
    ///   - digging: `game.digTarget(input)`.
    ///   - rhythm: `game.progress.digInterval`.
    ///   - friend: where Elara or Finn is, so that she turns to them when she kneels.
    ///   - water: the row of the water's surface when her head is under it, from `World.waterLine`.
    ///   - hasBell: whether she owns the diving bell, and so wears a helmet in water.
    ///   - mirrorHeat: `game.mirrorHeat`.
    ///   - gear: `game.gear`, for the umbrella and the rocket.
    ///   - events: everything that happened since the last drawn frame.
    public mutating func update(
        _ dt: Double, position: Vec2, player: Player, input: Input, pack: [Ore: Int] = [:], capacity: Int = 12, digging: Cell?, rhythm: Double = 0.2, friend: Vec2? = nil,
        water: Double? = nil, hasBell: Bool = false, mirrorHeat: Double = 0, gear: Gear = Gear(), events: [Event]
    ) {
        footfalls.removeAll(keepingCapacity: true)
        surface = sits ? nil : water.map { $0 * Puppet.unitsPerTile }
        self.rhythm = rhythm
        (isDrifting, isFlying) = (gear.isDrifting && !sits, gear.isFlying && !sits)
        for event in events { react(to: event, input, isDigging: digging != nil) }
        if mirrorHeat > 0 { beamGoal = Self.beam(input) }
        beamHeat = mirrorHeat
        if player.position.y <= 0.01 { carriesElara = false }
        fillBasket(pack, capacity)

        let start = last ?? Point(position.x, position.y), end = Point(position.x, position.y)
        last = end
        toFriend = friend.map { $0.x - position.x }
        let direction: Direction? = digging != nil || sinceSwing < 0.2
            ? (max(abs(input.move.x), abs(input.move.y)) <= 0.35 || abs(input.move.x) >= abs(input.move.y) ? .side : input.move.y > 0 ? .down : .up) : nil
        // Small inner steps of nearly equal length keep the hair the same at every refresh rate.
        let count = max(1, Int((min(dt, 0.1) * 240).rounded()))
        for i in 1...count {
            origin = lerp(start, end, Double(i) / Double(count)) * Puppet.unitsPerTile
            step(min(dt, 0.1) / Double(count), player, input, direction, hasBell)
        }

        let low = player.lampLeft < 12 ? 0.80 + 0.12 * sin(time * 9.1) + 0.08 * sin(time * 23.7) : 1 + 0.012 * sin(time * 8.3)
        lampBrightness = lampLit * low
        shapeHands(min(dt, 0.1))
        fade = player.invulnerable > 0 ? 0.72 + 0.28 * cos(player.invulnerable * 2 * .pi * 5) : 1
    }

    private mutating func react(to event: Event, _ input: Input, isDigging: Bool) {
        switch event {
        case .hit, .broke, .smashed:
            strike(bounced: false)
        case .tooHard:
            strike(bounced: true)
        case .jumped:
            stretch.velocity += 2.6
            crouch.value = 26
        case .landed(let speed):
            crouch.velocity += 90 + 75 * min(speed, 16)
            stretch.velocity -= 0.10 * speed
            nod.velocity += 0.25 * speed
            lantern.velocity += 0.10 * speed
            basket.velocity += 30 * speed
            curl.velocity += 0.2 * min(speed, 14)
        case .collected:
            basket.velocity += 220
        case .packFull:
            begin(.shrug)
        case .found(.stamp):
            begin(.showStamp)
        case .found(.elara):
            begin(.kneel)
        case .found(.finn):
            begin(.hug)
        case .found(.ability), .found(.letter), .found(.keepsake), .found(.pebble), .gateOpened, .springReturned:
            begin(.cheer)
        case .swung:
            sinceSwing = 0
            // Into rock the hits set the time. In the air it comes down at once.
            if !isDigging { sinceHit = rhythm - 0.075 }
        case .struck, .turned:
            strike(bounced: true)
        case .hurt:
            begin(.hurt)
            tilt.velocity -= 6
        case .fainted:
            begin(.wake)
        case .steamLift, .launched:
            stretch.velocity += 3
        case .stomped:
            crouch.velocity += 900
            lantern.velocity += 2
        case .rose:
            begin(.cheer)
        case .found(.treasure):
            begin(.cheer)
        case .sealBroken:
            begin(.cheer)
        case .grappled:
            stretch.velocity += 2
            hook.age = 0
        case .grappleMissed:
            hook = Hook(goal: Self.aim(input, facing: facing), age: 0, missed: true)
        case .splashed(let speed):
            crouch.velocity += 20 * clamp(speed, 0, 10)
            curl.velocity -= 0.15 * clamp(speed, 0, 10)
            blow(3 + Int(clamp(speed, 0, 9)), from: origin + Point(0, -190), spread: 70)
        case .swam:
            stretch.velocity += 1.6
            sinceStroke = 0
            blow(3, from: place(joints.nearArm.end), spread: 14)
        case .surfaced:
            // Water flies out of her hair.
            curl.velocity += 1.6
        case .sealLit, .poured, .boulderLoosened, .boulderLanded, .nurseryOpened, .reached, .lampOut, .creature, .earned, .healed, .exploded, .putBack, .lit, .tideTurned, .bloomed, .obeyed, .handedPebble, .rang, .misheard, .sungBack:
            break
        }
    }

    /// Shows more lumps as the pack fills, with the best ore on top.
    private mutating func fillBasket(_ pack: [Ore: Int], _ capacity: Int) {
        let total = pack.values.reduce(0, +)
        let shown = min((total * MinerArt.load.count + capacity - 1) / max(capacity, 1), MinerArt.load.count)
        let kinds = Ore.allCases.filter { pack[$0, default: 0] > 0 }
        load = (0..<shown).map { kinds[min($0 * kinds.count / shown, kinds.count - 1)] }
    }

    /// Starts a short move from whatever pose the last one had reached.
    private mutating func begin(_ kind: Act) {
        act = (kind, 0)
        // She wakes already sitting down, while the screen is dark.
        (carried, carry) = (posed, kind == .wake ? 0 : 1)
    }

    private mutating func strike(bounced: Bool) {
        // Breaking a tile arrives as one event, so a hit never counts twice.
        sinceHit = 0
        smear.removeAll(keepingCapacity: true)
        hits += 1
        self.bounced = bounced
        kick.velocity -= bounced ? 16 : 9
        lantern.velocity += hits % 2 == 0 ? -1 : 1.6
    }

    private mutating func step(_ dt: Double, _ player: Player, _ input: Input, _ direction: Direction?, _ hasBell: Bool) {
        time += dt
        sinceHit += dt
        sinceSwing += dt
        speed = Point(player.velocity.x, player.velocity.y)
        let kneels = act.map { $0.kind == .kneel || $0.kind == .hug && $0.time > 0 } ?? false
        facing = if act?.kind == .pickUp { liftedFrom.x > origin.x ? -1 : 1 } else if kneels, let toFriend { toFriend < 0 ? -1 : 1 } else { player.facing }
        turn += clamp(facing - turn, -dt / 0.055, dt / 0.055)
        airTime = player.grounded || sits ? 0 : airTime + dt
        lampLit += ((player.lampLeft > 0 ? 1 : 0) - lampLit) * share(5, dt)

        let pace = abs(speed.x), forward = speed.x * facing
        let moving = pace > 0.25 && player.grounded && !sits
        // Falling into the tile she just dug, she stays ready for the next one.
        let digs = beamHeat == 0 && !sits && (direction != nil || sinceHit < (player.grounded ? 0.16 : 0.45))
        func blend(_ value: inout Double, _ on: Bool, _ rate: Double) { value += ((on ? 1 : 0) - value) * share(rate, dt) }
        blend(&weights.run, moving, 16)
        blend(&weights.air, airTime > 0.03, player.grounded ? 26 : 20)
        blend(&weights.wall, player.wall != 0 && Double(player.wall) * facing > 0 && !player.grounded && !player.isSwimming && player.line == nil, 16)
        blend(&weights.skid, moving && forward < -0.8, 22)
        blend(&weights.steam, !player.grounded && speed.y < -12.2 && player.line == nil || weights.steam > 0.3 && speed.y < 1, 12)
        weights.sit = !hasStepped ? (sits ? 1 : 0) : weights.sit + ((sits ? 1 : 0) - weights.sit) * share(7, dt)
        hasStepped = true
        blend(&weights.line, player.line != nil, player.line != nil ? 45 : 16)
        let swims = player.isSwimming && !sits
        blend(&weights.swim, swims && !player.grounded && player.line == nil, 9)
        blend(&weights.wet, swims, swims ? 7 : 4)
        blend(&weights.beam, beamHeat > 0, 14)
        // It stays on for a moment, so that bobbing at the surface does not put it on and off.
        sinceSwim = swims ? 0 : sinceSwim + dt
        helmet += clamp((sinceSwim < 0.5 && hasBell ? 1 : 0) - helmet, -dt / 0.2, dt / 0.16)
        beamWay += (beamGoal - beamWay) * share(14, dt)
        blend(&weights.dig, digs, digs ? 34 : 11)
        if let direction {
            blend(&weights.side, direction == .side, 26)
            blend(&weights.down, direction == .down, 26)
            blend(&weights.up, direction == .up, 26)
        }
        pickHold = digs ? 0.7 : max(0, pickHold - dt)
        pickOut += clamp((pickHold > 0 ? 1 : 0) - pickOut, -dt / 0.2, dt / 0.05)

        if pace > 0.1 {
            let before = stride
            stride += Self.cadence(max(pace, 0.6)) * dt * (forward < -0.1 ? -1 : 1)
            if moving, (before * 2).rounded(.down) != (stride * 2).rounded(.down) {
                let ahead = Point(facing * Self.reachAhead(pace), 0)
                footfalls.append((origin + ahead) / Puppet.unitsPerTile)
                curl.velocity += 0.35 + 0.16 * min(pace, 5)
                jolt = 0.25 + 0.07 * min(pace, 5)
            }
        }
        let still = pace < 0.1 && player.grounded && !digs && act == nil
        idleTime = still ? idleTime + dt : 0
        let goal = still ? clamp(input.move.y, -1, 1) : 0
        look += (goal - look) * share(9, dt)

        if let current = act {
            // Finding something is worth a pause, but the player can always walk out of it.
            let busy = moving || digs || !player.grounded, away = abs(toFriend ?? 0)
            let left = [.cheer, .showStamp, .kneel, .hug, .wake, .pickUp].contains(current.kind) && current.time > 0.25 && busy
            // She stops before she kneels to Finn, and if she has walked past him she holds her arms out until he gets there.
            let waits = current.kind == .hug && away < 2.5 && (current.time == 0 ? busy : current.time > 0.6 && away > 0.5)
            act = (current.kind, current.time + dt * (left ? 5 : waits ? 0 : 1))
            if act!.time > current.kind.duration { act = nil }
        }
        carry = max(0, carry - dt / 0.22)
        blinkIn -= dt
        if blinkIn < -0.14 { blinkIn = 1.4 + 3.1 * (sin(time * 91.7) + 1) / 2 }

        // Smoothing first makes the push from speeding up the same at every refresh rate.
        let push = (speed - steadySpeed) * 60
        steadySpeed += (speed - steadySpeed) * share(60, dt)
        crouch.step(dt)
        curl.step(toward: clamp(speed.y * -0.008, -0.10, 0.06) * weights.air, dt)
        stretch.step(dt)
        kick.step(dt)
        basket.step(dt)
        tilt.step(toward: clamp(push.x * facing / 60, -1, 1) * 0.20, dt)
        nod.step(toward: clamp(-speed.y * 0.012, -0.18, 0.18) * weights.air, dt)
        lantern.step(toward: clamp(-speed.x * turn * 0.075 - push.x * facing * 0.004, -0.75, 0.75) + 0.035 * sin(time * 1.7), dt)
        hem.step(toward: clamp(forward * 0.05, -0.5, 0.5) + clamp(speed.y * 0.02, -0.25, 0.35) - 0.6 * weights.steam + weights.wet * 0.3 * sin(time * 1.5), dt)
        updateHook(player, dt)
        updateSwimming(player, dt)
        updateFlight(dt)

        solve(pose(), dt)
        follow(dt)
    }

    /// Kneels with her back to Finn, so that he can climb on, once he has had his hug, is close and she has her hands free.
    /// - Returns: whether he is hers to draw from now on.
    public mutating func take(_ finn: Finn) -> Bool {
        guard finn.wantsUp, let place = last, abs(finn.position.x - place.x) < 0.7, abs(finn.position.y - place.y) < 0.3,
              act == nil, weights.run < 0.1, weights.air < 0.1, weights.dig < 0.1 else { return false }
        passenger = finn
        lift = -0.55
        begin(.pickUp)
        liftedFrom = Point(finn.position.x, finn.position.y) * Puppet.unitsPerTile
        return true
    }

    private mutating func carry(_ dt: Double) {
        guard passenger != nil else { return }
        lift = min(1, lift + dt / 0.75)
        let isHurt = act?.kind == .hurt || act?.kind == .wake || lampLit < 0.5 || rocket > 0.3
        hideFor = isHurt ? 1.4 : max(0, hideFor - dt)
        duck += clamp((hideFor > 0 ? 1 : 0) - duck, -dt / 0.5, dt / 0.12)
        let seat = backSeat, shoulder = seat + Point(0, -57)
        let points = duck > 0 ? nil : finnPointsAt.map { Point($0.x, $0.y) * Puppet.unitsPerTile - shoulder }
        passenger!.rideOnBack(dt, facing: turn, jolt: jolt, cheers: act?.kind == .cheer || act?.kind == .showStamp || weights.steam > 0.5,
                              points: points, wakes: hideFor > 0 || digs(with: weights.dig), lifted: lift < 1)
        jolt = 0
    }
    /// Nobody sleeps through that.
    private func digs(with weight: Double) -> Bool { weight > 0.5 }

    /// Moves everything that trails behind the body.
    private mutating func follow(_ dt: Double) {
        let lift = speed.y > 0 ? 620.0 : 170
        let air = Point(-speed.x * 640, lerp(-speed.y * lift, -14000, weights.steam))
        let wet = weights.wet, head = head, body = body
        for i in hair.indices {
            // Under the helmet her hair comes out at the collar.
            let root = lerp(MinerArt.locks[i].root, Point(-34 + 4 * Double(i), 0), ramp(0.2, 0.9, helmet))
            hair[i].step(root: head(root), tilt: joints.headAngle, facing: turn, air: air, stretch: (1 + curl.value) * lerp(1, 0.8, helmet), water: wet, time: time, dt)
        }
        for i in bandEnds.indices {
            bandEnds[i].step(root: head(MinerArt.headband[0]), tilt: joints.headAngle, facing: turn, air: air, water: wet, time: time * lerp(1.7, 1, wet), dt)
        }
        for i in sashEnds.indices {
            sashEnds[i].step(root: body(Self.sashRoots[i]), tilt: 0, facing: turn, air: air, water: wet, time: time, dt)
        }
        let swinging = weights.dig > 0.5 && pickOut > 0.9 && ((rhythm - 0.07)...(rhythm + 0.005)).contains(sinceHit)
        for i in smear.indices { smear[i].age += dt }
        smear.removeAll { $0.age > 0.05 }
        if swinging { smear.append((place(joints.pickTip), 0)) }
        lampPoint = place(joints.lamp)
        if carriesElara { rider.ride(dt) }
        carry(dt)
    }
}

extension Miner.Act {
    var duration: Double {
        switch self {
        case .hurt: 0.55
        case .shrug: 0.7
        case .cheer: 1.1
        case .showStamp: 1.5
        case .kneel: 2.1
        case .hug: 2.9
        case .wake: 2.4
        case .pickUp: 1.75
        }
    }
}
