import GameCore

/// The sounds of things that go on for a while or break many tiles at once, which no single event tells about.
struct GearSounds {
    private var wasDrifting = false, wasFlying = false, hasFlown = false, wasDiving = false, wasOnWall = false
    private var hasPointed = false
    /// The door that Finn talks to, and whether it has begun to open.
    private var door: Cell?, isOpening = false
    /// Gold that has glinted already, and the steps until the next may.
    private var glinted: Set<Cell> = []
    private var glintRest = 0
    /// How near gold has to be to be heard, in tiles, and the steps between two times.
    private static let glintReach = 5, glintPause = Int(14 / Game.step)

    /// Call after every step of the rules.
    mutating func cues(_ game: Game, _ input: Input, _ events: [Event]) -> [String] {
        var cues: [String] = []
        let gear = game.gear
        if gear.isDrifting != wasDrifting { cues.append(gear.isDrifting ? "umbrella_opens" : "umbrella_shut") }
        if wasFlying, !gear.isFlying { cues.append("rocket_spent") }
        if gear.isFlying { hasFlown = true }
        if hasFlown, game.player.grounded {
            hasFlown = false
            cues.append("rocket_ready")
        }
        (wasDrifting, wasFlying) = (gear.isDrifting, gear.isFlying)
        let isDiving = game.isDiving(input)
        if isDiving, !wasDiving { cues.append("ground_dive") }
        wasDiving = isDiving
        // Only once she holds on, not while she brushes past on the way up.
        let isOnWall = game.progress.holdsWalls && game.player.wall != 0 && game.player.velocity.y >= 0
        if isOnWall, !wasOnWall { cues.append("wall_grip_\(Int.random(in: 1...2))") }
        wasOnWall = isOnWall
        cues += pointing(game) + glints(game) + doors(game)
        if let many = Self.many(game, events) { cues.append("\(many)_\(Int.random(in: 1...3))") }
        return cues
    }

    /// The answers of Finn's doors are in tune with his music, so they are always played at the same pitch.
    static func hasTune(_ name: String) -> Bool { name.hasPrefix("door_obeys") || name == "way_opens" }

    /// The sunstone says once on each trip that it has found a way to point.
    private mutating func pointing(_ game: Game) -> [String] {
        if game.isAtSurface { hasPointed = false }
        guard !game.isAtSurface, !hasPointed, game.player.grounded, game.sunstoneTarget != nil else { return [] }
        hasPointed = true
        return ["sunstone_points"]
    }

    /// A door that Finn talks to thinks about it, and then does as it is told. The smaller it is, the higher it sounds.
    private mutating func doors(_ game: Game) -> [String] {
        let told = game.finnsWord.door
        if told != door {
            (door, isOpening) = (told, false)
            return told == nil ? [] : ["door_listens_\(Int.random(in: 1...2))"]
        }
        guard let told, !isOpening, game.opening(of: told) > 0 else { return [] }
        isOpening = true
        guard let number = game.sidePlace?.finnsDoors.firstIndex(where: { $0.last == told }) else { return ["way_opens"] }
        return ["door_obeys_\(number + 1)"]
    }

    /// Gold that a bright lamp shows inside the rock rings softly when she first comes near.
    private mutating func glints(_ game: Game) -> [String] {
        if glintRest > 0 { glintRest -= 1; return [] }
        guard game.progress.seesGold || game.progress.seesOre, !game.isAtSurface else { return [] }
        let here = Cell(Int(game.player.position.x.rounded(.down)), Int((game.player.position.y - 0.5).rounded(.down))), reach = Self.glintReach
        // Looking a few times a second is enough.
        glintRest = 20
        for y in (here.y - reach)...(here.y + reach) { for x in (here.x - reach)...(here.x + reach) where game.world[x, y].ore == .gold {
            guard glinted.insert(Cell(x, y)).inserted else { continue }
            glintRest = Self.glintPause
            return ["gold_glints_\(Int.random(in: 1...3))"]
        } }
        return []
    }

    /// One sound for several tiles that break in the same step. Nil when each of them speaks for itself.
    static func many(_ game: Game, _ events: [Event]) -> String? {
        let broken = events.filter { if case .broke = $0 { true } else { false } }.count
        guard broken > 1 else { return nil }
        let isLoud = events.contains { event in
            switch event {
            case .exploded, .stomped: true
            default: false
            }
        }
        if isLoud { return nil }
        if broken > 3 || game.progress.has(.masonsHammer) && !game.progress.strikesThrough { return "vein_falls" }
        return game.progress.digsWide ? "wide_blow" : "pierce"
    }

    /// True for a tile that is already heard in the one sound for all of them.
    static func isDrowned(_ event: Event, in events: [Event], _ game: Game) -> Bool {
        guard case .broke = event else { return false }
        return many(game, events) != nil || events.contains { other in
            switch other {
            case .exploded, .stomped: true
            default: false
            }
        }
    }
}

/// Finn on her back. He has no voice: his cloth, his wooden beads and his music box are what is heard of him.
struct FinnSounds {
    private var rides = false, hides = false, sleeps = false

    /// Call once a frame.
    /// - Parameter isUp: false while he is still climbing on. In a game that goes on he sits there from the start.
    mutating func cues(rides: Bool, isUp: Bool, hides: Bool, sleeps: Bool, _ events: [Event]) -> [String] {
        var cues: [String] = []
        if rides, !self.rides, !isUp { cues.append("finn_climbs") }
        if rides, self.rides {
            if hides != self.hides { cues.append("finn_hides_\(hides ? 1 : 2)") }
            if sleeps, !self.sleeps { cues.append("finn_dozes") }
            let isJolted = events.contains { if case .landed(let speed) = $0 { speed >= 7 } else { false } }
            if isJolted, !hides { cues.append("finn_bounces_\(Int.random(in: 1...3))") }
        }
        (self.rides, self.hides, self.sleeps) = (rides, hides, sleeps)
        return cues
    }
}
