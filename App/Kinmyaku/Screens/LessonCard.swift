import GameCore
import SwiftUI

/// The signs of the short prompts. Each is one ink, like the signs on the buttons.
enum LessonSign: String, CaseIterable {
    case stick, jump, swing, dig, climb, home, coin, lamp

    /// The name of its picture in `Glyphs`.
    var picture: String { self == .home ? "house" : rawValue }

    init(_ lesson: Lesson) {
        self = switch lesson {
        case .walk: .stick
        case .jump: .jump
        case .hatch, .digDown, .digAside: .dig
        case .climb: .climb
        case .swing: .swing
        case .full, .lift, .mend: .home
        case .lamp: .lamp
        case .shop: .coin
        }
    }
}

/// A short prompt while playing: a sign and one line on a strip of paper. With a controller or a keyboard, the sign is the button to press. It never takes a touch, and VoiceOver reads it as it comes up.
struct LessonCard: View {
    let text: String
    let sign: LessonSign
    @Environment(\.buttonSigns) private var signs

    init(_ text: String, sign: LessonSign) {
        self.text = text
        self.sign = sign
    }

    /// The words follow what is played with, so give the same `signs` as the environment has.
    init(_ lesson: Lesson, signs: ButtonSigns?) {
        self.init(lesson.text(with: signs?.kind), sign: LessonSign(lesson))
    }

    private var buttons: [ButtonSign] { signs?.buttons(for: sign) ?? [] }

    var body: some View {
        HStack(spacing: 11) {
            if buttons.isEmpty {
                Sign(sign.picture, size: 24)
                    .foregroundStyle(ScreenArt.paper)
                    .frame(width: 42, height: 42)
                    .background { Drawing("round_red", 44) }
            } else {
                ButtonPlates(signs: buttons, size: buttons.count > 1 ? 36 : 42)
            }
            Text(text)
                .font(.printed(17, .callout))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, 13)
        .padding(.trailing, 20)
        .padding(.vertical, 10)
        .paperSheet()
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .frame(maxWidth: 400)
        .padding(.horizontal, 12)
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
        .transition(.opacity)
        .task(id: text) { AccessibilityNotification.Announcement((buttons.map(\.name) + [text]).joined(separator: ". ")).post() }
    }
}

extension Lesson {
    /// The same line for whatever she is played with.
    @MainActor func text(for hands: Pads.Kind) -> String {
        guard hands != .touch else { return text }
        let isPad = hands == .controller, names = Pads.names
        switch self {
        case .walk: return isPad ? "Walk with the left stick" : "Walk with the arrow keys"
        case .jump: return "Press \(isPad ? names.jump : "Space") to jump. Hold it to fall slowly"
        case .swing: return "Careful! Press \(isPad ? names.swing : "X") to knock it back"
        case .shop, .mend: return text + ". Press \(isPad ? names.door : "E") at the door"
        default: return text
        }
    }
}
