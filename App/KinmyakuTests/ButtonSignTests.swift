import GameCore
import Testing
@testable import Kinmyaku

/// Every controller must be shown its own buttons, and nobody may be told to touch a screen they are not playing on.
struct ButtonSignTests {
    @Test(arguments: [
        ("xmark.circle", ButtonSign.Shape.round, ButtonSign.Face.picture("cross")),
        ("circle.circle", .round, .picture("ring")),
        ("square.circle.fill", .round, .picture("square")),
        ("triangle.circle", .round, .picture("triangle")),
        ("a.circle", .round, .letters("A")),
        ("x.circle", .round, .letters("X")),
        ("plus.circle", .round, .letters("+")),
        ("minus.circle", .round, .letters("-")),
        ("line.3.horizontal.circle", .round, .picture("bars")),
        ("line.horizontal.3.circle", .round, .picture("bars")),
        ("r1.rectangle.roundedbottom", .shoulder, .letters("R1")),
        ("rb.button.roundedbottom.horizontal", .shoulder, .letters("RB")),
        ("zr.rectangle.roundedtop", .shoulder, .letters("ZR")),
        ("l.rectangle.roundedbottom", .shoulder, .letters("L")),
        ("l.joystick", .bare, .picture("thumbstick")),
        ("l.joystick.press.down", .round, .letters("L3")),
        ("dpad.left.filled", .bare, .picture("dpad")),
    ])
    func aButtonHasItsPrint(symbol: String, shape: ButtonSign.Shape, face: ButtonSign.Face) {
        #expect(ButtonSign(symbol: symbol, name: "") == ButtonSign(shape: shape, face: face, name: ""))
    }

    @Test(arguments: ["rectangle.fill.on.rectangle.fill.circle", "square.and.arrow.up", "house.circle", "paddle", ""])
    func aButtonWithoutAPrintKeepsTheSymbolOfTheSystem(symbol: String) {
        #expect(ButtonSign(symbol: symbol, name: "") == ButtonSign(shape: .round, face: .system(symbol), name: ""))
    }

    @Test(arguments: [ButtonSigns.keys, .playStation, .xbox])
    func nobodyIsToldToTouchTheScreen(signs: ButtonSigns) {
        let lessons = Lesson.allCases.map { $0.text(with: signs.kind) } + HowTo.allCases.map { $0.text(jumpOnLeft: false, with: signs.kind) }
        for text in lessons {
            for word in ["touch", "drag", "thumb", "Press the arrow", "Press the pickaxe"] { #expect(!text.localizedCaseInsensitiveContains(word), "\(text)") }
        }
        for sign in [LessonSign.stick, .jump, .swing, .dig, .climb] { #expect(!signs.buttons(for: sign).isEmpty) }
        #expect(signs.button(forRound: "pause") == signs.pause && signs.button(forRound: "close") == signs.back)
    }

    @Test func touchKeepsItsOwnWords() {
        for lesson in Lesson.allCases { #expect(lesson.text(with: nil) == lesson.text) }
    }
}
