import GameCore
import SwiftUI

/// Something to do at a door of the street, or what is missing for it.
struct DoorOffer: Equatable, Identifiable {
    enum Act: Hashable { case shop, lift, footBath, message, credits, mend(Repair), enter(Doorway) }

    let act: Act
    let title: String
    /// What waits inside, or why it is still shut.
    var detail: String?
    /// For a broken house only.
    var standing: DoorCard.Standing?
    /// Whether it can be done now.
    var isOpen = true

    var id: Act { act }
    var isWaiting: Bool { if case .waiting = standing { true } else { false } }
}

/// What can be done where she stands in the street: over her head, or under the street where the screen is too low for that. A broken house has a card, and everything else a button.
struct DoorButtons: View {
    /// The nearest first.
    let offers: [DoorOffer]
    /// Just above her head, or just under the street.
    let point: CGPoint
    var isBelow = false
    /// Where they may be.
    let area: CGRect
    let act: (DoorOffer.Act) -> Void
    @Environment(\.buttonSigns) private var signs
    private static let height: CGFloat = 260

    var body: some View {
        let width = min(area.width - 24, 560)
        // Beside each other where there is room, and otherwise the nearest at the bottom.
        let isWide = width >= 540
        let stack = isWide ? AnyLayout(HStackLayout(alignment: .bottom, spacing: 8)) : AnyLayout(VStackLayout(spacing: 8))
        stack {
            ForEach(isWide ? offers : offers.reversed()) { offer in
                // On a narrow screen there is no room for a card and something else.
                if case .mend(let repair) = offer.act, let standing = offer.standing, isWide || offers.count == 1 {
                    DoorCard(repair: repair, standing: standing) { act(offer.act) }.pressed(by: sign(for: offer), at: .topTrailing, size: 34, over: CGSize(width: 10, height: -12)).takesRoom()
                } else {
                    button(offer).pressed(by: sign(for: offer), at: .topTrailing, size: 34, over: CGSize(width: 10, height: -12)).takesRoom()
                }
            }
        }
        .frame(width: width, height: Self.height, alignment: isBelow ? .top : .bottom)
        .position(x: min(max(point.x, area.minX + 12 + width / 2), area.maxX - 12 - width / 2), y: point.y + Self.height / 2 * (isBelow ? 1 : -1))
    }

    /// The button of a controller takes the first that can be done.
    private func sign(for offer: DoorOffer) -> ButtonSign? { offer.id == offers.first(where: \.isOpen)?.id ? signs?.door : nil }

    private func button(_ offer: DoorOffer) -> some View {
        Button { act(offer.act) } label: {
            HStack(spacing: 10) {
                Sign(sign(offer.act), size: 24)
                VStack(alignment: .leading, spacing: 0) {
                    Text(offer.standing == .ready ? "Mend the \(offer.title.lowercased())" : offer.title)
                    if let detail = offer.detail { Text(detail).font(.printed(14, .subheadline)) }
                }
                if case .mend(let repair) = offer.act { Amount.gold(repair.gold, size: 24) }
            }
        }
        .buttonStyle(InkButtonStyle(kind: offer.act == .shop || offer.act == .lift ? .red : offer.standing == nil ? .paper : .gold, size: 19, height: 62))
        .disabled(!offer.isOpen)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityElement(children: .combine)
    }

    private func sign(_ act: DoorOffer.Act) -> String {
        switch act {
        case .shop: "shop"
        case .lift: "lift"
        case .footBath: "paw"
        case .message: "stamp"
        case .credits: "play"
        case .enter(.into): "lamp"
        case .enter(.home): "village"
        case .mend: "mend"
        case .enter(.into): "lamp"
        case .enter(.home): "village"
        }
    }
}
