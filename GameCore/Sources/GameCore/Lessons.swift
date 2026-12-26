/// One thing to learn, told in one line at the moment it is needed.
public enum Lesson: String, Codable, Sendable, ByCase {
    case walk, jump, hatch, digDown, climb, swing, full, lamp, pickaxe, digAside, sell, lift, shop, mend

    public var text: String {
        switch self {
        case .walk: "Touch and drag to walk"
        case .jump: "Press the arrow to jump. Hold it to fall slowly"
        case .hatch: "The way down is under the red gate. Stand on the hatch and pull down"
        case .digDown: "Pull down to dig"
        case .pickaxe: "Press the pickaxe to dig the way you face. Push up or down to aim"
        case .digAside: "Standing on the ground, push into a wall to dig through it"
        case .climb: "To climb, push against a wall and jump, again and again"
        case .swing: "Careful! Press the pickaxe to knock it back"
        case .full: "Your pack is full. Climb out and sell it at the shop"
        case .lamp: "Your lamp is burning low. Time to head home"
        case .sell: "Sell your ore at the shop, just left of the red gate"
        case .lift: "Mend the lift with your gold. It stands just right of the red gate"
        case .shop: "The shop by the shrine has better tools, and ropes that take you home"
        case .mend: "Stand at a broken house to mend it with gold"
        }
    }
}

/// What she has learned, and what to say now. It only watches the game, and the app keeps it beside the settings.
public struct Lessons: Codable, Sendable, Equatable {
    public private(set) var learned: Set<Lesson> = []
    /// The one to show, or nil.
    public private(set) var current: Lesson?
    /// Seconds the current one has been up, and how long each has been up in all.
    private var shown = 0.0
    private var total: [Lesson: Double] = [:]
    private var pause = 0.0
    private var walked = 0.0, wallJumps = 0, lastX: Double?

    /// Long enough to read, however quickly it is done. One that isn't taken up goes away after a while, and comes back later.
    static let least = 2.5, most = 9.0, rest = 20.0, enough = 40.0

    /// Whoever has played before knows how to move.
    public init(for game: Game) {
        guard !game.progress.repairs.isEmpty || game.progress.reached.count > 1 || !game.progress.finds.isEmpty else { return }
        learned = [.walk, .jump, .digDown, .digAside]
    }

    /// Starts again from the beginning.
    public mutating func forget() { self = Lessons(learned: []) }
    private init(learned: Set<Lesson>) { self.learned = learned }

    /// `isHidden` is true while something else is up to read. The time of a lesson stands still then, and only danger goes ahead.
    public mutating func update(_ dt: Double, _ game: Game, _ input: Input, _ events: [Event], isHidden: Bool = false) {
        watch(game, input, events)
        if isHidden, current != .swing, learned.contains(.swing) || !isDue(.swing, game) { return }
        pause = max(0, pause - dt)
        if let lesson = current {
            shown += dt
            total[lesson, default: 0] += dt
            let isPast = learned.contains(lesson) || !isDue(lesson, game)
            if total[lesson, default: 0] > Self.enough { learned.insert(lesson) }
            // Danger does not wait for something else to be read.
            let isUrgent = lesson != .swing && !learned.contains(.swing) && isDue(.swing, game)
            guard isUrgent || isPast && shown > Self.least || shown > Self.most else { return }
            if shown > Self.most, !isPast { pause = Self.rest } else { pause = isUrgent ? 0 : 0.6 }
            (current, shown) = (nil, 0)
        }
        if !learned.contains(.swing), isDue(.swing, game) { current = .swing; return }
        guard pause == 0 else { return }
        current = Lesson.allCases.first { !learned.contains($0) && isDue($0, game) }
    }

    private mutating func watch(_ game: Game, _ input: Input, _ events: [Event]) {
        let player = game.player
        if let lastX, abs(input.move.x) > 0.2 { walked += min(abs(player.position.x - lastX), 0.5) }
        lastX = player.position.x
        if walked > 1.5 { learned.insert(.walk) }
        if player.position.y > 0.5 { learned.insert(.hatch) }
        for event in events {
            switch event {
            case .jumped:
                learned.insert(.jump)
                if player.wall != 0 || !player.grounded && abs(player.velocity.x) > 4 { wallJumps += 1 }
                if wallJumps >= 4 { learned.insert(.climb) }
            case .broke:
                if input.swing { learned.insert(.pickaxe) }
                if input.move.y > abs(input.move.x) { learned.insert(.digDown) } else if abs(input.move.x) > abs(input.move.y) { learned.insert(.digAside) }
            case .struck: learned.insert(.swing)
            default: break
            }
        }
        if game.progress.hasTraded { learned.insert(.sell) }
        if !game.progress.repairs.isEmpty { learned.insert(.mend) }
        if game.progress.repairs.contains(.lift) { learned.insert(.lift) }
        if game.progress.ropes > 0 || Tool.allCases.contains(where: { game.progress.level($0) > 0 }) { learned.insert(.shop) }
    }

    private func isDue(_ lesson: Lesson, _ game: Game) -> Bool {
        let player = game.player, progress = game.progress, isHome = game.isAtSurface, isNew = progress.repairs.isEmpty
        return switch lesson {
        case .walk: isHome
        case .jump: isHome && learned.contains(.walk)
        // Down first, and later again only while nothing can be bought or mended yet.
        case .hatch: isHome && learned.contains(.jump) && isNew
        case .digDown: !isHome && player.grounded
        case .pickaxe: !isHome && player.grounded && learned.contains(.digDown)
        case .digAside: !isHome && player.grounded && learned.contains(.digDown) && player.position.y > 3
        case .climb: player.position.y > 3 && (progress.isPackFull || player.lampLeft < progress.lampSeconds * 0.5 || player.position.y > 14)
        case .swing: !isHome && game.creatures.all.contains {
            ($0.kind.canHurt || $0.kind == .penguin) && $0.dizzy == 0 && ($0.mood == .notice || $0.mood == .act)
                && abs($0.position.x - player.position.x) < 4.5 && abs($0.position.y - player.position.y) < 1.5
        }
        case .full: !isHome && progress.isPackFull && progress.repairs.isEmpty
        case .lamp: !isHome && player.lampLeft < progress.lampSeconds * 0.25
        case .sell: isHome && progress.packCount > 0
        // She has just come up the long way, so this is when it is welcome.
        case .lift: isHome && progress.gold >= Repair.lift.gold && progress.isAvailable(.lift)
        case .shop: isHome && progress.coins >= Progress.ropePrice
        case .mend: isHome && progress.gold >= Repair.lanterns.gold
        }
    }
}

/// Where somebody new has to go next in the street. A sign stands over it until they have been there once.
public enum Signpost: Sendable, Equatable {
    case hatch, sell, tools, lift

    /// Its column in the street.
    public var column: Double {
        switch self {
        case .hatch: Double(World.mouth.lowerBound + World.mouth.upperBound) / 2
        case .sell, .tools: World.shop
        case .lift: World.liftHouse
        }
    }
}

extension Progress {
    /// True once something has been sold, bought or mended.
    var hasTraded: Bool { coins > 0 || ropes > 0 || !levels.isEmpty || !repairs.isEmpty }
}

extension Game {
    public var signpost: Signpost? {
        guard isAtSurface, world.hasStreet else { return nil }
        if !progress.hasTraded { return progress.packCount > 0 ? .sell : progress.gold >= Repair.lift.gold ? .lift : .hatch }
        if progress.levels.isEmpty, progress.repairs.count < 2, goals.contains(where: { if case .tool(_, let price) = $0 { price <= progress.coins } else { false } }) { return .tools }
        return progress.repairs.count < 2 && progress.isAvailable(.lift) && progress.gold >= Repair.lift.gold ? .lift : nil
    }
}
