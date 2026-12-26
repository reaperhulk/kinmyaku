import Foundation

/// The animals of the mountain. Most are harmless: they flee, hide, follow or show off.
/// Five can hurt, for one heart at most, and each shows it well beforehand. The penguin only shoves.
///
/// They are placed from the mountain's seed and never saved: a loaded game finds them back at home.
public enum CreatureKind: UInt8, Sendable, CaseIterable {
    case piglet, bat, tanuki
    case newt, penguin, fox
    case scorpion, scarab, jerboa
    case echidna, frilledLizard, meerkat
    case puffer, seal, hermitCrab

    public enum Home: Sendable { case floor, ceiling, water }

    public var layer: Layer { Layer(rawValue: Int(rawValue) / 3)! }

    public var home: Home {
        switch self {
        case .bat: .ceiling
        case .puffer, .seal: .water
        default: .floor
        }
    }

    /// Touching it at the wrong moment costs a heart.
    public var canHurt: Bool { self == .piglet || self == .newt || self == .scorpion || self == .echidna || self == .puffer }

    /// Half its width, and its height, in tiles.
    public var size: Vec2 {
        switch self {
        case .piglet: Vec2(0.30, 0.42)
        case .bat: Vec2(0.20, 0.35)
        case .tanuki: Vec2(0.27, 0.55)
        case .newt: Vec2(0.36, 0.22)
        case .penguin: Vec2(0.20, 0.62)
        case .fox: Vec2(0.30, 0.48)
        case .scorpion: Vec2(0.30, 0.30)
        case .scarab: Vec2(0.26, 0.34)
        case .jerboa: Vec2(0.14, 0.38)
        case .echidna: Vec2(0.28, 0.34)
        case .frilledLizard: Vec2(0.32, 0.45)
        case .meerkat: Vec2(0.14, 0.56)
        case .puffer: Vec2(0.24, 0.40)
        case .seal: Vec2(0.42, 0.34)
        case .hermitCrab: Vec2(0.22, 0.34)
        }
    }

    /// How many live in its layer when there is room.
    var count: Int {
        switch self {
        case .piglet, .newt, .scorpion, .echidna: 6
        case .bat, .scarab, .meerkat: 9
        case .puffer: 5
        case .seal: 3
        default: 7
        }
    }
}

/// What a creature lets the player notice, for sounds and pictures.
public enum CreatureAct: UInt8, Sendable, CaseIterable {
    /// It has seen the player.
    case notice
    /// It does its own thing: charges, hides, puffs up, runs.
    case act
    /// It calms down.
    case settle
    /// It ran into the player.
    case bump
}

public struct Creature: Sendable, Equatable {
    /// Calm, then noticing, acting and settling, then calm again. What acting means depends on the kind.
    public enum Mood: UInt8, Sendable { case calm, notice, act, settle }

    public let kind: CreatureKind
    /// Where it lives: the middle of the floor, or of the ceiling for a bat, or a point in the water.
    public let home: Vec2
    /// The middle of its feet. For a bat the top of its body, and for swimmers the middle.
    public internal(set) var position: Vec2
    public internal(set) var velocity = Vec2.zero
    public internal(set) var facing: Double
    public internal(set) var grounded = true
    public internal(set) var mood = Mood.calm
    /// Seconds in this mood.
    public internal(set) var moodTime = 0.0
    /// Seconds it has lived near the player.
    public internal(set) var age: Double
    /// True when the ground has closed over it. It is not drawn.
    public internal(set) var isGone = false

    /// Seconds until it has got over a knock from the pickaxe. First it sits there and sees stars, then it runs off.
    public internal(set) var dizzy = 0.0
    public var seesStars: Bool { dizzy > Self.flight }
    static let flight = 1.6, daze = 3.2

    /// Until this runs out it takes no notice of the player.
    var rest = 0.0
    /// What it does next while calm, and for how long.
    private var pace = 0.0
    private var idle = 0.0
    private var turns = 0
    /// Another walker that is in the way: on which side it is, and whether this one goes or waits until they are clear of each other.
    struct Meeting: Sendable, Equatable { let side: Double, goes: Bool }
    private var meeting: Meeting?
    /// Seconds since something in the way made it turn, and how long it still stands because there was no room.
    private var sinceTurn = 10.0, stand = 0.0

    init(_ kind: CreatureKind, at home: Vec2, roll: Double) {
        self.kind = kind
        self.home = home
        position = home
        facing = roll < 0.5 ? -1 : 1
        age = roll * 40
        turns = Int(roll * 997)
    }

    /// True while touching it hurts.
    public var isDangerous: Bool { kind.canHurt && mood == .act && moodTime > 0.08 && !isGone }

    /// True while it is out of reach in its hole, its shell or its teapot.
    public var isHidden: Bool { mood == .act && (kind == .meerkat || kind == .hermitCrab || kind == .tanuki) }

    /// The middle of its body.
    public var middle: Vec2 {
        switch kind.home {
        case .floor: Vec2(position.x, position.y - kind.size.y / 2)
        case .ceiling: Vec2(position.x, position.y + kind.size.y / 2)
        case .water: position
        }
    }

    // MARK: Life

    mutating func step(_ dt: Double, _ world: World, player: Player, lampIsLit: Bool, hasMask: Bool = false) -> [CreatureAct] {
        guard !isGone else { return [] }
        if world.isSolid(Int(middle.x.rounded(.down)), Int(middle.y.rounded(.down))) { isGone = true; return [] }
        age += dt
        moodTime += dt
        rest = max(0, rest - dt)
        let before = mood
        let gap = Vec2(player.position.x - position.x, player.position.y - 0.44 - middle.y)
        if dizzy > 0 { recover(dt, world, gap); return [] }
        // In the dark it has to come closer to be noticed.
        // The fox mask fools the ones that can hurt.
        let sight = (lampIsLit ? 1 : 0.6) * (hasMask && kind.canHurt ? 0.5 : 1)
        let start = self
        func sees(_ x: Double, _ y: Double) -> Bool {
            start.rest == 0 && abs(gap.x) < x * sight && abs(gap.y) < y && start.isClear(world, to: player)
        }
        switch kind {
        case .piglet: piglet(dt, world, gap, sees)
        case .bat: bat(dt, world, gap, sees)
        case .tanuki: hider(dt, world, gap, sees, near: 2.2, far: 3.4, startle: 0.35, atMost: 6, speed: 0.5)
        case .newt: newt(dt, world, gap, sees)
        case .penguin: penguin(dt, world, gap, sees)
        case .fox: fox(dt, world, gap, sees)
        case .scorpion: scorpion(dt, world, gap, sees)
        case .scarab: hider(dt, world, gap, sees, near: 1.5, far: 2.2, startle: 0.1, atMost: 2, speed: 0.55)
        case .jerboa: jerboa(dt, world, gap, sees)
        case .echidna: hider(dt, world, gap, sees, near: 1.7, far: 2.5, startle: 0.55, atMost: 3, speed: 0.32)
        case .frilledLizard: frilledLizard(dt, world, gap, sees)
        case .meerkat: hider(dt, world, gap, sees, near: 2.1, far: 3.2, startle: 0.45, atMost: 5, speed: 0)
        case .puffer: puffer(dt, world, gap, sees)
        case .seal: seal(dt, world, player, gap, sees)
        case .hermitCrab: hider(dt, world, gap, sees, near: 1.5, far: 2.3, startle: 0.12, atMost: 4, speed: 0.4)
        }
        guard mood != before else { return [] }
        return switch mood { case .calm: []; case .notice: [.notice]; case .act: [.act]; case .settle: [.settle] }
    }

    /// Nobody is hurt for good: it tumbles back, sees stars, and makes off.
    mutating func knock(_ side: Double) {
        dizzy = Self.daze
        enter(.settle)
        facing = -side
        velocity = kind.home == .floor ? Vec2(side * 4.5, -4.5) : Vec2(side * 4, 0)
        grounded = false
    }

    private mutating func recover(_ dt: Double, _ world: World, _ gap: Vec2) {
        dizzy = max(0, dizzy - dt)
        let isFleeing = !seesStars
        if isFleeing, dizzy + dt > Self.flight { facing = gap.x < 0 ? 1 : -1 }
        if kind.home == .floor {
            let speed = isFleeing ? 2.8 * facing : grounded ? velocity.x * exp(-8 * dt) : velocity.x
            if !walk(dt, world, speed: speed, leaps: true), isFleeing { facing = -facing }
        } else {
            let away = isFleeing ? Vec2(position.x + facing * 2, position.y) : position
            glide(dt, world, toward: away, speed: isFleeing ? 2 : 0, grip: 3)
        }
        if dizzy == 0 { rest = 4; enter(.calm) }
    }

    private mutating func enter(_ next: Mood) {
        mood = next
        moodTime = 0
    }

    private mutating func face(_ gap: Vec2) { if abs(gap.x) > 0.05 { facing = gap.x < 0 ? -1 : 1 } }

    /// No rock between it and the player.
    fileprivate func isClear(_ world: World, to player: Player) -> Bool {
        let from = middle, to = Vec2(player.position.x, player.position.y - 0.44), steps = 8
        return (1..<steps).allSatisfy { i in
            let t = Double(i) / Double(steps)
            return !world.isSolid(Int((from.x + (to.x - from.x) * t).rounded(.down)), Int((from.y + (to.y - from.y) * t).rounded(.down)))
        }
    }

    // MARK: Moving

    /// Walks, falls and lands. Returns false when a wall or, unless it `leaps`, a drop is in the way.
    @discardableResult
    private mutating func walk(_ dt: Double, _ world: World, speed: Double, leaps: Bool = false) -> Bool {
        func solid(_ x: Double, _ y: Double) -> Bool { world.isSolid(Int(x.rounded(.down)), Int(y.rounded(.down))) }
        let half = kind.size.x
        velocity.y = min(velocity.y + 28 * dt, 14)
        var y = position.y + velocity.y * dt
        grounded = false
        let feet = [position.x, position.x - half * 0.6, position.x + half * 0.6]
        if velocity.y >= 0, feet.contains(where: { solid($0, y) }) {
            y = y.rounded(.down)
            velocity.y = 0
            grounded = true
        } else if velocity.y < 0, solid(position.x, y - kind.size.y) {
            y = position.y
            velocity.y = 0
        }
        position.y = y
        velocity.x = speed
        guard speed != 0 else { return true }
        let side = speed < 0 ? -1.0 : 1, ahead = position.x + speed * dt + side * half
        guard !solid(ahead, position.y - 0.1), ahead > 1, ahead < Double(world.width) - 1,
              leaps || !grounded || solid(ahead, position.y + 0.1) else {
            velocity.x = 0
            return false
        }
        position.x += speed * dt
        return true
    }

    /// Calm: a few steps, a pause, a few steps, never far from home.
    private mutating func stroll(_ dt: Double, _ world: World, speed: Double, range: Double = 2.5) {
        idle -= dt
        sinceTurn += dt
        stand -= dt
        if idle <= 0 {
            turns += 1
            // Looks random, and is the same every time.
            let roll = (Double(turns) * 0.6180339 + age * 0.013).truncatingRemainder(dividingBy: 1)
            pace = turns % 2 == 0 ? 0 : speed
            idle = 1.2 + 2.4 * roll
            if pace > 0, meeting == nil { facing = abs(position.x - home.x) > range ? (home.x < position.x ? -1 : 1) : roll < 0.5 ? -1 : 1 }
        }
        if stand > 0 || meeting.map({ !$0.goes && $0.side == facing }) == true { pace = 0 } else if meeting != nil { pace = speed; idle = max(idle, 0.3) }
        if !walk(dt, world, speed: pace * facing) {
            // Between a wall and somebody else it waits, and does not turn to and fro.
            guard sinceTurn > 0.8 else { (pace, stand) = (0, 1.5); return }
            facing = -facing
            sinceTurn = 0
            if !walk(0, world, speed: pace * facing) { pace = 0 }
        }
    }

    /// When two meet on a stroll one walks away, and the other waits unless it is already on its way past, so that they never rest on one spot.
    mutating func meet(_ other: Meeting?) {
        // Turns once and then keeps going, past the other one if there is a wall behind it.
        if let other, meeting == nil, other.goes, facing == other.side, sinceTurn > 2.5 { (facing, sinceTurn) = (-other.side, 0) }
        meeting = other
    }

    /// Glides through open tiles, or only through water. Slides along whatever is in the way.
    private mutating func glide(_ dt: Double, _ world: World, toward goal: Vec2, speed: Double, grip: Double) {
        let gap = Vec2(goal.x - position.x, goal.y - position.y), distance = max((gap.x * gap.x + gap.y * gap.y).squareRoot(), 1e-6)
        let wanted = min(speed, distance * 3) / distance, k = 1 - exp(-grip * dt)
        velocity.x += (gap.x * wanted - velocity.x) * k
        velocity.y += (gap.y * wanted - velocity.y) * k
        let wet = kind.home == .water, half = kind.size.x * 0.8
        func isOpen(_ x: Double, _ y: Double) -> Bool {
            [-half, 0, half].allSatisfy { dx in [-0.18, 0.18].allSatisfy { dy in
                let cell = (Int((x + dx).rounded(.down)), Int((y + dy).rounded(.down)))
                return !world.isSolid(cell.0, cell.1) && cell.1 >= 1 && (!wet || world.waterLine(at: Vec2(x + dx, y + dy)) != nil)
            } }
        }
        let middle = kind == .bat ? 0.18 : 0
        if isOpen(position.x + velocity.x * dt, position.y + middle) || !isOpen(position.x, position.y + middle) && !wet { position.x += velocity.x * dt } else { velocity.x *= -0.3 }
        if isOpen(position.x, position.y + middle + velocity.y * dt) || !isOpen(position.x, position.y + middle) && !wet { position.y += velocity.y * dt } else { velocity.y *= -0.3 }
        if abs(velocity.x) > 0.15 { facing = velocity.x < 0 ? -1 : 1 }
    }

    // MARK: Each kind

    /// Roots about, scrapes the ground, then trots straight ahead with its head down. Jump over it.
    private mutating func piglet(_ dt: Double, _ world: World, _ gap: Vec2, _ sees: (Double, Double) -> Bool) {
        switch mood {
        case .calm:
            stroll(dt, world, speed: 0.55)
            if grounded, sees(3.4, 0.6) { face(gap); enter(.notice) }
        case .notice:
            walk(dt, world, speed: 0)
            face(gap)
            if moodTime > 0.85 { enter(.act) }
        case .act:
            let speed = 3.1 * min(1, moodTime / 0.25)
            if !walk(dt, world, speed: speed * facing) || moodTime > 1.5 { enter(.settle) }
        case .settle:
            let slide = max(0, 1.6 - 5 * moodTime)
            walk(dt, world, speed: slide * facing)
            if moodTime > 1.5 { rest = 2; enter(.calm) }
        }
    }

    /// Sleeps under the ceiling until the lamp comes near, circles the cave and goes back to bed.
    private mutating func bat(_ dt: Double, _ world: World, _ gap: Vec2, _ sees: (Double, Double) -> Bool) {
        switch mood {
        case .calm:
            position = home
            velocity = .zero
            if !world.isSolid(Int(home.x.rounded(.down)), Int((home.y - 0.5).rounded(.down))) || sees(2.1, 3.6) { enter(.notice) }
        case .notice:
            if moodTime > 0.3 { enter(.act) }
        case .act:
            let a = age * 1.7
            glide(dt, world, toward: Vec2(home.x + 2.4 * sin(a), home.y + 0.9 + 0.6 * sin(a * 2.3)), speed: 3.4, grip: 5)
            if moodTime > 6, abs(gap.x) > 2.3 || moodTime > 11 { enter(.settle) }
        case .settle:
            glide(dt, world, toward: home, speed: 2.6, grip: 7)
            let far = abs(position.x - home.x) + abs(position.y - home.y)
            if far < 0.12 || moodTime > 4 { rest = 5; enter(.calm) }
        }
    }

    /// Tanuki, scarab, echidna, meerkat and hermit crab: hide until the player has gone, or until bored with it.
    private mutating func hider(
        _ dt: Double, _ world: World, _ gap: Vec2, _ sees: (Double, Double) -> Bool,
        near: Double, far: Double, startle: Double, atMost: Double, speed: Double
    ) {
        switch mood {
        case .calm:
            if speed > 0 { stroll(dt, world, speed: speed) } else { walk(dt, world, speed: 0); if abs(gap.x) < 5 { face(gap) } }
            if grounded, sees(near, 1.2) { face(gap); enter(.notice) }
        case .notice:
            walk(dt, world, speed: 0)
            if moodTime > startle { enter(.act) }
        case .act:
            walk(dt, world, speed: 0)
            if moodTime > 1.2, abs(gap.x) > far || abs(gap.y) > 1.6 || moodTime > atMost { enter(.settle) }
        case .settle:
            walk(dt, world, speed: 0)
            if moodTime > 0.9 { rest = 2.8; enter(.calm) }
        }
    }

    /// Stops and glows brighter and brighter, is too hot to touch for a moment, then cools down.
    private mutating func newt(_ dt: Double, _ world: World, _ gap: Vec2, _ sees: (Double, Double) -> Bool) {
        switch mood {
        case .calm:
            stroll(dt, world, speed: 0.4)
            if grounded, sees(2.3, 0.9) { enter(.notice) }
        case .notice:
            walk(dt, world, speed: 0)
            if moodTime > 1 { enter(.act) }
        case .act:
            walk(dt, world, speed: 0)
            if moodTime > 1.8 { enter(.settle) }
        case .settle:
            walk(dt, world, speed: 0)
            if moodTime > 1.4 { rest = 2.5; enter(.calm) }
        }
    }

    /// Honks, flops on its belly and slides at the player. It only shoves.
    private mutating func penguin(_ dt: Double, _ world: World, _ gap: Vec2, _ sees: (Double, Double) -> Bool) {
        switch mood {
        case .calm:
            stroll(dt, world, speed: 0.45)
            if grounded, abs(gap.x) > 0.9, sees(4, 0.6) { face(gap); enter(.notice) }
        case .notice:
            walk(dt, world, speed: 0)
            if moodTime > 0.8 { enter(.act) }
        case .act:
            let speed = moodTime < 0.3 ? 1.2 + 9 * moodTime : 3.9 * exp(-0.75 * (moodTime - 0.3))
            if !walk(dt, world, speed: speed * facing, leaps: true) || speed < 0.6 { enter(.settle) }
        case .settle:
            walk(dt, world, speed: 0)
            if moodTime > 1.1 { rest = 4; enter(.calm) }
        }
    }

    /// Follows the light a few steps behind, sits when the player stops, and pounces into the snow.
    private mutating func fox(_ dt: Double, _ world: World, _ gap: Vec2, _ sees: (Double, Double) -> Bool) {
        let distance = abs(gap.x), away = gap.x < 0 ? 1.0 : -1
        switch mood {
        case .calm:
            guard sees(6, 1.4) else { stroll(dt, world, speed: 0.9); return }
            if distance < 1.2 { facing = away; enter(.notice); return }
            face(gap)
            pace = distance > (pace > 0 ? 2.3 : 3) ? min(1.9, distance - 1.6) : 0
            walk(dt, world, speed: pace * facing)
            if pace == 0, moodTime > 5 { enter(.act); velocity.y = -5.2 }
        case .notice:
            // Off with a skip, but not far.
            if !walk(dt, world, speed: 3.2 * facing, leaps: true) || moodTime > 0.8 { rest = 0.6; face(gap); enter(.calm) }
        case .act:
            walk(dt, world, speed: grounded && moodTime > 0.1 ? 0 : 1.1 * facing, leaps: false)
            if grounded, moodTime > 0.7 { enter(.settle) }
        case .settle:
            walk(dt, world, speed: 0)
            if moodTime > 1 { enter(.calm) }
        }
    }

    /// Rattles with its tail up, then jabs forward once.
    private mutating func scorpion(_ dt: Double, _ world: World, _ gap: Vec2, _ sees: (Double, Double) -> Bool) {
        switch mood {
        case .calm:
            stroll(dt, world, speed: 0.5)
            if grounded, sees(1.8, 0.7) { face(gap); enter(.notice) }
        case .notice:
            walk(dt, world, speed: 0)
            face(gap)
            if moodTime > 0.9 { enter(.act) }
        case .act:
            walk(dt, world, speed: moodTime < 0.22 ? 2.6 * facing : 0)
            if moodTime > 0.4 { enter(.settle) }
        case .settle:
            walk(dt, world, speed: moodTime > 0.5 && moodTime < 1.2 ? -0.6 * facing : 0)
            if moodTime > 1.6 { rest = 1.6; enter(.calm) }
        }
    }

    /// Hops about, and bounds away from the player in long leaps.
    private mutating func jerboa(_ dt: Double, _ world: World, _ gap: Vec2, _ sees: (Double, Double) -> Bool) {
        switch mood {
        case .calm:
            idle -= dt
            if grounded, idle < 0 {
                turns += 1
                idle = 0.5 + Double(turns * 7 % 11) * 0.16
                if turns % 3 == 0 { facing = home.x < position.x ? -1 : 1 }
                velocity.y = -3
            }
            if !walk(dt, world, speed: grounded && velocity.y == 0 ? 0 : 0.9 * facing) { facing = -facing }
            if sees(2.4, 1.2) { enter(.notice) }
        case .notice:
            walk(dt, world, speed: 0)
            if moodTime > 0.18 { facing = gap.x < 0 ? 1 : -1; enter(.act) }
        case .act:
            if grounded { velocity.y = -4.6 }
            if !walk(dt, world, speed: 3.4 * facing, leaps: true) { facing = -facing }
            if moodTime > 1.5, grounded { face(gap); enter(.settle) }
        case .settle:
            walk(dt, world, speed: 0)
            if moodTime > 1.2 { rest = 0.6; enter(.calm) }
        }
    }

    /// Opens its frill and hisses, sees that nobody is impressed, and runs off on two legs.
    private mutating func frilledLizard(_ dt: Double, _ world: World, _ gap: Vec2, _ sees: (Double, Double) -> Bool) {
        switch mood {
        case .calm:
            stroll(dt, world, speed: 0.6)
            if grounded, sees(2.5, 0.9) { face(gap); enter(.notice) }
        case .notice:
            walk(dt, world, speed: 0)
            face(gap)
            if moodTime > 0.25 { enter(.act) }
        case .act:
            walk(dt, world, speed: 0)
            if moodTime > 1.7 { facing = gap.x < 0 ? 1 : -1; enter(.settle) }
        case .settle:
            if !walk(dt, world, speed: moodTime < 0.2 ? 0 : 3.3 * facing, leaps: true) { facing = -facing }
            if moodTime > 1.9 { rest = 5; enter(.calm) }
        }
    }

    /// Drifts about, and turns into a ball of prickles when somebody swims close.
    private mutating func puffer(_ dt: Double, _ world: World, _ gap: Vec2, _ sees: (Double, Double) -> Bool) {
        let drift = Vec2(home.x + 1.1 * sin(age * 0.31), home.y + 0.22 * sin(age * 0.83))
        switch mood {
        case .calm:
            glide(dt, world, toward: drift, speed: 0.5, grip: 2)
            if sees(1.7, 1.8) { face(gap); enter(.notice) }
        case .notice:
            glide(dt, world, toward: position, speed: 0, grip: 4)
            if moodTime > 0.7 { enter(.act) }
        case .act:
            glide(dt, world, toward: Vec2(position.x, position.y - 0.1), speed: 0.12, grip: 2)
            if moodTime > 1.2, abs(gap.x) > 2.2 || moodTime > 3 { enter(.settle) }
        case .settle:
            // The air goes out, and it scoots off backward.
            glide(dt, world, toward: Vec2(position.x + (gap.x < 0 ? 0.8 : -0.8), position.y), speed: 1.4, grip: 2)
            if moodTime > 1.2 { rest = 2.5; enter(.calm) }
        }
    }

    /// Plays round a swimmer, and watches from the water when somebody stands beside it.
    private mutating func seal(_ dt: Double, _ world: World, _ player: Player, _ gap: Vec2, _ sees: (Double, Double) -> Bool) {
        let swims = player.isSwimming
        switch mood {
        case .calm:
            if sees(6, 3), swims {
                glide(dt, world, toward: Vec2(player.position.x - 1.5 * cos(age * 0.9), player.position.y - 0.5 + 0.5 * sin(age * 1.8)), speed: 2.4, grip: 2.5)
                if moodTime > 4 { enter(.act) }
            } else if sees(5, 3) {
                let surface = world.waterLine(at: position) ?? position.y
                glide(dt, world, toward: Vec2(position.x + max(-0.6, min(0.6, gap.x * 0.4)), surface + 0.25), speed: 1.2, grip: 2)
                face(gap)
            } else {
                glide(dt, world, toward: Vec2(home.x + 2.2 * sin(age * 0.42), home.y + 0.4 * sin(age * 0.9)), speed: 1.3, grip: 1.6)
            }
        case .notice:
            enter(.act)
        case .act:
            // A loop, for joy.
            let a = moodTime * 2 * .pi / 1.3
            glide(dt, world, toward: Vec2(position.x + facing * cos(a), position.y - sin(a)), speed: 2.6, grip: 8)
            if moodTime > 1.3 { enter(.settle) }
        case .settle:
            glide(dt, world, toward: position, speed: 0, grip: 2)
            if moodTime > 0.6 { enter(.calm) }
        }
    }
}

// MARK: In the game

/// All creatures of one mountain. It takes no part in saves: it writes nothing, and reads back as empty.
/// The first step of a game fills it from the mountain's seed.
public struct Creatures: Codable, Sendable {
    public internal(set) var all: [Creature] = []
    private(set) var isPlaced = false

    init() {}
    public init(from decoder: any Decoder) {}
    public func encode(to encoder: any Encoder) {}

    /// Tiles from the player, to each side and up or down, within which creatures live.
    static let reach = Vec2(13, 10)

    mutating func place(in world: World) {
        guard !isPlaced else { return }
        isPlaced = true
        // A mountain made by hand for a test has none unless the test puts them in.
        guard world.seed != 0 else { return }
        // Its own random numbers, so that adding a creature never changes a mountain.
        var random = SplitMix64(seed: world.seed ^ 0xC4EA_7075)
        let fresh = world.asNew
        for kind in CreatureKind.allCases {
            var spots = Self.spots(for: kind, in: fresh)
            spots.shuffle(using: &random)
            var homes: [Vec2] = []
            // Walkers live apart from each other where there is room, and never on the same tile.
            for space in kind.home == .floor ? [3.0, 1] : [0] {
                for spot in spots where homes.count < kind.count {
                    let isApart = homes.allSatisfy { abs($0.x - spot.x) + abs($0.y - spot.y) > (kind.canHurt ? 6 : 4) }
                    let isQuiet = !kind.canHurt || all.allSatisfy { !$0.kind.canHurt || abs($0.home.x - spot.x) + abs($0.home.y - spot.y) > 7 }
                    let isFree = all.allSatisfy { $0.kind.home != .floor || abs($0.home.x - spot.x) >= space || abs($0.home.y - spot.y) >= 2 }
                    if isApart, isQuiet, isFree { homes.append(spot) }
                }
            }
            all += homes.map { Creature(kind, at: $0, roll: random.unit()) }
        }
    }

    /// The walker that stands in the way of a calm one.
    func meeting(_ index: Int) -> Creature.Meeting? {
        let kind = all[index].kind, place = all[index].position
        guard kind.home == .floor, all[index].mood == .calm else { return nil }
        for i in all.indices where i != index {
            let gap = all[i].position.x - place.x
            guard abs(gap) < kind.size.x + all[i].kind.size.x + 0.1, abs(all[i].position.y - place.y) < 0.5, all[i].kind.home == .floor, !all[i].isGone else { continue }
            // A meerkat never leaves its hole, and one that has noticed the player has other worries.
            return .init(side: gap == 0 ? (index > i ? -1 : 1) : gap < 0 ? -1 : 1, goes: index < i || all[i].kind == .meerkat || all[i].mood != .calm)
        }
        return nil
    }

    /// Where the creatures of a mountain live.
    public static func homes(in world: World) -> [Vec2] {
        var creatures = Creatures()
        creatures.place(in: world)
        return creatures.all.map(\.home)
    }

    private static func spots(for kind: CreatureKind, in world: World) -> [Vec2] {
        // Nobody lives in the first rows, or at the top of a layer, where the lift lands.
        let top = kind.layer.rawValue * Layer.rows + 7, bottom = (kind.layer.rawValue + 1) * Layer.rows - 2
        func isOpen(_ x: Int, _ y: Int) -> Bool { !world.isSolid(x, y) }
        func isDry(_ x: Int, _ y: Int) -> Bool { isOpen(x, y) && world.water(x, y) == 0 }
        func isFloor(_ x: Int, _ y: Int) -> Bool { isDry(x, y) && world[x, y + 1].material.toughness != nil && world[x, y + 1].material != .sand }
        // Whatever can hurt keeps away from hidden things and steam, so that nobody has to pass it to reach them.
        func isTreasure(_ item: HiddenFind) -> Bool { if case .treasure = item.find { true } else { false } }
        let kept = world.hidden.filter { !isTreasure($0) }.map(\.cell) + world.vents.map(\.cell)
        // By the time she looks for treasures she can knock an animal back, so they may live closer to those.
        let treasures = world.hidden.filter(isTreasure).map(\.cell)
        let space = kind.canHurt ? 4 : 1
        var spots: [Vec2] = []
        for y in top..<bottom { for x in 2..<(world.width - 2) where isOpen(x, y) {
            // The last gate is a quiet place.
            guard world.seamCave?.contains(x, y) != true else { continue }
            guard kept.allSatisfy({ abs($0.x - x) >= space || abs($0.y - y) >= 2 }),
                  treasures.allSatisfy({ abs($0.x - x) >= min(space, 3) || abs($0.y - y) >= 2 }) else { continue }
            let suits = switch kind.home {
            // Room to walk, and room for the player to jump over whatever walks there.
            case .floor: isFloor(x, y) && isOpen(x, y - 1) && [-1, 1].contains { isFloor(x + $0, y) && isOpen(x + $0, y - 1) }
                && (!kind.canHurt || isOpen(x - 1, y) && isOpen(x + 1, y))
            case .ceiling: world[x, y - 1].material.toughness != nil && isDry(x, y) && (-1...1).allSatisfy { isDry(x + $0, y + 1) }
            case .water: (-1...1).allSatisfy { world.water(x + $0, y) >= World.fullWater } && world.water(x, y - 1) >= (kind == .seal ? 1 : 0)
            }
            guard suits else { continue }
            let spot = switch kind.home {
            case .floor: Vec2(Double(x) + 0.5, Double(y + 1))
            case .ceiling: Vec2(Double(x) + 0.5, Double(y))
            case .water: Vec2(Double(x) + 0.5, Double(y) + 0.5)
            }
            spots.append(spot)
        } }
        return spots
    }
}

// Leaves creatures out of saves altogether, so that they never change the format of one.
extension KeyedDecodingContainer {
    func decode(_: Creatures.Type, forKey key: Key) throws -> Creatures { Creatures() }
}
extension KeyedEncodingContainer {
    mutating func encode(_: Creatures, forKey key: Key) throws {}
}

extension Game {
    /// Moves the creatures near the player, and lets the player feel the ones that touch.
    mutating func moveCreatures(_ dt: Double, _ events: inout [Event]) {
        creatures.place(in: world)
        let isLit = player.lampLeft > 0, hasMask = progress.has(.foxMask)
        for index in creatures.all.indices {
            let place = creatures.all[index].position
            guard abs(place.x - player.position.x) < Creatures.reach.x, abs(place.y - player.position.y) < Creatures.reach.y else { continue }
            creatures.all[index].meet(creatures.meeting(index))
            for act in creatures.all[index].step(dt, world, player: player, lampIsLit: isLit, hasMask: hasMask) {
                events.append(.creature(creatures.all[index].kind, act, at: creatures.all[index].middle))
            }
            touch(index, &events)
        }
    }

    /// Knocks back the nearest animal that means trouble in front of her. The others have done nothing to deserve it.
    mutating func strikeAnimal(_ input: Input, _ events: inout [Event]) -> Bool {
        let from = Vec2(player.position.x, player.position.y - Player.height / 2)
        func distance(_ creature: Creature) -> Double? {
            guard creature.kind.canHurt || creature.kind == .penguin, creature.dizzy == 0, !creature.isGone else { return nil }
            let ahead = (creature.middle.x - from.x) * player.facing, across = abs(creature.middle.y - from.y)
            guard ahead > -0.3, ahead < Swing.reach + creature.kind.size.x, across < 0.95, creature.isClear(world, to: player) else { return nil }
            return abs(ahead)
        }
        let near = creatures.all.indices.compactMap { index in distance(creatures.all[index]).map { (index, $0) } }
        guard let index = near.min(by: { $0.1 < $1.1 })?.0 else { return false }
        events.append(.struck(creatures.all[index].kind, at: creatures.all[index].middle))
        creatures.all[index].knock(player.facing)
        return true
    }

    private mutating func touch(_ index: Int, _ events: inout [Event]) {
        let creature = creatures.all[index]
        let shoves = creature.kind == .penguin && creature.mood == .act && abs(creature.velocity.x) > 1
        guard shoves || creature.isDangerous, player.invulnerable == 0, !isAtSurface else { return }
        // Forgiving: only a clear overlap counts.
        let middle = creature.middle, size = creature.kind.size
        let height = shoves ? 0.3 : size.y
        let gap = Vec2(player.position.x - middle.x, player.position.y - Player.height / 2 - (shoves ? creature.position.y - 0.15 : middle.y))
        guard abs(gap.x) < size.x * 0.85 + Player.halfWidth * 0.7, abs(gap.y) < height * 0.4 + Player.height * 0.42 else { return }
        events.append(.creature(creature.kind, .bump, at: middle))
        let side = abs(creature.velocity.x) > 1 ? (creature.velocity.x < 0 ? -1.0 : 1) : gap.x < 0 ? -1 : 1
        if shoves {
            // Along for the ride, and up on its back if it can.
            player.velocity = Vec2(side * 5.5, player.grounded ? -4.5 : player.velocity.y)
            creatures.all[index].velocity.x *= 0.5
            creatures.all[index].mood = .settle
            creatures.all[index].moodTime = 0
            return
        }
        // It bounces off without moving her, and a moment passes before it can again.
        if progress.assist.staysWell {
            creatures.all[index].mood = .settle
            creatures.all[index].moodTime = 0
            return
        }
        hurt(&events)
        guard !isAtSurface else { return }
        player.velocity = Vec2(side * 4.5, player.isSwimming ? 0 : -4)
        if creature.kind == .piglet || creature.kind == .scorpion {
            creatures.all[index].mood = .settle
            creatures.all[index].moodTime = 0
        }
    }
}

// MARK: For previews

extension Game {
    /// An empty room 24 tiles wide with one creature in the middle and the player at the left, for looking at how it moves.
    public static func room(for kind: CreatureKind) -> Game {
        var world = World(width: 24, height: 8)
        for x in 0..<24 {
            world[x, 0] = Tile(.soil)
            for y in 5..<7 { world[x, y] = Tile(.clay) }
            if kind.home == .water, (1..<23).contains(x) { for y in 1..<5 { world.setWater(x, y, World.fullWater) } }
        }
        for y in 0..<8 { world[0, y] = Tile(.bedrock); world[23, y] = Tile(.bedrock) }
        var game = Game(world: world)
        game.player.position = Vec2(3, 5)
        let home = switch kind.home { case .floor: 5.0; case .ceiling: 1.0; case .water: 3.0 }
        game.creatures.place(in: world)
        game.creatures.all = [Creature(kind, at: Vec2(13, home), roll: 0.3)]
        return game
    }

    /// Puts the player beside the creature of this kind that has the most room round it, in a real mountain.
    /// Returns its place in `creatures.all` and the side the player stands on.
    public mutating func visit(_ kind: CreatureKind) -> (index: Int, side: Double)? {
        creatures.place(in: world)
        let world = world
        func run(_ creature: Creature, _ side: Int) -> Int {
            let x = Int(creature.home.x), y = Int(creature.middle.y)
            let isIn = { (n: Int) in kind.home == .water ? world.water(x + n * side, y) > 0 : !world.isSolid(x + n * side, y) }
            let hasFloor = { (n: Int) in kind.home != .floor || world.isSolid(x + n * side, y + 1) }
            return (1...6).first { !isIn($0) || !hasFloor($0) } ?? 7
        }
        let all = creatures.all.indices.filter { creatures.all[$0].kind == kind }.flatMap { i in [-1, 1].map { (i, $0, run(creatures.all[i], $0)) } }
        guard let best = all.max(by: { ($0.2, $1.0) < ($1.2, $0.0) }) else { return nil }
        let home = creatures.all[best.0].home, gap = Double(min(best.2, 5)) - 0.5
        var y = creatures.all[best.0].middle.y.rounded(.down) + 1
        while kind.home == .ceiling, !world.isSolid(Int(home.x + gap * Double(best.1)), Int(y)) { y += 1 }
        player.position = Vec2(home.x + gap * Double(best.1), y)
        return (best.0, Double(best.1))
    }

    /// Fresh air, a full lamp and every heart, for previews that go on for a while.
    public mutating func refresh() {
        player.breath = Feel.breath
        player.lampLeft = progress.lampSeconds
        player.health = progress.maxHealth
    }
}

extension Game {
    /// Lets the animals around a place live on while a scene goes past them. She is somewhere else, so they notice nobody.
    public mutating func passAnimals(around place: Vec2, _ dt: Double) {
        creatures.place(in: world)
        var player = player
        player.position = Vec2(place.x, place.y - 1000)
        for index in creatures.all.indices {
            let home = creatures.all[index].position
            guard abs(home.x - place.x) < Creatures.reach.x, abs(home.y - place.y) < Creatures.reach.y + 4 else { continue }
            creatures.all[index].meet(creatures.meeting(index))
            _ = creatures.all[index].step(dt, world, player: player, lampIsLit: false)
        }
    }
}
