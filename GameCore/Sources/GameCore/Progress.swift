public enum Tool: String, Codable, Sendable, CaseIterable, Hashable {
    case pickaxe, lamp, pack, boots

    /// Price of each level after the first. The early steps are cheap enough for one good trip.
    public var prices: [Int] {
        switch self {
        case .pickaxe: [40, 160, 420]
        case .lamp: [30, 110, 300]
        case .pack: [35, 130, 340]
        case .boots: [60, 190, 460]
        }
    }
}

public enum Repair: String, Codable, Sendable, CaseIterable, Hashable {
    case workshop, lift, bathhouse, shrine

    public var gold: Int {
        switch self {
        case .workshop: 3
        case .lift: 6
        case .bathhouse: 10
        case .shrine: 16
        }
    }
}

/// Everything the player owns. This and the world are all that a save needs to hold.
public struct Progress: Codable, Sendable, Equatable {
    public var coins = 0
    public var gold = 0
    public var pack: [Ore: Int] = [:]
    public private(set) var levels: [Tool: Int] = [:]
    public private(set) var repairs: Set<Repair> = []
    public internal(set) var finds: Set<Find> = []
    public internal(set) var reached: Set<LiftStop> = [.village]

    public init() {}

    public func level(_ tool: Tool) -> Int { levels[tool, default: 0] }
    public func price(_ tool: Tool) -> Int? {
        let level = level(tool)
        return level < tool.prices.count ? tool.prices[level] : nil
    }

    public var packCount: Int { pack.values.reduce(0, +) }
    public var packCapacity: Int { [12, 20, 32, 50][level(.pack)] }
    public var isPackFull: Bool { packCount >= packCapacity }
    public var pickPower: Double { [1, 1.6, 2.6, 4][level(.pickaxe)] }
    public var lampSeconds: Double { [100, 150, 220, 320][level(.lamp)] }
    public var lampRadius: Double { [4.5, 5.5, 6.5, 8][level(.lamp)] }
    public var jumpSpeed: Double { [11.5, 12.4, 13.4, 14.6][level(.boots)] }
    public var maxHealth: Int { 3 + repairs.count }

    /// Sells everything in the pack and banks the gold. Returns the coins earned.
    @discardableResult
    public mutating func unloadPack() -> Int {
        let earned = pack.reduce(0) { $0 + $1.key.value * $1.value }
        coins += earned
        gold += pack[.gold, default: 0]
        pack = [:]
        return earned
    }

    @discardableResult
    public mutating func buy(_ tool: Tool) -> Bool {
        guard let price = price(tool), coins >= price else { return false }
        coins -= price
        levels[tool, default: 0] += 1
        return true
    }

    /// The shrine is the last repair. It needs the rest of the village mended and the Seam found.
    public func isAvailable(_ repair: Repair) -> Bool {
        guard !repairs.contains(repair) else { return false }
        guard repair == .shrine else { return true }
        return reached.contains(.seam) && repairs.count == Repair.allCases.count - 1
    }

    /// True once the shrine is mended, which is the end of the story.
    public var isFinished: Bool { repairs.contains(.shrine) }

    @discardableResult
    public mutating func make(_ repair: Repair) -> Bool {
        guard isAvailable(repair), gold >= repair.gold else { return false }
        gold -= repair.gold
        repairs.insert(repair)
        return true
    }

    /// Running out of health costs half the sellable ore, rounded up. Gold is always kept.
    mutating func dropOre() {
        for (ore, count) in pack where ore != .gold { pack[ore] = count / 2 }
        pack = pack.filter { $0.value > 0 }
    }
}
