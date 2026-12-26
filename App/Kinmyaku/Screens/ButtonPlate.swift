import GameCore
import SwiftUI

extension EnvironmentValues {
    /// The buttons to print, or nil while the player touches the screen.
    @Entry var buttonSigns: ButtonSigns?
}

/// A controller's button or a key, printed on paper. A key grows with the word on it.
struct ButtonPlate: View {
    let sign: ButtonSign
    var size: CGFloat = 42
    /// How large the pictures of the plates are drawn.
    private static let drawn: CGFloat = 42

    var body: some View {
        let scale = size / Self.drawn
        Group {
            if sign.shape == .bare {
                face(size * 0.94)
            } else {
                face(size * (sign.shape == .shoulder ? 0.42 : 0.5))
                    .padding(.horizontal, (sign.shape == .round ? 8 : 9) * scale)
                    // The side of the button shows below, so its face is a little above the middle.
                    .padding(.bottom, (sign.shape == .shoulder ? 1.5 : 3) * scale)
                    .frame(minWidth: size)
                    .frame(width: sign.shape == .round ? size : nil, height: size)
                    .background { plate(scale) }
            }
        }
        .foregroundStyle(ScreenArt.ink)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(sign.name)
    }

    @ViewBuilder private func face(_ side: CGFloat) -> some View {
        switch sign.face {
        case .picture(let name, let turned): Sign(name, size: side).rotationEffect(.degrees(turned))
        case .system(let name): Image(systemName: name).resizable().scaledToFit().frame(width: side, height: side)
        case .letters(let letters):
            let height = size * (letters.count > 2 ? 0.38 : letters.count > 1 ? 0.4 : 0.52)
            Text(letters).font(.carvedAlways(height)).lineLimit(1)
        }
    }

    @ViewBuilder private func plate(_ scale: CGFloat) -> some View {
        switch sign.shape {
        case .round: Drawing("pad_round", size)
        case .key: ScreenArt.stretching("pad_key", 13, 13, 15, 13, scale: scale)
        case .shoulder: ScreenArt.stretching("pad_shoulder", 18, 17, 11, 17, scale: scale)
        case .bare: EmptyView()
        }
    }
}

/// The buttons of one move, side by side.
struct ButtonPlates: View {
    let signs: [ButtonSign]
    var size: CGFloat = 42

    var body: some View {
        HStack(spacing: size * 0.1) {
            ForEach(signs, id: \.self) { ButtonPlate(sign: $0, size: size) }
        }
    }
}

extension View {
    /// Prints a button on a corner of what it presses. VoiceOver leaves it out, because the thing itself can be pressed.
    func pressed(by sign: ButtonSign?, at corner: Alignment, size: CGFloat, over: CGSize) -> some View {
        overlay(alignment: corner) {
            if let sign {
                ButtonPlate(sign: sign, size: size)
                    .offset(over)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}

extension Lesson {
    /// The same lesson for touch, for a controller and for a keyboard. The button itself is printed beside the words.
    func text(with kind: ButtonSigns.Kind?) -> String {
        guard let kind else { return text }
        let isPad = kind == .controller
        return switch self {
        case .walk: isPad ? "Push the stick to walk" : "Hold an arrow key to walk"
        case .jump: "Press to jump. Hold it to fall slowly"
        case .hatch: "The way down is under the red gate. Stand on the hatch and \(isPad ? "push" : "press") down"
        case .digDown: isPad ? "Push down to dig" : "Hold the down arrow to dig"
        case .swing: "Careful! Press this to knock it back"
        case .pickaxe: "Press this to dig the way you face. \(isPad ? "Push up or down" : "Hold an arrow") to aim"
        case .sell, .shop, .lift, .mend: text + ". " + (isPad ? "This button opens doors" : "This key opens doors")
        case .digAside, .climb, .full, .lamp: text
        }
    }
}
