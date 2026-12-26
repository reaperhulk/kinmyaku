import GameCore
import SwiftUI

/// The pack is counted out into coins, one ore after the other, and then what they can buy. A tap skips the counting.
struct SalePage: View {
    let sale: Sale
    /// After the sale, for what the coins and the gold can buy.
    let state: VillageState
    /// How much of the counting is done, from 0 to 1.
    @Binding var share: Double
    let size: CGSize
    let openShop: () -> Void
    var hear: (Sale.Step) -> Void = { _ in }
    /// Up to where the pieces have been heard, and when the last one was.
    @State private var heard = (share: 0.0, at: ContinuousClock.now)
    @Environment(\.accessibilityReduceMotion) private var isStill
    @Environment(\.accessibilityVoiceOverEnabled) private var isSpoken

    private var isDone: Bool { share >= 1 }
    /// A low screen has the way on beside the sum, because the end of the page is out of sight there.
    private var isLow: Bool { size.height < 420 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RowColumns(width: size.width) {
                ForEach(Array(sale.lines.enumerated()), id: \.element.id) { index, line in row(index, line) }
                if sale.gold > 0 { goldRow }
            }
            HStack(spacing: 16) {
                HStack {
                    Text("Sold for").font(.carved(21, .title3))
                    Spacer()
                    Amount.coins(sale.coins(at: share), size: 30).font(.printed(28, .title))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Sold for \(sale.total) coins")
                if isLow { Button("To the shop", action: openShop).buttonStyle(InkButtonStyle(kind: .red)) }
            }
            .padding(.vertical, 12)
            next
                .opacity(isDone ? 1 : 0)
                .allowsHitTesting(isDone)
                .accessibilityHidden(!isDone)
        }
        .contentShape(.rect)
        .onTapGesture { share = 1 }
        .focusTarget(isMinor: true) { share = 1 }
        .animation(isStill ? nil : .easeOut(duration: 0.3), value: isDone)
        .task { await count() }
        .onChange(of: share) { listen() }
    }

    /// A full pack would be nothing but noise, so there is some air between the pieces. Whoever skips the counting hears only its end.
    private func listen() {
        if isDone, heard.share < 1 {
            heard.share = 1
            return hear(.total(sale.total))
        }
        let now = ContinuousClock.now
        guard !isDone, now - heard.at >= .milliseconds(60), let ore = sale.piece(from: heard.share, to: share) else { return }
        heard = (share, now)
        hear(.piece(ore))
    }

    private func count() async {
        guard !isStill, !isSpoken else { share = 1; return }
        let clock = ContinuousClock(), start = clock.now
        while share < 1, !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(33))
            let gone = Double((clock.now - start) / .seconds(1))
            if share < 1 { share = min(1, gone / sale.seconds) }
        }
    }

    private func row(_ index: Int, _ line: Sale.Line) -> some View {
        let counted = sale.counted(index, of: line.count, at: share)
        return VStack(spacing: 7) {
            HStack(spacing: 12) {
                Drawing("Icons/ore_\(line.ore)", 36)
                VStack(alignment: .leading, spacing: 1) {
                    Text(line.ore.title).font(.carved(18))
                    Text("\(line.each) coins each").font(.printed(14, .subheadline)).opacity(0.8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text("×\(line.count)").font(.printed(18))
                Amount.coins(counted * line.each).font(.printed(18)).frame(minWidth: 76, alignment: .trailing)
            }
            RowLine()
        }
        .padding(.top, 7)
        .opacity(counted > 0 ? 1 : 0.55)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(line.count) \(line.ore.title), \(line.total) coins")
    }

    private var goldRow: some View {
        let counted = sale.gold(at: share)
        return VStack(spacing: 7) {
            HStack(spacing: 12) {
                Drawing("Icons/ore_gold", 36)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Gold").font(.carved(18))
                    Text("Kept to mend the village").font(.printed(14, .subheadline)).foregroundStyle(ScreenArt.oldGold)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Amount.gold(counted).font(.printed(18))
            }
            RowLine()
        }
        .padding(.top, 7)
        .opacity(counted > 0 ? 1 : 0.55)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(sale.gold) gold, kept to mend the village")
    }

    @ViewBuilder private var next: some View {
        let goals = state.fewGoals(4)
        let hasReached = goals.contains(where: \.isReached)
        if !goals.isEmpty {
            Text(hasReached ? "You have enough for" : "Save up for").font(.carved(18)).accessibilityAddTraits(.isHeader).padding(.bottom, 6)
        }
        RowColumns(width: size.width) {
            ForEach(goals) { goal in
                let row = VStack(spacing: 8) { GoalRow(goal: goal); RowLine() }.padding(.top, 8).contentShape(.rect)
                // Houses are mended at their doors, so there is nothing to press for them here.
                if goal.isForGold { row } else { Button(action: openShop) { row }.buttonStyle(.plain).focusTarget(openShop) }
            }
        }
        if !isLow {
            Button("To the shop", action: openShop)
                .buttonStyle(InkButtonStyle(kind: .red, height: 54, fills: true))
                .padding(.top, 14)
                .padding(.bottom, 6)
        }
    }
}
