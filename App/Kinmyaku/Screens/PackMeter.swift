import SwiftUI

/// How full the pack is and what it would sell for, always in sight while playing. The gold in it stands apart.
/// A full pack turns red and says so.
struct PackMeter: View {
    let count: Int
    let capacity: Int
    /// Coins that it would sell for. Nil leaves the amount out.
    let worth: Int?
    let gold: Int
    let open: () -> Void
    @Environment(\.accessibilityReduceMotion) private var isStill

    private var isFull: Bool { count >= capacity }

    var body: some View {
        Button(action: open) {
            HStack(spacing: 5) {
                pack
                goldPart
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .animation(isStill ? nil : .easeOut(duration: 0.25), value: [count, capacity, worth ?? 0, gold])
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityHint("Shows what is in it")
        .accessibilityAddTraits(.isButton)
    }

    private var spoken: String {
        var words = isFull ? ["Pack full"] : ["Pack \(count) of \(capacity)"]
        if let worth { words.append("worth \(worth) coins") }
        if gold > 0 { words.append("and \(gold) gold for the village") }
        return words.joined(separator: ", ")
    }

    private var pack: some View {
        HStack(spacing: 9) {
            Drawing("Icons/pack", 24)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text("\(count)/\(capacity)").contentTransition(.numericText(value: Double(count)))
                    if isFull { Text("Full").font(.carved(15, .callout)) }
                }
                .font(.printed(16, .callout))
                Capsule().fill(ScreenArt.deepInk)
                    .overlay(alignment: .leading) {
                        Capsule().fill(isFull ? ScreenArt.gold : ScreenArt.paper)
                            .frame(width: 58 * min(Double(count) / Double(max(capacity, 1)), 1))
                    }
                    .clipShape(.capsule)
                    .overlay { Capsule().stroke(ScreenArt.paper.opacity(0.8), lineWidth: 1.1) }
                    .frame(width: 58, height: 8)
            }
            if let worth {
                HStack(spacing: 3) {
                    Drawing("Icons/coin", 20)
                    Text("+\(worth.formatted())").font(.printed(17, .callout)).contentTransition(.numericText(value: Double(worth)))
                }
            }
        }
        .fixedSize()
        .foregroundStyle(ScreenArt.paper)
        .padding(.horizontal, 11)
        .frame(minHeight: 48)
        .background { ScreenArt.stretching(isFull ? "button_red" : "plaque", 14, 14, isFull ? 16 : 14, 14) }
    }

    @ViewBuilder private var goldPart: some View {
        if gold > 0 {
            HStack(spacing: 3) {
                Drawing("Icons/ore_gold", 22)
                Text("+\(gold)").font(.printed(17, .callout)).contentTransition(.numericText(value: Double(gold)))
            }
            .fixedSize()
            .foregroundStyle(ScreenArt.ink)
            .padding(.horizontal, 9)
            .frame(minHeight: 48)
            .background { ScreenArt.stretching("button_gold", 14, 14, 16, 14) }
            .transition(isStill ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
        }
    }
}
