import SwiftUI

/// A short line that tells how something is done, at the moment when it is useful.
struct Prompt: Equatable {
    let sign: String
    let text: String
}

struct PromptCard: View {
    let prompt: Prompt
    /// One line, where a low screen has the width for it.
    var isLow = false

    var body: some View {
        HStack(spacing: 10) {
            HelpSign(prompt.sign, size: 26)
            Text(prompt.text).font(.printed(16, .callout)).fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(ScreenArt.ink)
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .frame(minHeight: 44)
        .paperSheet()
        .frame(maxWidth: isLow ? 520 : 380)
        .padding(.horizontal, 12)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
        .transition(.opacity)
        .onAppear { AccessibilityNotification.Announcement(prompt.text).post() }
    }
}

/// One of the buttons for the thumbs, or an ordinary sign.
struct HelpSign: View {
    let name: String
    let size: CGFloat
    init(_ name: String, size: CGFloat) { (self.name, self.size) = (name, size) }

    var body: some View {
        switch name {
        case "stick": Drawing("stick_knob", size)
        case "jump", "grapple": Drawing(name, size)
        case "pickaxe": PickaxePlate(level: 1, size: size, isHeld: false)
        default: Sign(name, size: size)
        }
    }
}

/// The button of the pickaxe shows the one that she carries.
struct PickaxePlate: View {
    let level: Int
    let size: CGFloat
    let isHeld: Bool

    var body: some View {
        ZStack {
            Drawing(isHeld ? "round_paper" : "round_ink", size)
            Drawing("Tools/pickaxe_\(min(max(level, 1), 6))", size * 0.62)
        }
    }
}

struct HelpScreen: View {
    let hasLine: Bool
    let close: () -> Void

    private var lines: [Prompt] {
        [Prompt(sign: "stick", text: "Put your thumb down on the open side of the screen and slide it to walk. Push against earth to dig."),
         Prompt(sign: "jump", text: "Jump. Hold it to jump higher and fall more slowly."),
         Prompt(sign: "pickaxe", text: "Swing the pickaxe.")]
            + (hasLine ? [Prompt(sign: "grapple", text: "Throw the grapple line and hold on to be pulled up.")] : [])
            + [Prompt(sign: "lamp", text: "Come home before the oil in your lamp runs out."),
               Prompt(sign: "house", text: "Go home takes you to the village from anywhere, for half of the ore in your pack."),
               Prompt(sign: "mend", text: "Sell ore for coins. The gold mends the village, and at last the shrine.")]
    }

    var body: some View {
        GeometryReader { space in
            PaperCard(width: space.size.height < 470 ? 620 : 420) {
                HStack {
                    Text("How to play").font(.carved(26, .title)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    RoundButton(sign: "close", title: "Close", kind: .red, action: close)
                }
                ForEach(lines, id: \.sign) { line in
                    HStack(spacing: 14) {
                        Group { if line.sign == "lamp" { Drawing("Icons/lamp", 30) } else { HelpSign(line.sign, size: 34) } }.frame(width: 38)
                        Text(line.text).font(.printed(16)).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
