import SwiftUI

/// A number that changes all the time. It keeps the room of the longest one of its length, so that nothing beside it moves,
/// and it changes at once: letters that roll over are drawn anew in every frame, and while she digs that would never stop.
struct SteadyText: View {
    private let text: String, widest: String

    /// At least as wide as `least`.
    init(_ text: String, as least: String) {
        self.text = text
        widest = String((text.count > least.count ? text : least).map { $0.isNumber ? "0" : $0 })
    }

    var body: some View {
        Text(widest).hidden().overlay(alignment: .leading) { Text(text).fixedSize() }
    }
}

/// How full the pack is and what it would sell for, always in sight while playing. The gold in it stands apart.
/// A full pack turns red and says so.
struct PackMeter: View {
    let count: Int
    let capacity: Int
    /// Coins that it would sell for. Nil leaves the amount out.
    let worth: Int?
    let gold: Int
    let open: () -> Void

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
                    SteadyText("\(count)/\(capacity)", as: "\(capacity)/\(capacity)")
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
                    SteadyText("+\(worth.formatted())", as: "+100").font(.printed(17, .callout))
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
                Text("+\(gold)").font(.printed(17, .callout))
            }
            .fixedSize()
            .foregroundStyle(ScreenArt.ink)
            .padding(.horizontal, 9)
            .frame(minHeight: 48)
            .background { ScreenArt.stretching("button_gold", 14, 14, 16, 14) }
        }
    }
}
