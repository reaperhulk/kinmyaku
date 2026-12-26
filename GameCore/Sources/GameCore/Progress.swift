public enum Tool: String, Codable, Sendable, CaseIterable, Hashable {
    case pickaxe, lamp, pack, boots

    /// Price of each level after the first: about two good trips each in the layer it is meant for.
    public var prices: [Int] {
        switch self {
        case .pickaxe: [40, 220, 800, 2400, 4800]
        case .lamp: [30, 180, 650, 2000, 4000]
        case .pack: [35, 200, 700, 2200, 4400]
        case .boots: [60, 240, 850, 2500, 5000]
        }
    }
}

/// Everything the player owns. This and the world are all that a save needs to hold.
public struct Progress: Codable, Sendable, Equatable {
    public var coins = 0
    public var gold = 0
    public var pack: [Ore: Int] = [:]
    public internal(set) var levels: [Tool: Int] = [:]
    public internal(set) var repairs: Set<Repair> = []
    public internal(set) var finds: Set<Find> = []
    public internal(set) var reached: Set<LiftStop> = [.village]
    /// Ropes that take her home from anywhere, with everything in the pack.
    public internal(set) var ropes = 0
    /// Blast crackers, and the festival rocket. See Gear.swift.
    public internal(set) var crackers = 0
    public internal(set) var hasRocket = false
    /// Stamps being worn as charms, oldest first.
    public private(set) var charms: [Place] = []
    /// Missing in a save where nothing has been switched on. Read and change it through `assist`.
    var savedAssist: Assist?

    public init() {}

    // MARK: Tools

    public func level(_ tool: Tool) -> Int { levels[tool, default: 0] }

    /// The best level the village can make, which grows as its workshops are mended.
    public var toolLimit: Int {
        1 + [Repair.workshop, .forge, .toolmaker, .glassworks].count(where: repairs.contains)
    }

    /// Price of the next level, or nil when the tool is already the best there is.
    public func price(_ tool: Tool) -> Int? {
        let level = level(tool)
        guard level < tool.prices.count else { return nil }
        return wears(.morocco) ? tool.prices[level] * 85 / 100 : tool.prices[level]
    }

    public func canMake(_ tool: Tool) -> Bool { level(tool) < min(toolLimit, tool.prices.count) }

    @discardableResult
    public mutating func buy(_ tool: Tool) -> Bool {
        guard canMake(tool), let price = price(tool), coins >= price else { return false }
        coins -= price
        levels[tool, default: 0] += 1
        return true
    }

    public static let ropePrice = 25, ropeLimit = 3
    public var canBuyRope: Bool { ropes < Self.ropeLimit && coins >= Self.ropePrice }

    @discardableResult
    public mutating func buyRope() -> Bool {
        guard canBuyRope else { return false }
        coins -= Self.ropePrice
        ropes += 1
        return true
    }

    /// The same progress with one tool a level higher, to show what that level changes. Nil when the tool is already the best there is.
    public func better(_ tool: Tool) -> Progress? {
        guard level(tool) < tool.prices.count else { return nil }
        var next = self
        next.levels[tool, default: 0] += 1
        return next
    }

    public var packCount: Int { pack.values.reduce(0, +) }
    public var packCapacity: Int {
        [12, 18, 26, 36, 48, 60][level(.pack)]
            + (repairs.contains(.carpenter) ? 10 : 0) + (repairs.contains(.boathouse) ? 10 : 0)
            + (wears(.italy) ? 8 : 0)
    }
    public var isPackFull: Bool { packLoad >= packCapacity }

    public var pickPower: Double { [1, 2, 3, 4, 6, 9][level(.pickaxe)] * (assist.strongArms ? 2 : 1) }
    /// A strong pickaxe also strikes the tile behind the one it hits.
    public var strikesThrough: Bool { level(.pickaxe) >= 3 }
    /// Blows to break a tile, or nil for one that this pickaxe cannot dig.
    public func blows(toBreak material: Material) -> Int? {
        guard let toughness = material.toughness, material.requiredPickaxe <= level(.pickaxe) else { return nil }
        return Int((toughness / pickPower).rounded(.up))
    }
    /// Seconds from one blow to the next. The first pickaxe is heavy, and each better one is quicker as well as stronger.
    public var digInterval: Double { [0.38, 0.33, 0.29, 0.25, 0.22, 0.2][level(.pickaxe)] * (wears(.scotland) ? 0.85 : 1) }

    public var lampSeconds: Double {
        [130, 165, 205, 260, 325, 400][level(.lamp)]
            * (repairs.contains(.lanterns) ? 1.15 : 1) * (wears(.antarctica) ? 1.3 : 1) * (assist.lamp == .long ? 2 : 1)
    }
    public var lampRadius: Double { [4.5, 5, 5.6, 6.3, 7.1, 8][level(.lamp)] + (wears(.chile) ? 1.2 : 0) }
    /// A bright lamp makes gold glint from inside the rock.
    public var seesGold: Bool { level(.lamp) >= 3 }

    public var jumpSpeed: Double { [11.5, 12, 12.6, 13.2, 13.9, 14.6][level(.boots)] }
    /// Tiles that a jump from the ground rises with the button held.
    public var jumpHeight: Double { jumpSpeed * jumpSpeed / (2 * Feel.gravity) }
    public var runSpeed: Double { [5.5, 5.6, 5.8, 6, 6.2, 6.5][level(.boots)] * (wears(.tanzania) ? 1.12 : 1) }

    public var maxHealth: Int {
        3 + [Repair.teahouse, .bathhouse, .herbGarden, .pagoda].count(where: repairs.contains) + (wears(.japan) ? 1 : 0)
            + (assist.moreHearts ? Assist.extraHearts : 0)
    }

    public func has(_ ability: Ability) -> Bool { finds.contains(.ability(ability)) }

    // MARK: Charms

    public func wears(_ place: Place) -> Bool { charms.contains(place) }

    public var charmSlots: Int {
        1 + [Repair.stampOffice, .pottery].count(where: repairs.contains) + (has(.mendedCup) ? 1 : 0)
    }

    /// Puts a charm on, taking off the oldest when every slot is full, or takes it off again.
    public mutating func toggle(_ place: Place) {
        if let index = charms.firstIndex(of: place) { charms.remove(at: index); return }
        guard finds.contains(.stamp(place)) else { return }
        if charms.count >= charmSlots { charms.removeFirst() }
        charms.append(place)
    }

    // MARK: Selling and mending

    /// Coins paid for one piece of ore.
    public func value(of ore: Ore) -> Int {
        var percent = 100 + 20 * [Repair.assayOffice, .fishMarket].count(where: repairs.contains)
        if wears(.jordan), ore.isGem { percent += 25 }
        return ore.value * percent / 100
    }

    /// Sells everything in the pack and banks the gold. Returns the coins earned.
    @discardableResult
    public mutating func unloadPack() -> Int {
        let earned = pack.reduce(0) { $0 + value(of: $1.key) * $1.value }
        coins += earned
        gold += pack[.gold, default: 0]
        pack = [:]
        return earned
    }

    /// The shrine is the last repair. It needs the rest of the village mended and the Seam found.
    public func isAvailable(_ repair: Repair) -> Bool {
        guard !repairs.contains(repair) else { return false }
        guard let layer = repair.layer else {
            return reached.contains(.seam) && repairs.count == Repair.allCases.count - 1
        }
        return layer == .cedarRoots || reached.contains(LiftStop(layer))
    }

    @discardableResult
    public mutating func make(_ repair: Repair) -> Bool {
        guard isAvailable(repair), gold >= repair.gold else { return false }
        gold -= repair.gold
        repairs.insert(repair)
        return true
    }

    /// True once the shrine is mended, which is the end of the story. The game can still be played.
    public var isFinished: Bool { repairs.contains(.shrine) }

    /// True once every stamp and treasure has been found as well. It does not ask for Finn, so that nothing seems to be missing without him.
    public var isComplete: Bool {
        isFinished && Place.allCases.allSatisfy { finds.contains(.stamp($0)) } && Treasure.allCases.allSatisfy(has)
    }

    /// True once Finn is there too, for the last scene of all.
    public var isFamilyTogether: Bool { isComplete && finds.contains(.finn) }

    /// Running out of health costs half the sellable ore, rounded up. Gold is always kept.
    mutating func dropOre() -> [Ore] {
        guard losesOre else { return [] }
        var dropped: [Ore] = []
        for ore in Ore.allCases where ore != .gold {
            guard let count = pack[ore] else { continue }
            pack[ore] = count > 1 ? count / 2 : nil
            dropped += Array(repeating: ore, count: count - count / 2)
        }
        return dropped
    }
}
