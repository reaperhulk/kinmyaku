import SwiftUI

/// A block printed in one colour. It sinks 2 points while pressed.
struct InkButtonStyle: PrimitiveButtonStyle {
    enum Kind: String { case red, blue, paper, gold }
    var kind: Kind = .blue
    var size: CGFloat = 17
    var height: CGFloat = 48
    var fills = false

    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role, action: configuration.trigger) { configuration.label }
            .buttonStyle(InkPlate(kind: kind, size: size, height: height, fills: fills))
            .focusTarget(configuration.trigger)
    }
}

private struct InkPlate: ButtonStyle {
    let kind: InkButtonStyle.Kind
    let size: CGFloat, height: CGFloat
    let fills: Bool
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let isLight = kind == .red || kind == .blue
        configuration.label
            .font(.carved(size))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(!isEnabled ? ScreenArt.ink.opacity(0.7) : isLight ? ScreenArt.paper : ScreenArt.ink)
            .padding(.horizontal, 14)
            .padding(.bottom, 3)
            .frame(maxWidth: fills ? .infinity : nil, minHeight: height)
            .background { ScreenArt.stretching(isEnabled ? "button_\(kind.rawValue)" : "button_off", 14, 14, 16, 14) }
            .offset(y: configuration.isPressed ? 2 : 0)
            .brightness(configuration.isPressed ? -0.06 : 0)
            .contentShape(.rect)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

/// A round button with a sign on it, 44 points across. With a controller or a keyboard, the button that does the same hangs on its corner.
struct RoundButton: View {
    enum Kind: String { case red, ink, paper }
    let sign: String
    let title: String
    var kind: Kind = .ink
    let action: () -> Void
    @Environment(\.buttonSigns) private var signs

    var body: some View {
        Button(action: action) {
            Sign(sign, size: 20)
                .foregroundStyle(kind == .paper ? ScreenArt.ink : ScreenArt.paper)
                .frame(width: 44, height: 44)
                .background { Drawing("round_\(kind.rawValue)", 44) }
                .contentShape(.circle)
                .pressed(by: signs?.button(forRound: sign), at: .bottomTrailing, size: 24, over: CGSize(width: 5, height: 7))
        }
        .buttonStyle(.plain)
        .focusTarget(isMinor: true, action)
        .accessibilityLabel(title)
    }
}

/// An amount of coins or gold, with its picture.
struct Amount: View {
    enum Kind: String { case coin, gold, pack }
    let kind: Kind
    let text: String
    let spoken: String
    var size: CGFloat = 20

    static func coins(_ count: Int, size: CGFloat = 20) -> Amount {
        Amount(kind: .coin, text: count.formatted(), spoken: "\(count) coins", size: size)
    }

    static func gold(_ count: Int, size: CGFloat = 20) -> Amount {
        Amount(kind: .gold, text: count.formatted(), spoken: "\(count) gold", size: size)
    }

    var body: some View {
        HStack(spacing: 4) {
            Drawing("Icons/\(kind.rawValue)", size)
            Text(text).contentTransition(.numericText())
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }
}

extension View {
    /// The dark label that keeps words readable over any part of the world.
    func plaque() -> some View {
        foregroundStyle(ScreenArt.paper)
            .background { ScreenArt.stretching("plaque", 14, 14, 14, 14) }
    }

    /// A paper sheet for what comes up over the game. It is drawn once as a single picture: the system puts paper, round corners and
    /// border together again in every frame, which made one frame in thirty late while a card was up.
    func paperCard(mended: Bool = false) -> some View {
        foregroundStyle(ScreenArt.ink)
            .background { GeometryReader { space in Image(uiImage: ScreenArt.card(space.size, mended: mended)).resizable() } }
    }

    /// A sheet of paper with a carved border. Something finished gets a border mended with gold.
    func paperSheet(mended: Bool = false) -> some View {
        foregroundStyle(ScreenArt.ink)
            .background { ScreenArt.texture("paper").clipShape(.rect(cornerRadius: 14)) }
            .overlay { ScreenArt.stretching(mended ? "panel_frame_gold" : "panel_frame", 28, 28, 28, 28).allowsHitTesting(false) }
    }
}

/// The curtain across the top of a menu, as at the door of a Japanese shop. Its panels stir a little.
struct Curtain: View {
    let title: String
    var coins: Int?
    var gold: Int?
    var isLow = false
    let close: () -> Void
    @Environment(\.accessibilityReduceMotion) private var isStill

    var body: some View {
        let height: CGFloat = isLow ? 52 : 64
        ZStack(alignment: .top) {
            GeometryReader { space in
                let count = max(3, Int((space.size.width / 84).rounded()))
                TimelineView(.animation(minimumInterval: 1 / 30, paused: isStill)) { time in
                    let now = isStill ? 0 : time.date.timeIntervalSinceReferenceDate
                    HStack(spacing: -1) {
                        ForEach(0..<count, id: \.self) { index in
                            ScreenArt.stretching("noren", 4, 8, 14, 8)
                                .rotationEffect(.degrees(0.7 * sin(now * 1.3 + Double(index) * 0.9)), anchor: .top)
                        }
                    }
                }
            }
            .frame(height: height)
            .padding(.top, 6)
            .padding(.horizontal, 4)
            ScreenArt.stretching("noren_rod", 2, 14, 2, 14).frame(height: 14).padding(.horizontal, -4)
            HStack(spacing: 11) {
                Text(title).font(.carved(isLow ? 22 : 25, .title)).lineLimit(1).minimumScaleFactor(0.6)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 4)
                Group {
                    if let coins { Amount.coins(coins) }
                    if let gold { Amount.gold(gold) }
                }
                .font(.printed(17))
                RoundButton(sign: "close", title: "Close", kind: .red, action: close)
            }
            .foregroundStyle(ScreenArt.paper)
            .padding(.leading, 14)
            .padding(.trailing, 6)
            .frame(height: height)
            .padding(.top, 5)
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
        .accessibilityElement(children: .contain)
    }
}

/// The crack that fills with gold as things are mended or found. `share` is 0 to 1.
struct GoldLine: View {
    let share: Double

    var body: some View {
        ZStack {
            ScreenArt.image("gold_line").resizable().saturation(0).brightness(-0.35).opacity(0.35)
            ScreenArt.image("gold_line").resizable()
                .mask { Rectangle().scaleEffect(x: min(max(share, 0), 1), anchor: .leading) }
        }
        .frame(height: 16)
        .animation(.easeInOut(duration: 1.2), value: share)
        .accessibilityHidden(true)
    }
}

/// A thin line between two rows.
struct RowLine: View {
    var body: some View { Rectangle().fill(ScreenArt.ink.opacity(0.2)).frame(height: 1) }
}

/// A picture, a name, a sentence and a button on the right.
struct MenuRow<Picture: View, Extra: View, Trailing: View>: View {
    let title: String
    let detail: String?
    @ViewBuilder let picture: Picture
    @ViewBuilder let extra: Extra
    @ViewBuilder let trailing: Trailing

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 12) {
                picture
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.carved(18))
                    if let detail { Text(detail).font(.printed(14, .subheadline)).opacity(0.8) }
                    extra
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                trailing
            }
            RowLine()
        }
        .padding(.top, 9)
    }
}
