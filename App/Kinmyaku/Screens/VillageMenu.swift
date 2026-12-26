import GameCore
import SwiftUI

/// What the village menu shows. Made from the player's progress, or by hand for a preview.
struct VillageState: Equatable {
    struct ToolOffer: Equatable, Identifiable {
        var tool: Tool
        var level: Int
        /// Nil once the tool is the best there is.
        var price: Int?
        var canBuy: Bool
        /// True when a workshop has to be mended before the next level can be made.
        var needsRepair: Bool
        var id: Tool { tool }
    }

    struct Mending: Equatable, Identifiable {
        var repair: Repair
        var isDone: Bool
        var canAfford: Bool
        var id: Repair { repair }
    }

    var coins = 0
    var gold = 0
    var pack: [Ore: Int] = [:]
    var packWorth = 0
    var tools: [ToolOffer] = []
    var mendings: [Mending] = []
    var stamps: Set<Place> = []
    var worn: [Place] = []
    var charmSlots = 1
    var isFinished = false

    static let mostCharms = 3
    var mendedCount: Int { mendings.count(where: \.isDone) }
}

extension VillageState {
    init(_ progress: GameCore.Progress) {
        coins = progress.coins
        gold = progress.gold
        pack = progress.pack
        packWorth = progress.pack.reduce(0) { $0 + progress.value(of: $1.key) * $1.value }
        tools = Tool.allCases.map { tool in
            let price = progress.price(tool)
            let canMake = progress.canMake(tool)
            return ToolOffer(tool: tool, level: progress.level(tool), price: price,
                             canBuy: canMake && (price ?? .max) <= progress.coins, needsRepair: price != nil && !canMake)
        }
        // What can be mended now comes first, then what is done.
        let open = Repair.allCases.filter { progress.isAvailable($0) }
        let done = Repair.allCases.filter { progress.repairs.contains($0) }
        mendings = open.map { Mending(repair: $0, isDone: false, canAfford: progress.gold >= $0.gold) }
            + done.map { Mending(repair: $0, isDone: true, canAfford: false) }
        stamps = Set(Place.allCases.filter { progress.finds.contains(.stamp($0)) })
        worn = progress.charms
        charmSlots = progress.charmSlots
        isFinished = progress.isFinished
    }
}

/// Shop, repairs, charms and the stamp book, behind one curtain.
struct VillageMenu: View {
    let state: VillageState
    @Binding var tab: VillageTab
    var rest: () -> Void = {}
    var buy: (Tool) -> Void = { _ in }
    var mend: (Repair) -> Void = { _ in }
    var toggleCharm: (Place) -> Void = { _ in }
    var readMessage: () -> Void = {}
    var showCredits: () -> Void = {}
    let close: () -> Void

    var body: some View {
        MenuFrame(title: "Village", coins: state.coins, gold: state.gold, tab: $tab, close: close) { size in
            switch tab {
            case .shop: Page { ShopPage(state: state, width: size.width, rest: rest, buy: buy) }
            case .mend: Page { MendPage(state: state, width: size.width, mend: mend, readMessage: readMessage, showCredits: showCredits) }
            case .charm: Page { CharmPage(state: state, width: size.width, toggle: toggleCharm) }
            case .stamp: Page { StampPage(found: state.stamps, size: size) }
            }
        }
    }
}

// MARK: Shop

private struct ShopPage: View {
    let state: VillageState
    let width: CGFloat
    let rest: () -> Void
    let buy: (Tool) -> Void

    var body: some View {
        let layout = width < 380 ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
            VStack(alignment: .leading, spacing: 3) {
                Text("Your pack").font(.carved(18)).accessibilityAddTraits(.isHeader)
                OreCounts(pack: state.pack)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: rest) {
                HStack(spacing: 6) {
                    Text(state.packWorth > 0 ? "Sell and rest" : "Rest")
                    if state.packWorth > 0 { Amount.coins(state.packWorth) }
                }
            }
            .buttonStyle(InkButtonStyle(kind: .blue, fills: width < 380))
        }
        RowLine().padding(.top, 9)
        RowColumns(width: width) {
            ForEach(state.tools) { offer in row(offer) }
        }
    }

    private func row(_ offer: VillageState.ToolOffer) -> some View {
        MenuRow(title: offer.tool.title, detail: offer.needsRepair ? "Mend another workshop first" : offer.tool.use) {
            Drawing("Tools/\(offer.tool.rawValue)_\(offer.level + 1)", 54)
                .frame(width: 64, height: 64)
                .background { ScreenArt.stretching("slot", 14, 14, 14, 14) }
        } extra: {
            LevelPips(level: offer.level + 1)
        } trailing: {
            if let price = offer.price {
                Button { buy(offer.tool) } label: { Amount.coins(price).frame(minWidth: 76) }
                    .buttonStyle(InkButtonStyle(kind: .red))
                    .disabled(!offer.canBuy)
                    .accessibilityLabel("Better \(offer.tool.title.lowercased()), \(price) coins")
            } else {
                Text("The best").font(.carved(15)).foregroundStyle(ScreenArt.oldGold).frame(minWidth: 90)
            }
        }
    }
}

/// One small block for each level, in the metal of that level.
struct LevelPips: View {
    let level: Int
    private static let metals: [Color] = [
        Color(red: 0.55, green: 0.55, blue: 0.50), Color(red: 0.72, green: 0.42, blue: 0.27), Color(red: 0.55, green: 0.60, blue: 0.63),
        Color(red: 0.31, green: 0.53, blue: 0.64), Color(red: 0.52, green: 0.39, blue: 0.67), Color(red: 0.85, green: 0.65, blue: 0.25),
    ]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Self.metals.indices, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(index < level ? Self.metals[index] : .clear)
                    .stroke(ScreenArt.ink, lineWidth: 1.3)
                    .frame(width: 14, height: 8)
                    .opacity(index < level ? 1 : 0.45)
            }
        }
        .padding(.top, 4)
        .accessibilityElement()
        .accessibilityLabel("Level \(level) of \(Self.metals.count)")
    }
}

struct OreCounts: View {
    let pack: [Ore: Int]

    var body: some View {
        let held = Ore.allCases.filter { pack[$0, default: 0] > 0 }
        HStack(spacing: 7) {
            if held.isEmpty { Text("Empty") }
            ForEach(held, id: \.self) { ore in
                HStack(spacing: 2) {
                    Drawing("Icons/ore_\(ore)", 20)
                    Text("\(pack[ore, default: 0])")
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(pack[ore, default: 0]) \("\(ore)")")
            }
        }
        .font(.printed(15, .subheadline))
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
}

// MARK: Repairs

private struct MendPage: View {
    let state: VillageState
    let width: CGFloat
    let mend: (Repair) -> Void
    let readMessage: () -> Void
    let showCredits: () -> Void

    var body: some View {
        HStack {
            Text("\(state.mendedCount) of \(Repair.allCases.count) mended").font(.carved(17))
            Spacer()
            if state.isFinished {
                Button("Message", action: readMessage).buttonStyle(InkButtonStyle(kind: .paper, size: 15, height: 44))
                Button("Credits", action: showCredits).buttonStyle(InkButtonStyle(kind: .paper, size: 15, height: 44))
            }
        }
        GoldLine(share: Double(state.mendedCount) / Double(Repair.allCases.count)).padding(.vertical, 4)
        RowColumns(width: width) {
            ForEach(state.mendings) { item in
                MenuRow(title: item.repair.title, detail: item.repair.use) {
                    Drawing("Repairs/\(item.repair.rawValue)_\(item.isDone ? "mended" : "broken")", 84, 77)
                } extra: {
                } trailing: {
                    if item.isDone {
                        HStack(spacing: 4) { Sign("tick", size: 18); Text("Mended").fixedSize() }
                            .font(.carved(15)).foregroundStyle(ScreenArt.oldGold)
                    } else {
                        Button { mend(item.repair) } label: { Amount.gold(item.repair.gold, size: 22).frame(minWidth: 56) }
                            .buttonStyle(InkButtonStyle(kind: .gold))
                            .disabled(!item.canAfford)
                            .accessibilityLabel("Mend, \(item.repair.gold) gold")
                    }
                }
            }
        }
    }
}

// MARK: Charms

private struct CharmPage: View {
    let state: VillageState
    let width: CGFloat
    let toggle: (Place) -> Void

    var body: some View {
        HStack {
            ForEach(0..<VillageState.mostCharms, id: \.self) { index in
                slot(index).frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 8)
        .background(ScreenArt.ink.opacity(0.08), in: .rect(cornerRadius: 12))
        .accessibilityElement()
        .accessibilityLabel("\(state.worn.count) of \(state.charmSlots) charms worn")

        let found = Place.allCases.filter(state.stamps.contains)
        if found.isEmpty {
            Text("Find a travel stamp in the mountain and you can wear it here as a charm.")
                .font(.printed(16)).padding(.top, 16)
        }
        RowColumns(width: width) {
            ForEach(found, id: \.self) { place in
                let isWorn = state.worn.contains(place)
                MenuRow(title: place.title, detail: place.charm) {
                    Drawing("Stamps/\(place.rawValue)", 66)
                } extra: {
                } trailing: {
                    Button { toggle(place) } label: {
                        HStack(spacing: 5) {
                            if isWorn { Sign("tick", size: 18) }
                            Text(isWorn ? "Worn" : "Wear")
                        }
                        .frame(minWidth: 66)
                    }
                    .buttonStyle(InkButtonStyle(kind: isWorn ? .red : .paper))
                    .accessibilityLabel(isWorn ? "Take off \(place.title)" : "Wear \(place.title)")
                }
            }
        }
    }

    @ViewBuilder private func slot(_ index: Int) -> some View {
        if index < state.worn.count {
            Drawing("Stamps/\(state.worn[index].rawValue)", 74).padding(9)
                .background { Drawing("round_paper", 92) }
                .transition(.scale(scale: 1.4).combined(with: .opacity))
        } else {
            Drawing("Stamps/empty", 92).overlay { if index >= state.charmSlots { Sign("lock", size: 26).opacity(0.6) } }
        }
    }
}

// MARK: Stamp book

/// All 15 places. The ones still to find are dotted rings.
struct StampPage: View {
    let found: Set<Place>
    let size: CGSize

    var body: some View {
        let count = size.width < 600 ? 3 : size.height < size.width ? 5 : 3
        let side = min(156, (size.width - 40) / CGFloat(count) - 8)
        HStack {
            Text("Travel stamps").font(.carved(18)).accessibilityAddTraits(.isHeader)
            Spacer()
            Text("\(found.count) of \(Place.allCases.count)").font(.printed(16))
        }
        .padding(.bottom, 10)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: count), spacing: 10) {
            ForEach(Array(Place.allCases.enumerated()), id: \.element) { index, place in
                let isFound = found.contains(place)
                Drawing("Stamps/\(isFound ? place.rawValue : "empty")", side)
                    // Pressed by hand, so never quite straight.
                    .rotationEffect(.degrees([-3, 2, -1, 4, -2, 1, 3, -4][index % 8]))
                    .accessibilityElement()
                    .accessibilityLabel(isFound ? place.title : "Not found yet")
            }
        }
    }
}

extension Tool {
    var title: String { rawValue.capitalized }

    var use: String {
        switch self {
        case .pickaxe: "Digs faster, and through harder rock"
        case .lamp: "A wider, longer light"
        case .pack: "Carries more"
        case .boots: "Faster steps, higher jumps"
        }
    }
}
