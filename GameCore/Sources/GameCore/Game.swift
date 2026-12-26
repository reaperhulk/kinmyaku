public struct Input: Sendable, Equatable {
    /// Stick position from -1 to 1 on each axis. Pushing into earth digs it, but in the air only from below:
    /// a wall that is climbed stays whole.
    public var move = Vec2.zero
    /// True while the jump button is held.
    public var jump = false
    /// True while the button of the grapple line is held.
    public var tool = false
    /// True while the pickaxe button is held. It knocks animals back, and digs even from a wall.
    public var swing = false
    public init(move: Vec2 = .zero, jump: Bool = false, tool: Bool = false, swing: Bool = false) {
        (self.move, self.jump, self.tool, self.swing) = (move, jump, tool, swing)
    }
}

/// Things that happened during a step, for sound, vibration and particles.
public enum Event: Equatable, Sendable {
    case hit(Cell, Material)
    case broke(Cell, Material)
    case collected(Ore)
    case packFull(Cell)
    case tooHard(Cell)
    case jumped, landed(speed: Double)
    case boulderLoosened(Cell), boulderLanded(Cell)
    case found(Find)
    /// Something that stood in a cave has been broken open.
    case smashed(Cell)
    /// Every Elara has been found and Finn's room is now open.
    case nurseryOpened
    case steamLift
    /// The first time the player gets to a layer or the Seam.
    case reached(LiftStop)
    case hurt, fainted, lampOut
    /// The daruma got her up again, and the hot-spring stone brought back a heart.
    case rose, healed
    /// The rocket has caught fire.
    case launched
    /// The best boots broke the ground.
    case stomped(Cell)
    /// A blast cracker went off.
    case exploded(Cell)
    /// A piece that went back into the rock to make room for a better one.
    case putBack(Ore)
    /// The pickaxe button swings the pickaxe, whether or not it meets anything.
    case swung
    /// The pickaxe has knocked an animal back.
    case struck(CreatureKind, at: Vec2)
    case grappled(Cell), grappleMissed
    /// The mirror lamp has found a seal, and the seal has crumbled.
    case sealLit(Cell), sealBroken([Cell])
    /// Loose sand slid out of a tile.
    case poured(Cell)
    case splashed(speed: Double), surfaced, swam
    /// A stone lantern has been lit, and this many are still dark.
    case lit(Cell, left: Int)
    /// All of them burn, and the way on is open.
    case gateOpened(SidePlace)
    /// The water has filled its bath again.
    case springReturned(SidePlace)
    /// The sea in a cave begins to come in, or to go out.
    case tideTurned(isRising: Bool)
    /// A garden mirror was knocked round, and a seed grew in the daylight, with this many still asleep.
    case turned(Cell), bloomed(Cell, left: Int)
    /// Finn said the word, and a door did as it was told.
    case obeyed(Cell)
    /// A bell of the bell hall sounds, because the hall sings or because she knocked it.
    case rang(Cell, note: Int, isHers: Bool)
    /// That was not the next note of the phrase.
    case misheard(Cell)
    /// She has rung a whole phrase, and this many are left.
    case sungBack(Cell, left: Int)
    /// He hands her a pebble. See FinnsPebbles.swift.
    case handedPebble(Int)
    /// An animal did something worth hearing.
    case creature(CreatureKind, CreatureAct, at: Vec2)
    /// For what was done in the village it comes a moment after play goes on.
    case earned(Achievement)
}

public struct Player: Codable, Sendable, Equatable {
    public static let halfWidth = 0.34
    public static let height = 0.88
    /// Centre of the feet.
    public var position: Vec2
    public var velocity = Vec2.zero
    public var facing = 1.0
    public var grounded = false
    /// -1 or 1 when pressed against a wall in the air, otherwise 0.
    public var wall = 0
    public var health: Int
    public var lampLeft: Double
    public var invulnerable = 0.0
    public var line: Line?
    /// Seconds of air left under water.
    public var breath = Feel.breath
    public internal(set) var isSwimming = false
}

public struct Boulder: Codable, Sendable, Equatable {
    public var x: Int
    public var y: Double
    public var speed = 0.0
    public var shake: Double
}

public struct Game: Codable, Sendable {
    public static let step = 1.0 / 120

    public internal(set) var world: World
    public internal(set) var player: Player
    public internal(set) var progress = Progress()
    /// See Achievements.swift.
    public internal(set) var deeds = Deeds()
    /// See Promises.swift.
    public internal(set) var promises = Promises()
    public private(set) var falling: [Boulder] = []
    /// See Gear.swift.
    public internal(set) var gear = Gear()
    /// Never saved. See Creatures.swift.
    public internal(set) var creatures = Creatures()
    /// Never saved.
    public internal(set) var swing = Swing()
    /// Never saved. See Garden.swift.
    public internal(set) var daylight = Daylight()
    /// The door that Finn is talking to.
    public internal(set) var finnsWord = FinnsWord()
    var finnsPockets = FinnsPockets()
    var singing = Singing()
    /// How fast a wind is carrying her sideways. Worked out anew in every step.
    var windPush: Double {
        get { gust.push }
        set { gust.push = newValue }
    }
    private var gust = Gust()

    /// Seconds simulated since the game began. Drives the steam vents.
    public private(set) var time = 0.0

    private var digCooldown = 0.0
    private var coyote = 0.0
    private var jumpBuffer = 0.0
    private var jumpWasHeld = false
    private var steerLock = 0.0
    /// Set by the jump in mid-air, until the player next touches something.
    private var hasSprung = false
    var toolWasHeld = false
    /// Seconds that a seal has been lit.
    public internal(set) var mirrorHeat = 0.0
    private var flowClock = 0.0
    private var hasSentPack = false
    private var hasUsedSpareWick = false

    public init(world: World) {
        self.world = world
        let start = Progress()
        player = Player(position: Vec2(Double(world.width) / 2, 0), health: start.maxHealth, lampLeft: start.lampSeconds)
        if world.hasStreet { player.position = villageSpot }
    }

    public var isAtSurface: Bool { player.position.y <= 0.01 }
    public var lampRadius: Double { player.lampLeft > 0 ? progress.lampRadius : progress.has(.everlastingWick) ? 3.4 : 1.6 }

    // MARK: Village

    /// Sells the pack and refills health and lamp. Only possible at the surface.
    @discardableResult
    public mutating func rest() -> Int {
        guard isAtSurface else { return 0 }
        let earned = progress.unloadPack()
        player.health = progress.maxHealth
        player.lampLeft = progress.lampSeconds
        hasSentPack = false
        hasUsedSpareWick = false
        (gear.hasRisen, gear.hasUsedKnot) = (false, false)
        if progress.assist.spared > 0 { progress.assist.spared = 0 }
        return earned
    }

    @discardableResult
    public mutating func buy(_ tool: Tool) -> Bool { isAtSurface && progress.buy(tool) }

    @discardableResult
    public mutating func buyRope() -> Bool { isAtSurface && progress.buyRope() }

    /// The caravan knot gives one on every trip, which goes before the bought ones.
    public var hasFreeRope: Bool { progress.has(.caravanKnot) && !gear.hasUsedKnot }
    public var canClimbRope: Bool { !isAtSurface && (progress.assist.freeRopes || hasFreeRope || progress.ropes > 0) }

    /// Up the rope and out, from anywhere, with everything in the pack.
    @discardableResult
    public mutating func climbRope() -> Bool {
        guard canClimbRope else { return false }
        if progress.assist.freeRopes {} else if hasFreeRope { gear.hasUsedKnot = true } else { progress.ropes -= 1 }
        player.position = villageSpot
        player.velocity = .zero
        player.grounded = true
        player.wall = 0
        player.line = nil
        player.breath = Feel.breath
        return true
    }

    @discardableResult
    public mutating func make(_ repair: Repair) -> Bool {
        guard isAtSurface, progress.make(repair) else { return false }
        goesWell()
        return true
    }

    /// The storehouse takes one load home from anywhere on each trip.
    public var canSendPack: Bool {
        progress.repairs.contains(.storehouse) && !hasSentPack && !isAtSurface && progress.packCount > 0
    }

    @discardableResult
    public mutating func sendPack() -> Int {
        guard canSendPack else { return 0 }
        hasSentPack = true
        return progress.unloadPack()
    }

    public mutating func toggleCharm(_ place: Place) {
        progress.toggle(place)
        player.health = min(player.health, progress.maxHealth)
        player.lampLeft = min(player.lampLeft, progress.lampSeconds)
    }

    // MARK: Simulation

    /// Advances the game by one fixed step.
    public mutating func advance(_ input: Input) -> [Event] {
        var events: [Event] = []
        let dt = Self.step
        player.invulnerable = max(0, player.invulnerable - dt)
        time += dt
        updateLamp(dt, &events)
        rideSteam(input, &events)
        rideWind(input, dt)
        useLine(input, dt, &events)
        movePlayer(input, dt, &events)
        smashGround(input, &events)
        dig(input, dt, &events)
        turnMirror(input, &events)
        ringBells(input, &events)
        turnVane(input, &events)
        swingPickaxe(input, dt, &events)
        burnFuses(dt, &events)
        updateBoulders(dt, &events)
        flow(dt, &events)
        breathe(dt, &events)
        warmUp(dt, &events)
        shineMirror(input, dt, &events)
        listenAtTheWall(&events)
        collectFinds(&events)
        lightLanterns(&events)
        runSpring(&events)
        climbKiln(&events)
        moveTide(&events)
        shineDaylight(dt, &events)
        listenToFinn(&events)
        takePebble(&events)
        openStashes(input, &events)
        noticeArrival(&events)
        moveCreatures(dt, &events)
        bringGoldHome()
        deeds.count(events)
        countFaints(events)
        // Looking takes as long as everything else in a step, so when nothing happens a few times a second is enough.
        if !events.isEmpty || Int(time * 4) != Int((time - dt) * 4) { events += earnAchievements().map { .earned($0) } }
        return events
    }

    /// Gold is the village's as soon as she is back, so that a house can be mended without a stop at the shop.
    private mutating func bringGoldHome() {
        guard isAtSurface, world.hasStreet, player.grounded, let gold = progress.pack[.gold] else { return }
        progress.gold += gold
        progress.pack[.gold] = nil
    }

    private mutating func updateLamp(_ dt: Double, _ events: inout [Event]) {
        // Nobody needs a lamp under the open sky.
        guard !isAtSurface, player.lampLeft > 0, sidePlace?.winds.isEmpty != false else { return }
        if progress.assist.lamp == .endless { progress.assist.spared += dt; return }
        player.lampLeft -= dt
        if player.lampLeft <= 0 {
            player.lampLeft = 0
            if progress.repairs.contains(.windmill), !hasUsedSpareWick {
                hasUsedSpareWick = true
                player.lampLeft = progress.lampSeconds / 2
                return
            }
            events.append(.lampOut)
        }
    }

    private mutating func movePlayer(_ input: Input, _ dt: Double, _ events: inout [Event]) {
        let stick = abs(input.move.x) > 0.2 ? min(max(input.move.x, -1), 1) : 0
        if stick != 0 { player.facing = stick < 0 ? -1 : 1 }

        steerLock = max(0, steerLock - dt)
        if steerLock == 0 {
            let rate = (player.grounded ? Feel.groundGrip : player.line != nil ? Feel.lineGrip : Feel.airGrip) * dt
            let speed = progress.runSpeed * (player.isSwimming && !progress.has(.divingBell) ? Feel.waterSpeed : 1)
            let change = (steerIntoHole(input) ?? stick * speed + windPush) - player.velocity.x
            player.velocity.x += min(max(change, -rate), rate)
        }

        coyote = player.grounded ? Feel.lateJump : max(0, coyote - dt)
        jumpBuffer = input.jump && !jumpWasHeld ? Feel.earlyJump : max(0, jumpBuffer - dt)
        jumpWasHeld = input.jump
        // Climbs by itself, except while she works at the wall with the pickaxe.
        if progress.assist.easyClimb, input.jump, !input.swing, player.wall != 0, Double(player.wall) * stick > 0, player.velocity.y >= 0,
           player.line == nil, !player.isSwimming { jumpBuffer = Feel.earlyJump }
        if player.grounded || player.wall != 0 { hasSprung = false }
        if jumpBuffer > 0 {
            if player.line != nil {
                // Letting go with a jump carries the swing along.
                player.line = nil
                player.velocity.y = min(player.velocity.y, 0) - progress.jumpSpeed * Feel.lineJump
                (jumpBuffer, hasSprung) = (0, false)
                events.append(.jumped)
            } else if player.isSwimming {
                // A stroke of the arms. Near the surface it is a jump out of the water.
                let isNearTop = world.waterLine(at: player.mouth) == nil
                player.velocity.y = isNearTop ? -progress.jumpSpeed * 0.92 : min(player.velocity.y, 0) * 0.4 - Feel.stroke
                (jumpBuffer, coyote) = (0, 0)
                events.append(isNearTop ? .jumped : .swam)
            } else if coyote > 0 {
                player.velocity.y = -progress.jumpSpeed
                (jumpBuffer, coyote) = (0, 0)
                events.append(.jumped)
            } else if player.wall != 0 {
                player.velocity = Vec2(Double(-player.wall) * Feel.wallPush, -progress.jumpSpeed * (progress.wears(.australia) ? 1.04 : Feel.wallJump))
                (jumpBuffer, steerLock) = (0, Feel.wallLock)
                events.append(.jumped)
            } else if progress.has(.springBoots), !hasSprung {
                player.velocity.y = -progress.jumpSpeed * (progress.wears(.madagascar) ? 1.1 : 0.92)
                (jumpBuffer, hasSprung) = (0, true)
                events.append(.jumped)
            } else if light(&events) {
                jumpBuffer = 0
            }
        }

        let isSliding = player.wall != 0 && Double(player.wall) * stick > 0
        openUmbrella(input, sliding: isSliding)
        if !fly(input, dt) { fall(input, sliding: isSliding, dt) }
        pullLine(dt)

        moveHorizontally(player.velocity.x * dt)
        let drops = input.move.y > 0.5 && input.move.y > abs(input.move.x)
        moveVertically(player.velocity.y * dt, dropsThroughHatch: drops, &events)
        player.wall = player.grounded ? 0 : touchingWall()

        let wasSwimming = player.isSwimming
        player.isSwimming = swimLine != nil
        // Water can also pour over her while she is on the way up.
        if player.isSwimming, !wasSwimming { events.append(.splashed(speed: abs(player.velocity.y))) }
        if wasSwimming, !player.isSwimming { events.append(.surfaced) }
    }

    private mutating func fall(_ input: Input, sliding: Bool, _ dt: Double) {
        if player.isSwimming {
            player.velocity.y += Feel.waterGravity * dt
            // Water slows whatever falls in, within a few tenths of a second.
            if player.velocity.y > Feel.topSink { player.velocity.y = max(Feel.topSink, player.velocity.y - 60 * dt) }
            return
        }
        // Letting go of jump early gives a shorter hop. Holding it while falling slows the fall.
        let isRising = player.velocity.y < 0
        let isHeld = input.jump || player.line != nil
        player.velocity.y += dt * (isHeld ? (isRising ? Feel.gravity : Feel.floatGravity) : (isRising ? Feel.hopGravity : Feel.gravity))
        let top = sliding ? (progress.holdsWalls ? 0 : input.swing ? Feel.topCling : Feel.topSlide) : gear.isDrifting ? Gear.drift : input.jump ? Feel.topFloat : Feel.topFall
        // Eases down to a lower top speed, so that pressing jump in a long fall is not a jolt.
        player.velocity.y = min(player.velocity.y, sliding ? top : max(top, player.velocity.y - Feel.hopGravity * dt), Feel.topFall)
    }

    /// Sand and water, a tile at a time.
    private mutating func flow(_ dt: Double, _ events: inout [Event]) {
        flowClock += dt
        guard flowClock >= World.flowInterval else { return }
        flowClock -= World.flowInterval
        let p = player.position, boulders = falling
        let moves = world.flow { cell in
            let isPlayer = p.x + Player.halfWidth > Double(cell.x) && p.x - Player.halfWidth < Double(cell.x + 1)
                && p.y > Double(cell.y) && p.y - Player.height < Double(cell.y + 1)
            return isPlayer || boulders.contains { $0.x == cell.x && abs($0.y - Double(cell.y)) < 1 }
        }
        for move in moves {
            events.append(.poured(move.from))
            loosenBoulder(above: move.from, &events)
        }
    }

    /// Digging down while standing across two tiles opens only one of them. Slide over it, so the player drops in.
    private func steerIntoHole(_ input: Input) -> Double? {
        guard player.grounded, input.move.y > 0.5, input.move.y > abs(input.move.x) else { return nil }
        let column = Int(player.position.x.rounded(.down))
        guard !world.isSolid(column, Int((player.position.y + 0.01).rounded(.down))) else { return nil }
        return min(max((Double(column) + 0.5 - player.position.x) * 12, -3), 3)
    }

    private func overlapsSolid(_ position: Vec2) -> Bool {
        let e = 1e-6
        let columns = Int((position.x - Player.halfWidth + e).rounded(.down))
            ... Int((position.x + Player.halfWidth - e).rounded(.down))
        let rows = Int((position.y - Player.height + e).rounded(.down))
            ... Int((position.y - e).rounded(.down))
        return rows.contains { y in columns.contains { world.isSolid($0, y) } }
    }

    private mutating func moveHorizontally(_ dx: Double) {
        guard dx != 0 else { return }
        var next = player.position
        next.x += dx
        if overlapsSolid(next) {
            let edge = player.position.x + (dx > 0 ? Player.halfWidth : -Player.halfWidth)
            next.x = dx > 0
                ? (edge - 1e-6).rounded(.up) - Player.halfWidth
                : (edge + 1e-6).rounded(.down) + Player.halfWidth
            player.velocity.x = 0
        }
        if world.hasStreet, next.y <= 0, !World.street.contains(next.x) {
            next.x = min(max(next.x, World.street.lowerBound), World.street.upperBound)
            player.velocity.x = 0
        }
        player.position.x = next.x
    }

    private mutating func moveVertically(_ dy: Double, dropsThroughHatch: Bool, _ events: inout [Event]) {
        var next = player.position
        next.y += dy
        let wasGrounded = player.grounded
        player.grounded = false
        if dy < 0, overlapsSolid(next), let slip = cornerSlip(at: next) { next.x += slip }
        if overlapsSolid(next) {
            if dy > 0 {
                next.y = (player.position.y - 1e-6).rounded(.up)
                player.grounded = true
                if !wasGrounded { events.append(.landed(speed: player.velocity.y)) }
            } else {
                next.y = (player.position.y - Player.height + 1e-6).rounded(.down) + Player.height
            }
            player.velocity.y = 0
        } else if dy > 0, !dropsThroughHatch, player.position.y <= 1e-6, next.y > 0, world.isHatch(under: next.x) {
            next.y = 0
            player.grounded = true
            if !wasGrounded { events.append(.landed(speed: player.velocity.y)) }
            player.velocity.y = 0
        }
        player.position = next
    }

    /// The step sideways that clears a corner overhead, if a small one does.
    /// It never goes against the way the player is moving.
    private func cornerSlip(at blocked: Vec2) -> Double? {
        for side in [-1.0, 1.0] where player.velocity.x * side >= 0 {
            let edge = blocked.x - side * Player.halfWidth
            // Line the trailing edge up with the next column.
            let slip = (side > 0 ? edge.rounded(.up) : edge.rounded(.down)) - edge
            guard abs(slip) <= Feel.cornerSlip else { continue }
            let beside = Vec2(player.position.x + slip, player.position.y)
            if !overlapsSolid(Vec2(blocked.x + slip, blocked.y)), !overlapsSolid(beside) { return slip }
        }
        return nil
    }

    private func touchingWall() -> Int {
        for side in [-1, 1] {
            var probe = player.position
            probe.x += Double(side) * 0.05
            if overlapsSolid(probe) { return side }
        }
        return 0
    }

    /// Steam throws the player upward, higher than any jump.
    private mutating func rideSteam(_ input: Input, _ events: inout [Event]) {
        let p = player.position, isSailing = input.jump && progress.has(.umbrella) && !player.isSwimming
        for vent in world.vents where vent.isBlowing(at: time) {
            let height = Double(vent.cell.y + 1) - p.y
            guard abs(p.x - Double(vent.cell.x) - 0.5) < 0.6, height > -0.1, height < Vent.reach + (isSailing ? Gear.sail : 0),
                  world.isSolid(vent.cell.x, vent.cell.y + 1)
            else { continue }
            if player.velocity.y > -8 { events.append(.steamLift) }
            player.velocity.y = min(player.velocity.y, progress.wears(.iceland) ? -16 : -13)
            player.grounded = false
            coyote = 0
            return
        }
    }

    private mutating func collectFinds(_ events: inout [Event]) {
        let p = player.position
        guard let index = world.hidden.firstIndex(where: {
            abs(p.x - Double($0.cell.x) - 0.5) < 0.8 && abs(p.y - Double($0.cell.y) - 1) < 0.9
        }) else { return }
        let find = world.hidden.remove(at: index).find
        progress.finds.insert(find)
        events.append(.found(find))
        if find == .finn { hideFinnsJars() }
    }

    // MARK: Digging

    /// The tile the stick is pushing into, if the player is close enough to hit it.
    /// Walls only break from firm ground, or in water, or for the pickaxe button. Otherwise nobody could climb one.
    public func digTarget(_ input: Input) -> Cell? {
        var (dx, dy) = (input.move.x, input.move.y)
        if input.swing, max(abs(dx), abs(dy)) <= 0.35 { (dx, dy) = (player.facing, 0) }
        guard input.swing || max(abs(dx), abs(dy)) > 0.5 else { return nil }
        let column = Int(player.position.x.rounded(.down))
        let row = Int((player.position.y - Player.height / 2).rounded(.down))
        let target: Cell
        if abs(dx) >= abs(dy) {
            guard player.grounded || player.isSwimming || input.swing else { return nil }
            target = Cell(column + (dx > 0 ? 1 : -1), row)
            let gap = dx > 0
                ? Double(target.x) - (player.position.x + Player.halfWidth)
                : (player.position.x - Player.halfWidth) - Double(target.x + 1)
            // Pushing digs only what she leans on. A swing reaches the tile beside her from anywhere in a shaft.
            guard gap < (input.swing ? 0.7 : 0.1) else { return nil }
        } else if dy > 0 {
            guard player.grounded else { return nil }
            target = Cell(column, Int((player.position.y + 0.01).rounded(.down)))
        } else {
            target = Cell(column, row - 1)
        }
        return world.canBeDug(target) ? target : nil
    }

    private mutating func dig(_ input: Input, _ dt: Double, _ events: inout [Event]) {
        digCooldown = max(0, digCooldown - dt)
        guard digCooldown == 0, let cell = digTarget(input) else { return }
        digCooldown = progress.digInterval
        let row = Int((player.position.y - Player.height / 2).rounded(.down)), column = Int(player.position.x.rounded(.down))
        // Down or up the best pickaxe opens the tiles on both sides, and along a tunnel the two above, so that the floor stays whole.
        let isUpright = cell.x == column
        let beside = !progress.digsWide ? [] : isUpright ? [Cell(-1, 0), Cell(1, 0)] : [Cell(0, -1), Cell(0, -2)]
        let behind = Cell((cell.x - column).signum(), isUpright ? (cell.y - row).signum() : 0)
        for step in progress.strikesThrough ? [Cell(0, 0), behind] : [Cell(0, 0)] {
            for side in [Cell(0, 0)] + beside {
                let place = Cell(cell.x + step.x + side.x, cell.y + step.y + side.y)
                // Only the tile she aims at says that it is too hard.
                if place == cell || world[place.x, place.y].material.requiredPickaxe <= progress.level(.pickaxe) { strike(place, &events) }
            }
        }
    }

    private mutating func strike(_ cell: Cell, _ events: inout [Event]) {
        var tile = world[cell.x, cell.y]
        guard let toughness = tile.material.toughness, world.canBeDug(cell) else { return }
        guard progress.level(.pickaxe) >= tile.material.requiredPickaxe else {
            events.append(.tooHard(cell))
            return
        }
        tile.damage += progress.pickPower
        guard tile.damage >= toughness else {
            world[cell.x, cell.y] = tile
            events.append(.hit(cell, tile.material))
            return
        }

        open(cell, &events)
        if let ore = tile.ore { loosenVein(of: ore, from: cell, &events) }
    }

    /// Breaks a tile, whatever it takes, and picks up what is in it.
    mutating func open(_ cell: Cell, _ events: inout [Event]) {
        let tile = world[cell.x, cell.y]
        world[cell.x, cell.y] = Tile(.air)
        events.append(.broke(cell, tile.material))
        if let ore = tile.ore { take(ore, from: cell, &events) }
        world.disturb(cell)
        loosenBoulder(above: cell, &events)
    }

    /// Breaks a boulder, even one that is about to fall.
    mutating func clearBoulder(_ cell: Cell, _ events: inout [Event]) {
        falling.removeAll { $0.x == cell.x && $0.y == Double(cell.y) }
        open(cell, &events)
    }

    mutating func take(_ ore: Ore, from cell: Cell, _ events: inout [Event]) {
        if progress.hasRoom(for: ore) {
            let hasRoomForTwo = progress.isWeightless(ore) || progress.packLoad + 2 <= progress.packCapacity
            let twins = progress.wears(.botswana) && ore != .gold && hasRoomForTwo && (cell.x &* 7 &+ cell.y &* 13) % 5 == 0
            progress.pack[ore, default: 0] += twins ? 2 : 1
            events.append(.collected(ore))
        } else if let cheap = progress.swap(for: ore) {
            progress.pack[cheap] = progress.pack[cheap, default: 0] > 1 ? progress.pack[cheap]! - 1 : nil
            progress.pack[ore, default: 0] += 1
            returnToMountain(cheap, near: cell)
            events += [.putBack(cheap), .collected(ore)]
        } else {
            returnToMountain(ore, near: cell)
            events.append(.packFull(cell))
        }
    }

    // MARK: Boulders

    mutating func loosenBoulder(above cell: Cell, _ events: inout [Event]) {
        let above = Cell(cell.x, cell.y - 1)
        guard world[above.x, above.y].material == .boulder,
              !falling.contains(where: { $0.x == above.x && $0.y == Double(above.y) })
        else { return }
        falling.append(Boulder(x: above.x, y: Double(above.y), shake: 0.7))
        events.append(.boulderLoosened(above))
    }

    private mutating func updateBoulders(_ dt: Double, _ events: inout [Event]) {
        var remaining: [Boulder] = []
        // Lowest first, so a stack falls without landing on itself.
        for var boulder in falling.sorted(by: { $0.y > $1.y }) {
            if boulder.shake > 0 {
                boulder.shake -= dt
                if boulder.shake <= 0 {
                    let cell = Cell(boulder.x, Int(boulder.y))
                    world[cell.x, cell.y] = Tile(.air)
                    world.disturb(cell)
                    loosenBoulder(above: cell, &events)
                }
                remaining.append(boulder)
                continue
            }
            boulder.speed = min(boulder.speed + 30 * dt, 16)
            let next = boulder.y + boulder.speed * dt
            let below = Int(next.rounded(.down)) + 1
            if world.isSolid(boulder.x, below) {
                world[boulder.x, below - 1] = Tile(.boulder)
                world.pushWater(outOf: Cell(boulder.x, below - 1))
                events.append(.boulderLanded(Cell(boulder.x, below - 1)))
                if hits(boulder) { crush(by: Cell(boulder.x, below - 1), &events) }
            } else {
                boulder.y = next
                if hits(boulder) { struck(&events) }
                remaining.append(boulder)
            }
        }
        // `loosenBoulder` may have added to `falling` while this loop ran.
        let known = Set(remaining.map { Cell($0.x, Int($0.y)) })
        remaining += falling.filter { $0.shake == 0.7 && !known.contains(Cell($0.x, Int($0.y))) }
        falling = remaining
    }

    private func hits(_ boulder: Boulder) -> Bool {
        let p = player.position
        return p.x + Player.halfWidth > Double(boulder.x) + 0.08
            && p.x - Player.halfWidth < Double(boulder.x) + 0.92
            && p.y > boulder.y && p.y - Player.height < boulder.y + 1
    }

    /// A boulder that comes to rest on the player shatters, so nobody is ever trapped inside one.
    private mutating func crush(by cell: Cell, _ events: inout [Event]) {
        world[cell.x, cell.y] = Tile(.air)
        world.disturb(cell)
        events.append(.broke(cell, .boulder))
        struck(&events)
    }

    private mutating func struck(_ events: inout [Event]) {
        if !progress.wears(.rapaNui) { hurt(&events) }
    }

    mutating func hurt(_ events: inout [Event]) {
        guard player.invulnerable == 0, !progress.assist.staysWell else { return }
        player.invulnerable = 1.2
        player.health -= 1
        gear.unhurt = 0
        events.append(.hurt)
        guard player.health <= 0 else { return }
        if progress.has(.daruma), !gear.hasRisen {
            (gear.hasRisen, player.health, player.invulnerable) = (true, 1, 2.5)
            player.breath = Feel.breath
            events.append(.rose)
            return
        }
        events.append(.fainted)
        wakeInVillage()
    }

    private mutating func wakeInVillage() {
        let feet = player.position
        let cell = Cell(Int(feet.x.rounded(.down)), Int((feet.y - Player.height / 2).rounded(.down)))
        for ore in progress.dropOre() { returnToMountain(ore, near: cell) }
        player.position = villageSpot
        player.velocity = .zero
        player.wall = 0
        player.line = nil
        player.breath = Feel.breath
        rest()
    }

    /// Dropped ore settles into the nearest rock, so the mountain never runs short and nothing is lost for good.
    private mutating func returnToMountain(_ ore: Ore, near place: Cell) {
        // What is lost in a place beside the mountain turns up under its doorway, near the top.
        let cell = SidePlace.at(row: place.y).map { Cell(min(max(Int($0.door), 4), world.width - 5), 8) } ?? place
        for reach in 2..<max(world.width, world.height) {
            for dy in -reach...reach {
                let edge = abs(dy) == reach
                for dx in stride(from: -reach, through: reach, by: edge ? 1 : reach * 2) {
                    let (x, y) = (cell.x + dx, cell.y + dy)
                    let tile = world[x, y]
                    guard y > 0, tile.ore == nil, tile.material.toughness != nil,
                          tile.material.requiredPickaxe <= progress.level(.pickaxe) else { continue }
                    world[x, y].ore = ore
                    return
                }
            }
        }
        // There is no rock left to hold it.
        progress.coins += progress.value(of: ore)
    }

    /// The way home from anywhere, even a spot with no way out. It costs the same as fainting.
    public mutating func giveUp() {
        if !isAtSurface { wakeInVillage() }
    }
}
