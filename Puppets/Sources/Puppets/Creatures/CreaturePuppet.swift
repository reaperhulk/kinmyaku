import Foundation
import GameCore

/// Draws one creature of the game and keeps what the rules do not need: steps, breath, looks and swinging tails.
struct CreaturePuppet: Sendable {
    let kind: CreatureKind
    var time: Double
    /// Its feet, in drawing units. Swimmers are drawn round their middle, and bats down from their claws.
    private(set) var place: Point
    private var isNew = true

    /// Which way it faces: 1 right, -1 left, and between while turning round.
    private(set) var turn: Double
    /// Whole numbers are steps of the same foot. It follows the ground covered, so feet never slide.
    private(set) var stride = 0.0
    /// 0 standing, 1 walking.
    private(set) var walk = 0.0
    /// In tiles a second, forward and down.
    private(set) var pace = 0.0
    private(set) var rise = 0.0
    /// To the right, whichever way it faces.
    private(set) var drift = 0.0
    /// For the fox: 1 with its nose in the snow.
    private(set) var buried = 0.0
    /// For the penguin: 1 flat on its belly.
    private(set) var lying = Spring(hertz: 2.2, damping: 0.85)

    /// How far it is into each mood, from 0 to 1.
    private(set) var notice = 0.0, act = 0.0, settle = 0.0
    private(set) var moodTime = 0.0
    private(set) var mood = Creature.Mood.calm
    /// Where the player is: forward and down, from -1 to 1.
    private(set) var look = Point.zero
    private(set) var isWatching = 0.0
    private(set) var isGrounded = true

    /// For a jump, a landing, or a pop.
    private(set) var bounce = Spring(hertz: 3.4, damping: 0.32)
    /// Trails behind the body, for tails and ears.
    private(set) var trail = Spring(hertz: 2.2, damping: 0.35)
    private(set) var tilt = Spring(hertz: 2.4, damping: 0.6)
    /// How upright it holds itself, for those that can.
    private(set) var stand = Spring(hertz: 1.7, damping: 0.7)
    /// How far it has rolled, as an angle.
    private(set) var roll = 0.0
    private var blinkIn = 1.0
    private var still = 0.0
    /// 1 while it sees stars after a knock.
    private(set) var stars = 0.0

    /// 1 open, 0 shut for a blink.
    var eyes: Double { blinkIn < 0 ? 0 : 1 }
    var breath: Double { sin(time * 2.1) }

    init(_ creature: Creature) {
        kind = creature.kind
        place = Point(creature.position.x, creature.position.y) * Puppet.unitsPerTile
        turn = creature.facing
        time = creature.age
    }

    /// The length of ground covered by one whole step of a foot, in drawing units.
    private var strideLength: Double {
        switch kind {
        case .piglet: 105
        case .tanuki: 95
        case .newt: 80
        case .penguin: 74
        case .fox: 130
        case .scorpion: 54
        case .scarab: 46
        case .jerboa: 160
        case .echidna: 62
        case .frilledLizard: mood == .settle ? 190 : 90
        case .meerkat: 80
        case .hermitCrab: 40
        case .bat, .puffer, .seal: 200
        }
    }

    mutating func update(_ dt: Double, _ creature: Creature, miner: Vec2) {
        let dt = min(max(dt, 1e-4), 0.1)
        let goal = Point(creature.position.x, creature.position.y) * Puppet.unitsPerTile
        // The rules move in fixed steps. Following them closely, but softly, hides those steps.
        let before = place
        let jumped = length(goal - place) > Puppet.unitsPerTile
        place = isNew || jumped ? goal : place + (goal - place) * share(45, dt)
        isNew = false
        let moved = jumped ? .zero : (place - before) / dt / Puppet.unitsPerTile
        time += dt

        if creature.mood != mood { startled(creature.mood) }
        mood = creature.mood
        moodTime = creature.moodTime
        notice += ((mood == .notice ? 1 : 0) - notice) * share(12, dt)
        act += ((mood == .act ? 1 : 0) - act) * share(kind == .bat ? 7 : 11, dt)
        settle += ((mood == .settle ? 1 : 0) - settle) * share(9, dt)

        turn += clamp(creature.facing - turn, -dt / 0.11, dt / 0.11)
        let forward = moved.x * creature.facing
        let faster = forward - pace
        pace += faster * share(16, dt)
        rise += (moved.y - rise) * share(18, dt)
        drift += (moved.x - drift) * share(6, dt)
        let isBuried = mood == .act && creature.grounded && moodTime > 0.3 || mood == .settle && moodTime < 0.25
        lying.step(toward: mood == .act || mood == .settle && moodTime < 0.15 ? 1 : 0, dt)
        buried += ((isBuried ? 1 : 0) - buried) * share(20, dt)
        stride += forward * dt * Puppet.unitsPerTile / strideLength
        roll += moved.x * dt
        walk += ((abs(forward) > 0.08 ? 1 : 0) - walk) * share(10, dt)
        if creature.grounded, !isGrounded { bounce.velocity -= 5 }
        isGrounded = creature.grounded
        if creature.seesStars, stars == 0 { bounce.velocity += 6; tilt.velocity += 5 }
        stars += clamp((creature.seesStars ? 1 : 0) - stars, -dt / 0.25, dt / 0.08)
        still = abs(forward) < 0.08 && mood == .calm ? still + dt : 0

        let gap = Point(miner.x, miner.y - 0.6) - place / Puppet.unitsPerTile
        let isNear = abs(gap.x) < 5 && abs(gap.y) < 3
        isWatching += ((isNear ? 1 : 0) - isWatching) * share(4, dt)
        let gaze = isNear ? Point(clamp(gap.x * creature.facing, -1, 1), clamp(gap.y, -1, 1)) : Point(0.6 * sin(time * 0.7), 0.3 * sin(time * 0.43))
        look += (gaze - look) * share(6, dt)

        bounce.step(dt)
        trail.step(toward: clamp(pace * 0.22, -0.8, 0.8) + clamp(rise * 0.12, -0.8, 0.8), dt)
        tilt.step(toward: clamp(pace * 0.045, -0.2, 0.2), dt)
        stand.step(toward: still > 0.7 ? 1 : 0, dt)
        blinkIn -= dt
        if blinkIn < -0.12 { blinkIn = 1 + 3 * (sin(time * 77.3) + 1) / 2 }
    }

    private mutating func startled(_ next: Creature.Mood) {
        switch next {
        case .notice: bounce.velocity += 3.5
        case .act: bounce.velocity += kind == .tanuki ? -9 : 3
        case .settle: bounce.velocity -= 3
        case .calm: break
        }
    }

    /// Where a foot is, from where it stands at rest: it stays on the ground for most of a step, then swings forward.
    func foot(_ offset: Double, lift: Double, on ground: Double = 0.6) -> Point {
        let k = stride + offset, p = k - k.rounded(.down), length = strideLength * ground
        let point = p < ground
            ? Point(length * (0.5 - p / ground), 0)
            : Point(length * (ramp(ground, 1, p) - 0.5), -lift * sin(.pi * (p - ground) / (1 - ground)))
        return point * walk
    }

    /// Goes up and down twice for each step.
    var trot: Double { walk * sin(stride * 4 * .pi) }

    func draw(into mesh: inout Mesh) {
        mesh.clear()
        // The bat is seen from the front, so it leans into a turn instead of turning round.
        let side = kind == .bat ? 1 : abs(turn) < 0.15 ? (turn < 0 ? -0.15 : 0.15) : turn
        let frame = Frame(origin: place, across: Point(side, 0))
        switch kind {
        case .piglet: drawPiglet(&mesh, frame)
        case .bat: drawBat(&mesh, frame)
        case .tanuki: drawTanuki(&mesh, frame)
        case .newt: drawNewt(&mesh, frame)
        case .penguin: drawPenguin(&mesh, frame)
        case .fox: drawFox(&mesh, frame)
        case .scorpion: drawScorpion(&mesh, frame)
        case .scarab: drawScarab(&mesh, frame)
        case .jerboa: drawJerboa(&mesh, frame)
        case .echidna: drawEchidna(&mesh, frame)
        case .frilledLizard: drawFrilledLizard(&mesh, frame)
        case .meerkat: drawMeerkat(&mesh, frame)
        case .puffer: drawPuffer(&mesh, frame)
        case .seal: drawSeal(&mesh, frame)
        case .hermitCrab: drawHermitCrab(&mesh, frame)
        }
        if stars > 0 { drawStars(&mesh) }
    }

    /// Three little stars that go round its head.
    private func drawStars(_ mesh: inout Mesh) {
        let height = kind.home == .floor ? kind.size.y : kind.home == .water ? kind.size.y / 2 : -0.1
        let middle = place + Point(0, -(height + 0.16) * Puppet.unitsPerTile), wide = max(kind.size.x * 0.9, 0.24) * Puppet.unitsPerTile
        // The ones at the back are drawn first.
        let turns: [Double] = [0, 1, 2].map { time * 5.5 + $0 * 2 * .pi / 3 }
        for angle in turns.sorted(by: { sin($0) < sin($1) }) {
            let spot = middle + Point(cos(angle) * wide, sin(angle) * wide * 0.28)
            let size: Double = (17 + 5 * sin(angle)) * stars, tilt: Double = 0.3 * sin(time * 4 + angle) - .pi / 2
            var points: [Point] = []
            for corner in 0..<10 {
                let way: Double = Double(corner) * .pi / 5 + tilt
                points.append(spot + Point(cos(way), sin(way)) * (corner % 2 == 0 ? size : size * 0.45))
            }
            mesh.fill(Shape(points), .gold, line: 0.7) { $0 }
        }
    }

    /// A leg that bends at one joint. `knee` 1 bends it forward, -1 back.
    func leg(_ mesh: inout Mesh, from hip: Point, to foot: Point, _ upper: Double, _ lower: Double, knee: Double,
             widths: [Double], _ ink: Ink, line: Double = 0.9, in frame: Frame) {
        let (joint, end) = reach(from: hip, to: foot, upper, lower, bend: -knee)
        mesh.tube(Tube([hip, joint, end], widths, in: frame), ink, line: line)
    }
}

/// Every creature on or near the screen. `Cast` keeps one and draws it behind everybody else.
struct CreatureCast: Sendable {
    /// By their places in `game.creatures.all`.
    private(set) var puppets: [Int: CreaturePuppet] = [:]

    /// - Parameter reach: how many tiles can be seen from the player to each side and up or down.
    mutating func update(_ dt: Double, _ game: Game, miner: Vec2, reach: Vec2) {
        for (index, creature) in game.creatures.all.enumerated() {
            guard !creature.isGone, abs(creature.position.x - miner.x) < reach.x * 2 + 1, abs(creature.position.y - miner.y) < reach.y + 2 else {
                puppets[index] = nil
                continue
            }
            var puppet = puppets[index] ?? CreaturePuppet(creature)
            puppet.update(dt, creature, miner: miner)
            puppets[index] = puppet
        }
    }

    /// In the same order every frame, so that two that meet never flicker.
    var inOrder: [(key: Int, value: CreaturePuppet)] { puppets.sorted { $0.key < $1.key } }
}
