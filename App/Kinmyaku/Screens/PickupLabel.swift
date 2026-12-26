import GameCore
import SwiftUI

/// What was picked up and what it is worth: "Silver +14". Gold says what it is for instead.
/// The rarer the ore, the larger its label, and gems and gold have rays behind them.
struct PickupLabel: View {
    let ore: Ore
    let worth: Int
    var count = 1
    @State private var hasLanded = false
    @Environment(\.accessibilityReduceMotion) private var isStill

    /// 0 for copper to 4 for pearl.
    private var rank: Int {
        switch ore {
        case .copper: 0
        case .silver: 1
        case .amethyst, .gold: 2
        case .opal: 3
        case .pearl: 4
        }
    }

    var body: some View {
        let size = CGFloat(15 + rank * 2), picture = CGFloat(20 + rank * 4)
        HStack(spacing: 6) {
            Drawing("Icons/ore_\(ore)", picture)
                .scaleEffect(hasLanded || isStill ? 1 : 1.7)
                .background {
                    if rank >= 2 {
                        Drawing("burst", picture * 2.3)
                            .rotationEffect(.degrees(hasLanded && !isStill ? 40 : 0))
                            .scaleEffect(hasLanded || isStill ? 1 : 0.3)
                    }
                }
            Text(count > 1 ? "\(ore.title) ×\(count)" : ore.title).font(.carved(size, .callout))
            if ore == .gold {
                Text("mends the village").font(.printed(14, .subheadline)).foregroundStyle(ScreenArt.gold)
            } else {
                HStack(spacing: 3) {
                    Text("+\(worth * count)")
                    Drawing("Icons/coin", size)
                }
                .font(.printed(size, .callout))
            }
        }
        .lineLimit(1)
        .fixedSize()
        .padding(.leading, rank >= 2 ? 14 : 10)
        .padding(.trailing, 12)
        .frame(minHeight: picture + 10)
        .plaque()
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .onAppear { withAnimation(isStill ? nil : .spring(duration: 0.45, bounce: 0.35)) { hasLanded = true } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(ore == .gold ? "\(count) gold, mends the village" : "\(count) \(ore.title), \(worth * count) coins")
    }
}

/// The labels over the miner, the newest nearest to them. Each comes up from below and floats away.
struct PickupStack: View {
    let pickups: [Pickup]
    /// Just above the head, in the space that this view fills.
    let point: CGPoint
    /// Where the labels may be.
    let area: CGRect
    @Environment(\.accessibilityReduceMotion) private var isStill

    /// Half of the widest label, so that none runs off the side.
    private static let halfWidth: CGFloat = 124
    private static let height: CGFloat = 190

    var body: some View {
        let x = min(max(point.x, area.minX + Self.halfWidth), max(area.maxX - Self.halfWidth, area.minX + Self.halfWidth))
        // A low screen has room for fewer. They follow her in every frame, and only their place may be new then.
        Labels(pickups: pickups.suffix(area.height < 500 ? 3 : PickupLog.most), isStill: isStill)
            .equatable()
            .frame(width: Self.halfWidth * 2, height: Self.height, alignment: .bottom)
            .offset(x: x - Self.halfWidth, y: max(point.y, area.minY + Self.height) - Self.height)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .allowsHitTesting(false)
    }
}

private struct Labels: View, @MainActor Equatable {
    let pickups: [Pickup]
    let isStill: Bool

    var body: some View {
        VStack(spacing: 3) {
            ForEach(pickups) { pickup in
                PickupLabel(ore: pickup.ore, worth: pickup.worth, count: pickup.count)
                    .transition(isStill ? .opacity : .asymmetric(insertion: .offset(y: 22).combined(with: .opacity),
                                                                 removal: .offset(y: -34).combined(with: .opacity)))
            }
        }
        .animation(.easeOut(duration: 0.35), value: pickups.map(\.id))
    }
}

extension Ore {
    var title: String { "\(self)".capitalized }
}
