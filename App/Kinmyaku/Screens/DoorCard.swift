import GameCore
import SwiftUI

/// What can be done at a door of the street, or what is missing for it.
struct DoorOffer: Equatable, Identifiable {
    enum Act: Hashable { case shop, lift, footBath, message, credits, mend(Repair) }

    let act: Act
    let title: String
    /// What is missing, or what waits inside.
    var detail: String?
    /// The words on the door of a broken house.
    var note: String?
    /// The price, for a house that can be mended.
    var gold: Int?
    /// Whether it can be done now.
    var isOpen = true

    var id: Act { act }

    var spoken: String {
        [title, gold.map { "\($0) gold" }, detail, note].compactMap(\.self).joined(separator: ", ")
    }
}

/// The buttons over her head while she stands at a door.
struct DoorCards: View {
    let offers: [DoorOffer]
    /// Just above her head.
    let point: CGPoint
    /// Where they may be.
    let area: CGRect
    /// With little room over her head, the words on the door are left out.
    let isLow: Bool
    let act: (DoorOffer.Act) -> Void
    private static let height: CGFloat = 240

    var body: some View {
        let width = min(area.width - 24, 420)
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(offers) { offer in
                Button { act(offer.act) } label: { DoorCard(offer: offer, hasNote: offers.count == 1 && !isLow) }
                    .buttonStyle(Pressed())
                    .disabled(!offer.isOpen)
                    .takesRoom()
                    .accessibilityLabel(offer.spoken)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .frame(width: width, height: Self.height, alignment: .bottom)
        .position(x: min(max(point.x, area.minX + 12 + width / 2), area.maxX - 12 - width / 2), y: point.y - Self.height / 2)
    }

    private struct Pressed: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .offset(y: configuration.isPressed ? 2 : 0)
                .brightness(configuration.isPressed ? -0.06 : 0)
                .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
        }
    }
}

private struct DoorCard: View {
    let offer: DoorOffer
    let hasNote: Bool

    var body: some View {
        VStack(spacing: 5) {
            HStack(spacing: 10) {
                picture
                VStack(alignment: .leading, spacing: 1) {
                    Text(offer.title).font(.carved(17, .callout)).fixedSize(horizontal: false, vertical: true)
                    if let detail = offer.detail {
                        Text(detail).font(.printed(14, .subheadline)).foregroundStyle(offer.isOpen ? ScreenArt.ink : ScreenArt.seal)
                    }
                }
                if let gold = offer.gold { Amount.gold(gold, size: 24).font(.printed(20)) }
            }
            if hasNote, let note = offer.note {
                RowLine().frame(maxWidth: 260)
                Text(note).font(.printed(14, .subheadline)).opacity(0.85).multilineTextAlignment(.center)
                    .frame(maxWidth: 260).fixedSize(horizontal: false, vertical: true)
            }
        }
        .foregroundStyle(ScreenArt.ink)
        .padding(.horizontal, 14)
        .padding(.top, 7)
        .padding(.bottom, 10)
        .frame(minHeight: 52)
        .background { ScreenArt.stretching(!offer.isOpen ? "button_paper" : isMending ? "button_gold" : "button_paper", 14, 14, 16, 14) }
        .contentShape(.rect)
    }

    private var isMending: Bool { if case .mend = offer.act { true } else { false } }

    @ViewBuilder private var picture: some View {
        switch offer.act {
        case .shop: Sign("shop", size: 26)
        case .lift: Sign("lift", size: 26)
        case .footBath: Sign("paw", size: 26)
        case .message: Sign("stamp", size: 24)
        case .credits: Sign("play", size: 22)
        case .mend(let repair): Drawing("Repairs/\(repair.rawValue)_broken", 46, 42).saturation(offer.isOpen ? 1 : 0.4)
        }
    }
}
