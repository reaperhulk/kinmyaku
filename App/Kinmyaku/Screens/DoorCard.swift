import GameCore
import SwiftUI

/// The card at the door of a broken building: what it is, what mending it gives, and the gold it takes.
struct DoorCard: View {
    enum Standing: Equatable {
        case ready
        /// How much gold is missing.
        case short(Int)
        /// What has to happen first, as a whole line.
        case waiting(String)
    }

    let repair: Repair
    let standing: Standing
    let mend: () -> Void

    static let width: CGFloat = 260

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 11) {
                // As it will be, because that is what the gold is for.
                Drawing("Repairs/\(repair.rawValue)_mended", 64, 58)
                VStack(alignment: .leading, spacing: 2) {
                    Text(repair.title).font(.carved(19)).lineLimit(2).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
                    Text(repair.use).font(.printed(14, .subheadline)).opacity(0.85)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
            switch standing {
            case .ready:
                Button(action: mend) {
                    HStack(spacing: 9) { Text("Mend"); Amount.gold(repair.gold, size: 24) }
                }
                .buttonStyle(InkButtonStyle(kind: .gold, size: 19, fills: true))
                .accessibilityLabel("Mend, \(repair.gold) gold")
            case .short(let missing):
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("\(missing) more gold").font(.printed(15, .subheadline)).foregroundStyle(ScreenArt.seal)
                        ShareBar(share: 1 - Double(missing) / Double(max(repair.gold, 1)), color: ScreenArt.gold)
                    }
                    price
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Costs \(repair.gold) gold, \(missing) more needed")
            case .waiting(let reason):
                HStack(spacing: 8) {
                    Sign("lock", size: 18)
                    Text(reason).font(.printed(14, .subheadline)).fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    price
                }
                .opacity(0.85)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(reason). Costs \(repair.gold) gold")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(width: Self.width)
        .paperSheet(mended: standing == .ready)
        // Larger letters would push the button off a low screen.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .contain)
    }

    private var price: some View { Amount.gold(repair.gold, size: 24).font(.printed(18)) }
}

extension DoorCard.Standing {
    /// `before` is the building that the rules want mended first, if any.
    init(_ repair: Repair, _ progress: GameCore.Progress, before: Repair? = nil) {
        if let before {
            self = .waiting("Mend the \(before.title.lowercased()) first")
        } else if progress.isAvailable(repair) {
            self = progress.gold >= repair.gold ? .ready : .short(repair.gold - progress.gold)
        } else if let layer = repair.layer {
            self = .waiting("First dig down to \(LiftStop(layer).title)")
        } else {
            self = .waiting(progress.repairs.count < Repair.allCases.count - 1 ? "Mend the rest of the village first" : "First find the hall under the mountain")
        }
    }
}
