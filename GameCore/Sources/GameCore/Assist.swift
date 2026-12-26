/// Help that anyone can switch on, one thing at a time and at any moment. It all starts switched off.
/// Nothing in the game asks whether it is on: every place, achievement and scene stays open either way.
public struct Assist: Codable, Sendable, Equatable {
    public enum Lamp: String, Codable, Sendable, CaseIterable { case usual, long, endless }
    public enum Pace: String, Codable, Sendable, CaseIterable {
        case usual, slower, slowest
        /// Seconds of the game in a second.
        public var speed: Double { switch self { case .usual: 1; case .slower: 0.85; case .slowest: 0.7 } }
    }

    public var moreHearts = false
    /// Animals, boulders and deep water do no harm.
    public var staysWell = false
    public var lamp = Lamp.usual
    public var keepsOre = false
    public var strongArms = false
    /// Pushing against a wall with jump held climbs it.
    public var easyClimb = false
    public var freeRopes = false
    public var hints = false
    public var pace = Pace.usual

    /// Seconds of this trip that an endless lamp has burned for nothing.
    var spared = 0.0
    /// Times she has fainted since something last went well.
    var faints = 0
    /// Help is offered once, and never again.
    var hasOffered = false

    public static let extraHearts = 3
    static let offerAfter = 3

    public init() {}

    /// A save from an older or newer version may lack something or name a choice that is not known here. It must not be lost for that.
    public init(from decoder: any Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        func read<Value: Decodable>(_ key: CodingKeys, _ usual: Value) -> Value { (try? saved.decodeIfPresent(Value.self, forKey: key)) ?? usual }
        moreHearts = read(.moreHearts, moreHearts)
        staysWell = read(.staysWell, staysWell)
        lamp = read(.lamp, lamp)
        keepsOre = read(.keepsOre, keepsOre)
        strongArms = read(.strongArms, strongArms)
        easyClimb = read(.easyClimb, easyClimb)
        freeRopes = read(.freeRopes, freeRopes)
        hints = read(.hints, hints)
        pace = read(.pace, pace)
        spared = read(.spared, spared)
        faints = read(.faints, faints)
        hasOffered = read(.hasOffered, hasOffered)
    }

    /// True while anything is switched on.
    public var isOn: Bool {
        var choices = self, none = Assist()
        (choices.spared, choices.faints, choices.hasOffered) = (0, 0, false)
        (none.spared, none.faints, none.hasOffered) = (0, 0, false)
        return choices != none
    }
}

extension Progress {
    /// The choices of this saved game.
    public internal(set) var assist: Assist {
        get { savedAssist ?? Assist() }
        set { savedAssist = newValue == Assist() ? nil : newValue }
    }

    /// Fainting and going straight home cost some of the ore in the pack.
    public var losesOre: Bool { !assist.keepsOre && !wears(.ireland) && !repairs.contains(.festivalHall) }

    /// The map marks what is still hidden.
    public var showsHidden: Bool { assist.hints || repairs.contains(.observatory) }
}

extension Game {
    /// Takes effect at once, also in the middle of a trip. What has just been switched on is there to use, and switching it off costs nothing but the extra.
    public mutating func setAssist(_ new: Assist) {
        let old = progress.assist, hearts = progress.maxHealth, light = progress.lampSeconds
        var choices = new
        // The page changes only the choices.
        (choices.spared, choices.faints, choices.hasOffered) = (old.spared, old.faints, old.hasOffered)
        progress.assist = choices
        player.health = min(max(1, player.health + max(0, progress.maxHealth - hearts)), progress.maxHealth)
        player.lampLeft *= progress.lampSeconds / light
        if choices.lamp == .endless, old.lamp != .endless { player.lampLeft = progress.lampSeconds }
    }

    /// True when someone who faints again and again may like to know that there is help.
    public var shouldOfferAssist: Bool {
        let assist = progress.assist
        return isAtSurface && !assist.hasOffered && !assist.isOn && assist.faints >= Assist.offerAfter
    }

    public mutating func didOfferAssist() { progress.assist.hasOffered = true }

    /// Counts the faints that come without anything new in between.
    mutating func countFaints(_ events: [Event]) {
        for event in events {
            switch event {
            case .fainted: progress.assist.faints += 1
            case .reached, .found, .lit: goesWell()
            default: break
            }
        }
    }

    mutating func goesWell() { if progress.assist.faints > 0 { progress.assist.faints = 0 } }

    public var canClimbRope: Bool { !isAtSurface && (progress.assist.freeRopes || progress.ropes > 0) }
}
