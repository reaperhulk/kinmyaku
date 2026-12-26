import GameCore
import SwiftUI

/// The shop, where the pack is sold first, and the charms. Houses are mended at their own doors.
struct VillageMenu: View {
    let state: VillageState
    @Binding var tab: VillageTab
    var rest: () -> Void = {}
    var buy: (Tool) -> Void = { _ in }
    var buyRope: () -> Void = {}
    var buyCracker: () -> Void = {}
    var buyLeaf: () -> Void = {}
    var buyRocket: () -> Void = {}
    var toggleCharm: (Place) -> Void = { _ in }
    var hear: (Sale.Step) -> Void = { _ in }
    let close: () -> Void
    /// The pack that was sold on the way in, until the player goes on to the shop.
    @State private var sale: Sale?
    @State private var saleShare = 0.0

    var body: some View {
        // The purse fills as the pack is counted out.
        MenuFrame(title: "Shop", coins: sale.map { $0.coinsBefore + $0.coins(at: saleShare) } ?? state.coins,
                  gold: sale.map { $0.goldBefore + $0.gold(at: saleShare) } ?? state.gold, tab: $tab, most: CGSize(width: 960, height: 660), close: close) { size in
            switch tab {
            case .shop:
                if let sale {
                    Page {
                        SalePage(sale: sale, state: state, share: $saleShare, size: size, openShop: { self.sale = nil }, hear: hear)
                    }
                } else {
                    Page { ShopPage(state: state, width: size.width, rest: rest, buy: buy, buyRope: buyRope, buyCracker: buyCracker, buyLeaf: buyLeaf, buyRocket: buyRocket) }
                }
            case .charm: Page { CharmPage(state: state, width: size.width, toggle: toggleCharm) }
            }
        }
        .onAppear(perform: sellPack)
        .onChange(of: tab) { sellPack() }
    }

    /// Sells before the counting starts, so that nothing is lost when the menu is closed halfway.
    private func sellPack() {
        guard tab == .shop, state.packCount > 0 else { sale = nil; return }
        (sale, saleShare) = (Sale(state), 0)
        rest()
    }
}

// MARK: Shop

private struct ShopPage: View {
    let state: VillageState
    let width: CGFloat
    let rest: () -> Void
    let buy: (Tool) -> Void
    let buyRope: () -> Void
    let buyCracker: () -> Void
    let buyLeaf: () -> Void
    let buyRocket: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text("Rest fills your hearts and your lamp").font(.printed(15, .subheadline)).frame(maxWidth: .infinity, alignment: .leading)
            Button("Rest", action: rest).buttonStyle(InkButtonStyle(kind: .blue))
        }
        RowLine().padding(.top, 9)
        RowColumns(width: width) {
            ForEach(state.tools) { offer in row(offer) }
            if let ropes = state.ropes { smallRow("Rope", "Takes you home with everything", "rope", ropes, buyRope) }
            if let crackers = state.crackers { smallRow("Blast cracker", "Clears boulders and the rock around them", "cracker", crackers, buyCracker) }
            if let needed = state.leafNeeded { leafRow(needed) }
            if let price = state.rocketPrice { rocketRow(price) }
        }
    }

    private func row(_ offer: VillageState.ToolOffer) -> some View {
        MenuRow(title: offer.tool.title, detail: offer.changes.isEmpty ? offer.tool.use : nil) {
            slot("Tools/\(offer.tool.rawValue)_\(offer.level + 1)")
        } extra: {
            ForEach(offer.changes, id: \.name) { ChangeLine(change: $0) }
            if offer.needsRepair {
                Text("Mend another workshop first").font(.printed(14, .subheadline)).foregroundStyle(ScreenArt.seal)
            }
            LevelPips(level: offer.level + 1)
        } trailing: {
            if let price = offer.price {
                buyButton(price, canBuy: offer.canBuy, isOffered: !offer.needsRepair, name: "Better \(offer.tool.title.lowercased())") { buy(offer.tool) }
            } else {
                Text("The best").font(.carved(15)).foregroundStyle(ScreenArt.oldGold).frame(minWidth: 90)
            }
        }
    }

    /// Coins for gold, for as long as something is still broken.
    private func leafRow(_ needed: Int) -> some View {
        let price = GameCore.Progress.leafPrice
        return MenuRow(title: "Gold leaf", detail: "One gold for the village, from the assay office") {
            slot("Icons/gold")
        } extra: {
            Text("The village needs \(needed) more").font(.printed(14, .subheadline))
        } trailing: {
            buyButton(price, canBuy: price <= state.coins, isOffered: true, name: "Gold leaf", action: buyLeaf)
        }
    }

    private func rocketRow(_ price: Int) -> some View {
        MenuRow(title: "Festival rocket", detail: "Press jump again in the air and hold it to fly") {
            slot("Tools/rocket")
        } extra: {
        } trailing: {
            if state.hasRocket {
                Text("Yours").font(.carved(15)).foregroundStyle(ScreenArt.oldGold).frame(minWidth: 90)
            } else {
                buyButton(price, canBuy: price <= state.coins, isOffered: true, name: "Festival rocket", action: buyRocket)
            }
        }
    }

    /// Something that is used up, so that she carries a few of them.
    private func smallRow(_ title: String, _ detail: String, _ picture: String, _ offer: VillageState.RopeOffer, _ buy: @escaping () -> Void) -> some View {
        MenuRow(title: title, detail: detail) {
            slot("Tools/\(picture)")
        } extra: {
            Text("You have \(offer.held) of \(offer.most)").font(.printed(14, .subheadline))
        } trailing: {
            if offer.held < offer.most {
                buyButton(offer.price, canBuy: offer.price <= state.coins, isOffered: true, name: title, action: buy)
            } else {
                Text("All you can\ncarry").font(.carved(15)).foregroundStyle(ScreenArt.oldGold).multilineTextAlignment(.center).frame(minWidth: 90)
            }
        }
    }

    private func slot(_ picture: String) -> some View {
        Drawing(picture, 54)
            .frame(width: 64, height: 64)
            .background { ScreenArt.stretching("slot", 14, 14, 14, 14) }
    }

    private func buyButton(_ price: Int, canBuy: Bool, isOffered: Bool, name: String, action: @escaping () -> Void) -> some View {
        let missing = price - state.coins
        return VStack(spacing: 2) {
            Button(action: action) { Amount.coins(price).frame(minWidth: 76) }
                .buttonStyle(InkButtonStyle(kind: .red))
                .disabled(!canBuy)
                .accessibilityLabel("\(name), \(price) coins")
            if isOffered, missing > 0 { Text("\(missing.formatted()) more").font(.printed(13, .caption)).opacity(0.85) }
        }
    }
}

/// What the next level changes. The new number stands out.
private struct ChangeLine: View {
    let change: ToolChange

    var body: some View {
        Group {
            if let now = change.now {
                // One text, so that a long line wraps between words. The new number stays with its arrow and its unit. The printed letters have no arrow.
                Text("\(change.name) \(now) \(Image(systemName: "arrow.right"))\u{A0}\(Text("\(change.next)\(change.unit.isEmpty ? "" : "\u{A0}\(change.unit)")").foregroundStyle(ScreenArt.seal))")
            } else {
                Text(change.name).foregroundStyle(ScreenArt.seal)
            }
        }
        .font(.printed(15, .subheadline))
        .accessibilityLabel(change.spoken)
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

// MARK: Charms

private struct CharmPage: View {
    let state: VillageState
    let width: CGFloat
    let toggle: (Place) -> Void

    var body: some View {
        HStack {
            ForEach(0..<max(VillageState.mostCharms, state.charmSlots), id: \.self) { index in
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
