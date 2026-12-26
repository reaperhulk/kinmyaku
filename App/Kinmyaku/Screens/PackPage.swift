import GameCore
import SwiftUI

/// Everything in the pack and what it is worth, and what the gold is for. Opened by tapping the pack while playing.
struct PackPage: View {
    let state: VillageState
    let close: () -> Void

    var body: some View {
        MenuFrame(title: "Your pack", coins: state.coins, gold: state.gold, close: close) { size in
            Page {
                fullness
                RowLine().padding(.top, 9)
                RowColumns(width: size.width) {
                    ForEach(shown, id: \.self) { ore in OreRow(ore: ore, count: state.pack[ore, default: 0], each: state.worth[ore, default: 0]) }
                }
                HStack {
                    Text("Sells for").font(.carved(18))
                    Spacer()
                    Amount.coins(state.packWorth, size: 24).font(.printed(21, .title3))
                }
                .padding(.vertical, 12)
                .accessibilityElement(children: .combine)
                GoldForVillage(state: state)
            }
        }
    }

    /// What she holds. Copper and silver are always there, so that an empty pack tells something too. Finer things stay a surprise.
    private var shown: [Ore] {
        [Ore.copper, .silver, .amethyst, .opal, .pearl].filter { $0 == .copper || $0 == .silver || state.pack[$0, default: 0] > 0 }
    }

    private var fullness: some View {
        let load = state.packLoad ?? state.packCount, isFull = load >= state.packCapacity
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("\(load) of \(state.packCapacity) pieces").font(.carved(18))
                Spacer()
                if isFull { Text("Full").font(.carved(18)).foregroundStyle(ScreenArt.seal) }
            }
            ShareBar(share: Double(load) / Double(max(state.packCapacity, 1)), color: isFull ? ScreenArt.seal : ScreenArt.indigo)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

private struct OreRow: View {
    let ore: Ore
    let count: Int
    let each: Int

    var body: some View {
        VStack(spacing: 7) {
            HStack(spacing: 12) {
                Drawing("Icons/ore_\(ore)", 36)
                VStack(alignment: .leading, spacing: 1) {
                    Text(ore.title).font(.carved(18))
                    Text("\(each) coins each").font(.printed(14, .subheadline)).opacity(0.8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text("×\(count)").font(.printed(18))
                Amount.coins(count * each).font(.printed(18)).frame(minWidth: 76, alignment: .trailing)
            }
            .opacity(count > 0 ? 1 : 0.5)
            RowLine()
        }
        .padding(.top, 7)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) \(ore.title), \(each) coins each, \(count * each) coins")
    }
}

/// Gold is not for sale. This says what it does instead, and how far it is to the next house.
private struct GoldForVillage: View {
    let state: VillageState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Drawing("Icons/ore_gold", 36)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Gold ×\(state.packGold)").font(.carved(18))
                    Text("Never sold. It mends the village.").font(.printed(14, .subheadline)).opacity(0.85)
                }
            }
            .accessibilityElement(children: .combine)
            if let goal = state.goals(withPack: true).first(where: \.isForGold) { GoalRow(goal: goal) }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ScreenArt.gold.opacity(0.28), in: .rect(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).stroke(ScreenArt.oldGold, lineWidth: 1.3) }
        .padding(.bottom, 6)
    }
}

/// A flat bar with a carved edge. `share` is 0 to 1.
struct ShareBar: View {
    let share: Double
    let color: Color

    var body: some View {
        GeometryReader { space in
            Rectangle().fill(color).frame(width: space.size.width * min(max(share, 0), 1))
        }
        .background(ScreenArt.ink.opacity(0.1))
        .clipShape(.rect(cornerRadius: 4))
        .overlay { RoundedRectangle(cornerRadius: 4).stroke(ScreenArt.ink, lineWidth: 1.4) }
        .frame(height: 11)
        .accessibilityHidden(true)
    }
}

/// Something to save up for: its picture, how much of the price is there, and what is missing.
struct GoalRow: View {
    let goal: VillageGoal

    var body: some View {
        HStack(spacing: 12) {
            picture.frame(width: 58, height: 54)
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.carved(17)).fixedSize(horizontal: false, vertical: true)
                if !goal.isReached { ShareBar(share: goal.share, color: goal.isForGold ? ScreenArt.gold : ScreenArt.indigo) }
                HStack(spacing: 6) {
                    if goal.isReached { Sign("tick", size: 16) }
                    Text(goal.isReached ? (goal.isForGold ? "Enough. Mend it at its door" : "Enough") : "\(goal.missing.formatted()) more")
                }
                .font(.printed(14, .subheadline))
                .foregroundStyle(goal.isReached ? ScreenArt.oldGold : ScreenArt.ink)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            (goal.isForGold ? Amount.gold(goal.price) : Amount.coins(goal.price)).font(.printed(18))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(goal.price) \(goal.isForGold ? "gold" : "coins"), \(goal.isReached ? "you have enough" : "\(goal.missing) more")")
    }

    private var title: String {
        switch goal.kind {
        case .tool(let tool, _): "Better \(tool.title.lowercased())"
        case .mending(let repair): repair.title
        }
    }

    @ViewBuilder private var picture: some View {
        switch goal.kind {
        case .tool(let tool, let level): Drawing("Tools/\(tool.rawValue)_\(level)", 48)
        case .mending(let repair): Drawing("Repairs/\(repair.rawValue)_mended", 58, 54)
        }
    }
}
