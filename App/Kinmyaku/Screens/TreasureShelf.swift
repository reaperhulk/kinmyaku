import GameCore
import SwiftUI

/// Everything that was found broken and is whole again, on a shelf with a place for each. Tapping one tells what it does.
struct TreasureShelf: View {
    let found: Set<Treasure>
    let width: CGFloat
    @State private var chosen: Treasure?

    /// The one that was tapped, or the first there is.
    private var shown: Treasure? { chosen ?? Treasure.allCases.first(where: found.contains) }

    var body: some View {
        // Ten things make two or three boards, all but the last of them full.
        let count = width < 600 ? 4 : 5
        let side = min(96, (width - 40) / CGFloat(count) - 6)
        VStack(spacing: 0) {
            HStack {
                Text("Treasures").font(.carved(18)).accessibilityAddTraits(.isHeader)
                Spacer()
                Text("\(found.count) of \(Treasure.allCases.count)").font(.printed(16))
            }
            .padding(.bottom, 10)
            ForEach(Array(stride(from: 0, to: Treasure.allCases.count, by: count)), id: \.self) { start in
                let row = Treasure.allCases[start..<min(start + count, Treasure.allCases.count)]
                VStack(spacing: 0) {
                    HStack(spacing: 6) {
                        ForEach(row, id: \.self) { treasure in place(treasure, side).frame(maxWidth: .infinity) }
                        // The last board keeps the same distances.
                        ForEach(row.count..<count, id: \.self) { _ in Color.clear.frame(height: side).frame(maxWidth: .infinity) }
                    }
                    board
                }
                .padding(.bottom, 8)
            }
            words.padding(.bottom, 18)
        }
    }

    @ViewBuilder private func place(_ treasure: Treasure, _ side: CGFloat) -> some View {
        if found.contains(treasure) {
            Button { chosen = treasure } label: {
                Drawing("Treasures/\(treasure.rawValue)", side)
                    .scaleEffect(shown == treasure ? 1.08 : 1, anchor: .bottom)
                    .animation(.spring(duration: 0.25, bounce: 0.4), value: shown)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .focusTarget { chosen = treasure }
            .accessibilityLabel("\(treasure.name). \(treasure.perk)")
        } else {
            // Only the shadow of it, so there is something to wonder about.
            ScreenArt.image("Treasures/\(treasure.rawValue)_broken").renderingMode(.template).resizable().scaledToFit()
                .foregroundStyle(ScreenArt.ink.opacity(0.16))
                .frame(width: side, height: side)
                .accessibilityElement()
                .accessibilityLabel("Not found yet")
        }
    }

    private var board: some View {
        Rectangle().fill(Color(red: 0.55, green: 0.36, blue: 0.24))
            .frame(height: 9)
            .overlay(alignment: .top) { Rectangle().fill(Color(red: 0.76, green: 0.56, blue: 0.37)).frame(height: 3) }
            .overlay { Rectangle().stroke(ScreenArt.ink, lineWidth: 1.5) }
            .accessibilityHidden(true)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 1) {
            if let shown {
                Text(shown.name).font(.carved(18))
                Text(shown.perk).font(.printed(15, .subheadline))
            } else {
                Text("Old things lie broken in the mountain. Each one does something for good once it is whole.").font(.printed(15, .subheadline))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, minHeight: 46, alignment: .topLeading)
        .accessibilityHidden(shown != nil)
    }
}
