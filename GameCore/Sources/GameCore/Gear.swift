/// The paper umbrella, blast crackers, the festival rocket, and what the best boots do.
public struct Gear: Codable, Sendable, Equatable {
    /// A cracker that has been lit, and the seconds until it goes off.
    public struct Cracker: Codable, Sendable, Equatable {
        public let cell: Cell
        public internal(set) var fuse: Double
    }

    public internal(set) var crackers: [Cracker] = []
    /// Seconds of flight left. Landing fills it.
    public internal(set) var fuel = Self.flight
    public internal(set) var isFlying = false
    /// True while the umbrella is up.
    public internal(set) var isDrifting = false
    /// Seconds since she was last hurt, for the hot-spring stone.
    var unhurt = 0.0
    /// What the daruma and the caravan knot have done on this trip.
    public internal(set) var hasRisen = false
    public internal(set) var hasUsedKnot = false

    public init() {}

    public static let flight = 2.0, fuseTime = 1.2
    /// Tiles from its middle that a cracker clears.
    static let blast = 2.0
    /// Tiles a second: how fast the rocket climbs and gathers speed, and how fast she sinks under the umbrella.
    static let climb = 8.5, thrust = 40.0, drift = 3.0
    /// How much higher steam carries an open umbrella, in tiles.
    static let sail = 4.0
    /// Speed of a landing that breaks the ground with the best boots, a fall of about four tiles, and how deep it goes.
    static let smash = 15.0, smashDepth = 2
    /// Seconds until the hot-spring stone brings a heart back, and the most tiles that one blow of the mason's hammer loosens.
    static let healing = 60.0, vein = 12
}

extension Progress {
    public static let crackerPrice = 30, crackerLimit = 5, rocketPrice = 6000
    public var canBuyCracker: Bool { crackers < Self.crackerLimit && coins >= Self.crackerPrice }
    /// The people of the festival hall make it.
    public var isRocketForSale: Bool { repairs.contains(.festivalHall) && !hasRocket }

    @discardableResult
    public mutating func buyCracker() -> Bool {
        guard canBuyCracker else { return false }
        coins -= Self.crackerPrice
        crackers += 1
        return true
    }

    @discardableResult
    public mutating func buyRocket() -> Bool {
        guard isRocketForSale, coins >= Self.rocketPrice else { return false }
        coins -= Self.rocketPrice
        hasRocket = true
        return true
    }

    /// Good boots hold on to a wall, and the best ones break the ground after a long fall.
    public var holdsWalls: Bool { level(.boots) >= 3 }
    public var smashesGround: Bool { level(.boots) >= 5 }
    /// A good pack gives up its cheapest piece for a better one.
    public var swapsOre: Bool { level(.pack) >= 3 }
    /// The best pickaxe opens three tiles side by side.
    public var digsWide: Bool { level(.pickaxe) >= 5 }
    /// The best lamp makes every ore glint from inside the rock.
    public var seesOre: Bool { level(.lamp) >= 5 }

    /// Pieces that take up room. Gold never does, so the load is never more than the pack holds.
    public var packLoad: Int { pack.reduce(0) { $0 + ($1.key == .gold || isWeightless($1.key) ? 0 : $1.value) } }
    func isWeightless(_ ore: Ore) -> Bool { has(.baobabGourd) && (ore == .copper || ore == .silver) }
    /// Gold always fits, so a full pack never costs the player a repair.
    func hasRoom(for ore: Ore) -> Bool { ore == .gold || isWeightless(ore) || !isPackFull }

    /// The piece that a full pack puts back to make room, or nil when it has nothing cheaper.
    func swap(for ore: Ore) -> Ore? {
        guard swapsOre else { return nil }
        return pack.filter { $0.value > 0 && $0.key != .gold && !isWeightless($0.key) && $0.key.value < ore.value }.keys.min { $0.value < $1.value }
    }
}

extension Game {
    // MARK: In the shop

    @discardableResult
    public mutating func buyCracker() -> Bool { isAtSurface && progress.buyCracker() }

    @discardableResult
    public mutating func buyRocket() -> Bool { isAtSurface && progress.buyRocket() }

    // MARK: Umbrella and rocket

    /// The rocket starts with a press of the jump button in mid-air, when there is no other jump left to make, and burns while it is held.
    mutating func light(_ events: inout [Event]) -> Bool {
        guard progress.hasRocket, gear.fuel > 0, !player.isSwimming, player.line == nil else { return false }
        gear.isFlying = true
        events.append(.launched)
        return true
    }

    /// Returns true while the rocket carries her, so that nothing pulls her down.
    mutating func fly(_ input: Input, _ dt: Double) -> Bool {
        if player.grounded { gear.fuel = Gear.flight }
        guard gear.isFlying else { return false }
        guard input.jump, gear.fuel > 0, !player.grounded, !player.isSwimming, player.line == nil else { gear.isFlying = false; return false }
        gear.fuel = max(0, gear.fuel - dt)
        player.velocity.y = max(-Gear.climb, player.velocity.y - Gear.thrust * dt)
        return true
    }

    /// The umbrella opens as she comes down with the jump button held.
    mutating func openUmbrella(_ input: Input, sliding: Bool) {
        gear.isDrifting = progress.has(.umbrella) && input.jump && !sliding && !player.grounded && !player.isSwimming
            && player.line == nil && !gear.isFlying && player.velocity.y > (gear.isDrifting ? 0 : Gear.drift)
    }

    // MARK: Boots

    /// True while she comes down fast enough to break the ground.
    public func isDiving(_ input: Input) -> Bool {
        progress.smashesGround && input.move.y > 0.5 && !player.grounded && !player.isSwimming && !isAtSurface && player.velocity.y >= Gear.smash
    }

    /// Coming down hard with the stick held down breaks the ground under her feet.
    mutating func smashGround(_ input: Input, _ events: inout [Event]) {
        guard progress.smashesGround, input.move.y > 0.5, player.grounded, !isAtSurface else { return }
        guard events.contains(where: { if case .landed(let speed) = $0 { speed >= Gear.smash } else { false } }) else { return }
        let middle = Int(player.position.x.rounded(.down)), row = Int((player.position.y + 0.01).rounded(.down))
        var isBroken = false
        for y in row..<(row + Gear.smashDepth) { for x in (middle - 1)...(middle + 1) where canOpen(Cell(x, y)) {
            open(Cell(x, y), &events)
            isBroken = true
        } }
        if isBroken { events.append(.stomped(Cell(middle, row))) }
    }

    // MARK: Blast crackers

    public var canLightCracker: Bool { !isAtSurface && progress.crackers > 0 }

    /// Sets one down where she stands. It never hurts her, but it may loosen what will.
    @discardableResult
    public mutating func lightCracker() -> Bool {
        guard canLightCracker else { return false }
        progress.crackers -= 1
        let cell = Cell(Int(player.position.x.rounded(.down)), Int((player.position.y - Player.height / 2).rounded(.down)))
        gear.crackers.append(Gear.Cracker(cell: cell, fuse: Gear.fuseTime))
        return true
    }

    mutating func burnFuses(_ dt: Double, _ events: inout [Event]) {
        guard !gear.crackers.isEmpty else { return }
        for index in gear.crackers.indices { gear.crackers[index].fuse -= dt }
        let ready = gear.crackers.filter { $0.fuse <= 0 }
        gear.crackers.removeAll { $0.fuse <= 0 }
        for cracker in ready { blast(cracker.cell, &events) }
    }

    private mutating func blast(_ middle: Cell, _ events: inout [Event]) {
        events.append(.exploded(middle))
        let reach = Int(Gear.blast)
        // From the bottom up, so that a rock which is loosened has nothing left to land on.
        for y in stride(from: middle.y + reach, through: middle.y - reach, by: -1) { for x in (middle.x - reach)...(middle.x + reach) {
            let cell = Cell(x, y), (dx, dy) = (Double(x - middle.x), Double(y - middle.y))
            guard dx * dx + dy * dy <= Gear.blast * Gear.blast else { continue }
            if world[x, y].material == .boulder, !world.isInPuzzle(cell) {
                clearBoulder(cell, &events)
            } else if canOpen(cell) {
                open(cell, &events)
            }
        } }
        let place = Vec2(Double(middle.x) + 0.5, Double(middle.y) + 0.5)
        for index in creatures.all.indices {
            let gap = Vec2(creatures.all[index].middle.x - place.x, creatures.all[index].middle.y - place.y)
            guard gap.x * gap.x + gap.y * gap.y < 9, creatures.all[index].dizzy == 0, !creatures.all[index].isGone else { continue }
            creatures.all[index].knock(gap.x < 0 ? -1 : 1)
        }
    }

    private func canOpen(_ cell: Cell) -> Bool {
        world.canBeDug(cell) && world[cell.x, cell.y].material.requiredPickaxe <= progress.level(.pickaxe)
    }
}

extension World {
    /// True in a room that asks for an ability. A boulder can be part of its wall there, so crackers leave it alone.
    func isInPuzzle(_ cell: Cell) -> Bool {
        room(at: cell.x, cell.y).flatMap { Room.named($0.name) }.map { !$0.needs.isEmpty } ?? false
    }
}
