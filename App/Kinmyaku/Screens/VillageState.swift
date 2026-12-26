import Foundation
import GameCore

/// What the village menu and the pack page show. Made from the player's progress, or by hand for a preview.
struct VillageState: Equatable {
    struct ToolOffer: Equatable, Identifiable {
        var tool: Tool
        var level: Int
        /// Nil once the tool is the best there is.
        var price: Int?
        var canBuy: Bool
        /// True when a workshop has to be mended before the next level can be made.
        var needsRepair: Bool
        var changes: [ToolChange] = []
        var id: Tool { tool }
    }

    struct Mending: Equatable, Identifiable {
        var repair: Repair
        var isDone: Bool
        var canAfford: Bool
        var id: Repair { repair }
    }

    /// A rope, which takes her home with everything she carries, or another small thing that is used up.
    struct RopeOffer: Equatable {
        var price: Int
        var held: Int
        var most: Int
    }

    var coins = 0
    var gold = 0
    var pack: [Ore: Int] = [:]
    var packCapacity = 12
    /// The pieces that take up room, or nil when all of them do.
    var packLoad: Int?
    /// Coins paid for one of each ore today.
    var worth: [Ore: Int] = [:]
    var tools: [ToolOffer] = []
    var mendings: [Mending] = []
    /// Nil leaves ropes out of the shop.
    var ropes: RopeOffer?
    var crackers: RopeOffer?
    /// Gold that the village still needs, or nil while the assay office sells no leaf.
    var leafNeeded: Int?
    /// Nil until the festival hall stands, where it is made.
    var rocketPrice: Int?
    var hasRocket = false
    var treasures: Set<Treasure> = []
    var stamps: Set<Place> = []
    var worn: [Place] = []
    var charmSlots = 1
    var isFinished = false

    static let mostCharms = 3
    var mendedCount: Int { mendings.count(where: \.isDone) }
    var packCount: Int { pack.values.reduce(0, +) }
    var packGold: Int { pack[.gold, default: 0] }
    var packWorth: Int { pack.reduce(0) { $0 + worth[$1.key, default: 0] * $1.value } }
    /// What is in the pack and can be sold, from the cheapest ore to the dearest.
    var forSale: [Ore] {
        Ore.allCases.filter { $0 != .gold && pack[$0, default: 0] > 0 }.sorted { worth[$0, default: 0] < worth[$1, default: 0] }
    }
}

extension VillageState {
    init(_ progress: GameCore.Progress) {
        coins = progress.coins
        gold = progress.gold
        pack = progress.pack
        packCapacity = progress.packCapacity
        packLoad = progress.packLoad
        for ore in Ore.allCases where ore != .gold { worth[ore] = progress.value(of: ore) }
        tools = Tool.allCases.map { tool in
            let price = progress.price(tool)
            let canMake = progress.canMake(tool)
            return ToolOffer(tool: tool, level: progress.level(tool), price: price,
                             canBuy: canMake && (price ?? .max) <= progress.coins, needsRepair: price != nil && !canMake,
                             changes: ToolChange.all(tool, progress))
        }
        // What can be mended now comes first, then what is done.
        let open = Repair.allCases.filter { progress.isAvailable($0) }
        let done = Repair.allCases.filter { progress.repairs.contains($0) }
        mendings = open.map { Mending(repair: $0, isDone: false, canAfford: progress.gold >= $0.gold) }
            + done.map { Mending(repair: $0, isDone: true, canAfford: false) }
        stamps = Set(Place.allCases.filter { progress.finds.contains(.stamp($0)) })
        crackers = RopeOffer(price: GameCore.Progress.crackerPrice, held: progress.crackers, most: GameCore.Progress.crackerLimit)
        leafNeeded = progress.isLeafForSale ? progress.goldMissing : nil
        rocketPrice = progress.isRocketForSale || progress.hasRocket ? GameCore.Progress.rocketPrice : nil
        hasRocket = progress.hasRocket
        treasures = Set(Treasure.allCases.filter(progress.has))
        worn = progress.charms
        charmSlots = progress.charmSlots
        isFinished = progress.isFinished
        ropes = RopeOffer(price: GameCore.Progress.ropePrice, held: progress.ropes, most: GameCore.Progress.ropeLimit)
    }
}

/// One thing that the next level of a tool changes: "Burns 1:40, then 2:20".
struct ToolChange: Equatable {
    let name: String
    /// Nil for something that the tool cannot do yet.
    var now: String?
    var next = ""
    var unit = ""

    var spoken: String { now.map { "\(name) \($0), then \(next) \(unit)" } ?? name }

    static func all(_ tool: Tool, _ now: GameCore.Progress) -> [ToolChange] {
        guard let next = now.better(tool) else { return [] }
        func short(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(0...1))) }
        func time(_ seconds: Double) -> String {
            let whole = Int(seconds.rounded())
            return "\(whole / 60):\(whole % 60 < 10 ? "0" : "")\(whole % 60)"
        }
        switch tool {
        case .pickaxe:
            let rocks: [(Material, String)] = [(.clay, "Clay"), (.stone, "Stone"), (.hardRock, "Hard rock"), (.denseRock, "Dense rock"), (.ancientRock, "Ancient rock")]
            var changes: [ToolChange] = []
            // The hardest rock she can dig today tells the most.
            if let (rock, name) = rocks.last(where: { now.blows(toBreak: $0.0) != nil }), let before = now.blows(toBreak: rock), let after = next.blows(toBreak: rock) {
                changes.append(ToolChange(name: name, now: "\(before)", next: "\(after)", unit: after == 1 ? "blow" : "blows"))
            }
            for (rock, name) in rocks where now.blows(toBreak: rock) == nil && next.blows(toBreak: rock) != nil {
                changes.append(ToolChange(name: "Can dig \(name.lowercased())"))
            }
            if next.strikesThrough, !now.strikesThrough { changes.append(ToolChange(name: "Digs two blocks deep")) }
            if next.digsWide, !now.digsWide { changes.append(ToolChange(name: "Digs three blocks wide")) }
            return changes
        case .lamp:
            return [ToolChange(name: "Burns", now: time(now.lampSeconds), next: time(next.lampSeconds)),
                    ToolChange(name: "Shines", now: short(now.lampRadius), next: short(next.lampRadius), unit: "blocks")]
                + (next.seesGold && !now.seesGold ? [ToolChange(name: "Shows gold inside the rock")] : [])
                + (next.seesOre && !now.seesOre ? [ToolChange(name: "Shows all ore inside the rock")] : [])
        case .pack:
            return [ToolChange(name: "Holds", now: "\(now.packCapacity)", next: "\(next.packCapacity)", unit: "pieces")]
                + (next.swapsOre && !now.swapsOre ? [ToolChange(name: "Swaps cheap ore for better when full")] : [])
        case .boots:
            return [ToolChange(name: "Jumps", now: short(now.jumpHeight), next: short(next.jumpHeight), unit: "blocks"),
                    ToolChange(name: "Runs", now: short(now.runSpeed), next: short(next.runSpeed))]
                + (next.holdsWalls && !now.holdsWalls ? [ToolChange(name: "Hold on to walls without sliding")] : [])
                + (next.smashesGround && !now.smashesGround ? [ToolChange(name: "Long falls break the ground")] : [])
        }
    }
}

/// Something to save up for: a better tool for coins, or a house to mend for gold.
struct VillageGoal: Equatable, Identifiable {
    enum Kind: Hashable {
        /// The level that it would have, from 2 to 6.
        case tool(Tool, level: Int)
        case mending(Repair)
    }

    let kind: Kind
    let price: Int
    let have: Int

    var id: Kind { kind }
    var missing: Int { max(0, price - have) }
    var isReached: Bool { missing == 0 }
    var share: Double { price > 0 ? min(1, Double(have) / Double(price)) : 1 }
    var isForGold: Bool { if case .mending = kind { true } else { false } }
}

extension VillageState {
    /// What can be bought or mended, starting with what is paid for already and then with what is nearest.
    /// `withPack` counts what is in the pack as if it were at home.
    func goals(withPack: Bool = false) -> [VillageGoal] {
        let coins = coins + (withPack ? packWorth : 0), gold = gold + (withPack ? packGold : 0)
        let forCoins = tools.compactMap { offer in
            offer.needsRepair ? nil : offer.price.map { VillageGoal(kind: .tool(offer.tool, level: offer.level + 2), price: $0, have: coins) }
        }
        let forGold = mendings.filter { !$0.isDone }.map { VillageGoal(kind: .mending($0.repair), price: $0.repair.gold, have: gold) }
        return (forCoins + forGold).sorted { ($0.missing, $0.price) < ($1.missing, $1.price) }
    }

    /// A few of them for a short list. The nearest for coins and the nearest for gold are always among them.
    func fewGoals(_ count: Int) -> [VillageGoal] {
        let all = goals()
        let nearest = [all.first { !$0.isForGold }, all.first(where: \.isForGold)].compactMap { $0 }
        let rest = all.filter { !nearest.contains($0) }.prefix(max(0, count - nearest.count))
        return all.filter { nearest.contains($0) || rest.contains($0) }
    }
}

/// A pack being sold, one ore after the other.
struct Sale: Equatable {
    /// What can be heard while it is counted.
    enum Step: Equatable { case piece(Ore), total(Int) }

    struct Line: Equatable, Identifiable {
        let ore: Ore
        let count: Int
        let each: Int
        var total: Int { count * each }
        var id: Ore { ore }
    }

    let lines: [Line]
    let gold: Int
    /// What was at home before.
    let coinsBefore: Int
    let goldBefore: Int

    init(_ state: VillageState) {
        lines = state.forSale.map { Line(ore: $0, count: state.pack[$0, default: 0], each: state.worth[$0, default: 0]) }
        gold = state.packGold
        (coinsBefore, goldBefore) = (state.coins, state.gold)
    }

    var total: Int { lines.reduce(0) { $0 + $1.total } }
    /// Gold takes a turn of its own, after the coins.
    var turns: Int { lines.count + (gold > 0 ? 1 : 0) }
    var seconds: Double { min(2, Double(turns) * 0.7) }

    /// Pieces of one ore that have been counted when `share` of the time has passed, from 0 to 1.
    func counted(_ index: Int, of count: Int, at share: Double) -> Int {
        let part = min(max(share * Double(turns) - Double(index), 0), 1)
        return Int((Double(count) * part).rounded(.down))
    }

    func coins(at share: Double) -> Int {
        lines.enumerated().reduce(0) { $0 + counted($1.offset, of: $1.element.count, at: share) * $1.element.each }
    }

    func gold(at share: Double) -> Int { counted(lines.count, of: gold, at: share) }

    /// The ore that another piece was counted of since `before`, the later one if there are two.
    func piece(from before: Double, to share: Double) -> Ore? {
        if gold(at: share) > gold(at: before) { return .gold }
        return lines.enumerated().last { counted($0.offset, of: $0.element.count, at: share) > counted($0.offset, of: $0.element.count, at: before) }?.element.ore
    }
}
