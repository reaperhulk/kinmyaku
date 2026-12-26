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
    /// How much of that price is missing. Nil when something else has to happen first.
    var missing: Int?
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
    @Environment(\.buttonSigns) private var signs
    private static let height: CGFloat = 240

    var body: some View {
        let width = min(area.width - 24, 420)
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(offers) { offer in
                Button { act(offer.act) } label: {
                    DoorCard(offer: offer, hasNote: offers.count == 1 && !isLow)
                        // The button takes the first that can be done.
                        .pressed(by: offer.id == offers.first(where: \.isOpen)?.id ? signs?.door : nil,
                                 at: .topTrailing, size: 34, over: CGSize(width: 10, height: -12))
                }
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
        if case .mend(let repair) = offer.act { MendCard(repair: repair, offer: offer, hasNote: hasNote) } else { sign }
    }

    private var sign: some View {
        HStack(spacing: 10) {
            Sign(picture, size: 26)
            VStack(alignment: .leading, spacing: 1) {
                Text(offer.title).font(.carved(17, .callout)).fixedSize(horizontal: false, vertical: true)
                if let detail = offer.detail {
                    Text(detail).font(.printed(14, .subheadline)).foregroundStyle(offer.isOpen ? ScreenArt.ink : ScreenArt.seal)
                }
            }
        }
        .foregroundStyle(ScreenArt.ink)
        .padding(.horizontal, 14)
        .padding(.top, 7)
        .padding(.bottom, 10)
        .frame(minHeight: 52)
        .background { ScreenArt.stretching("button_paper", 14, 14, 16, 14) }
        .contentShape(.rect)
    }

    private var picture: String {
        switch offer.act {
        case .shop: "shop"
        case .lift: "lift"
        case .footBath: "paw"
        case .message: "stamp"
        case .credits: "play"
        case .mend: "mend"
        }
    }
}

/// A broken house: what it will be, what mending it gives, and the gold it takes or what is missing. All of it can be pressed.
private struct MendCard: View {
    let repair: Repair
    let offer: DoorOffer
    let hasNote: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 11) {
                // As it will be, because that is what the gold is for.
                Drawing("Repairs/\(repair.rawValue)_mended", 64, 58)
                VStack(alignment: .leading, spacing: 2) {
                    Text(repair.title).font(.carved(19)).lineLimit(2).minimumScaleFactor(0.7)
                    Text(repair.use).font(.printed(14, .subheadline)).opacity(0.85)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if hasNote, let note = offer.note {
                Text(note).font(.printed(14, .subheadline)).opacity(0.85).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity)
            }
            if offer.isOpen {
                HStack(spacing: 9) { Text("Mend"); Amount.gold(repair.gold, size: 24) }
                    .font(.carved(19))
                    .padding(.bottom, 3)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background { ScreenArt.stretching("button_gold", 14, 14, 16, 14) }
            } else {
                HStack(spacing: 10) {
                    if let missing = offer.missing {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(offer.detail ?? "").font(.printed(15, .subheadline)).foregroundStyle(ScreenArt.seal)
                            ShareBar(share: 1 - Double(missing) / Double(max(repair.gold, 1)), color: ScreenArt.gold)
                        }
                    } else {
                        Sign("lock", size: 18)
                        Text(offer.detail ?? "").font(.printed(14, .subheadline)).fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Amount.gold(repair.gold, size: 24).font(.printed(18))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(width: 260)
        .paperSheet(mended: offer.isOpen)
        .contentShape(.rect)
    }
}
