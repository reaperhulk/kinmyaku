import Foundation

/// One button of a game controller, or one key, as a sign to be drawn.
struct ButtonSign: Hashable {
    enum Shape: Hashable {
        case round, shoulder, key
        /// A stick or a cross of directions is its own picture.
        case bare
    }

    enum Face: Hashable {
        /// A picture in `Glyphs`, turned by some degrees.
        case picture(String, turned: Double = 0)
        case letters(String)
        /// One of the system's own symbols, for a button that has no print here.
        case system(String)
    }

    let shape: Shape
    let face: Face
    /// What VoiceOver calls it.
    let name: String
}

extension ButtonSign {
    /// The sign of a controller's button, from the `sfSymbolsName` and the `localizedName` that the system gives for it.
    /// So it is a cross on a DualSense and an A on an Xbox controller, and it follows the player's own choice of buttons in the system's settings.
    init(symbol: String, name: String) {
        let parts = symbol.split(separator: ".").map(String.init)
        let first = parts.first ?? "", second = parts.dropFirst().first
        self.name = name
        switch (first, second) {
        case ("xmark", _): (shape, face) = (.round, .picture("cross"))
        case ("circle", "circle"): (shape, face) = (.round, .picture("ring"))
        case ("square", "circle"), ("triangle", "circle"): (shape, face) = (.round, .picture(first))
        case ("line", _): (shape, face) = (.round, .picture("bars"))
        case ("plus", _): (shape, face) = (.round, .letters("+"))
        case ("minus", _): (shape, face) = (.round, .letters("-"))
        case ("dpad", _): (shape, face) = (.bare, .picture("dpad"))
        case ("l", "joystick"), ("r", "joystick"):
            (shape, face) = parts.contains("press") ? (.round, .letters(first.uppercased() + "3")) : (.bare, .picture("thumbstick"))
        case (_, "rectangle"), (_, "button"):
            (shape, face) = first.count <= 2 ? (.shoulder, .letters(first.uppercased())) : (.round, .system(symbol))
        case (_, "circle") where first.count == 1: (shape, face) = (.round, .letters(first.uppercased()))
        default: (shape, face) = (.round, .system(symbol))
        }
    }

    enum Key: Hashable {
        case left, right, up, down, space, escape, enter, shift, tab
        case letter(Character)
    }

    init(key: Key) {
        shape = .key
        (face, name) = switch key {
        case .left: (.picture("arrow", turned: -90), "Left arrow")
        case .right: (.picture("arrow", turned: 90), "Right arrow")
        case .up: (.picture("arrow"), "Up arrow")
        case .down: (.picture("arrow", turned: 180), "Down arrow")
        case .space: (.letters("Space"), "Space")
        case .escape: (.letters("Esc"), "Escape")
        case .enter: (.letters("Enter"), "Enter")
        case .shift: (.letters("Shift"), "Shift")
        case .tab: (.letters("Tab"), "Tab")
        case .letter(let letter): (.letters(letter.uppercased()), letter.uppercased())
        }
    }
}

/// The buttons that belong to each move, for whoever plays with a controller or a keyboard. The screens read it from the environment, and nil means touch.
struct ButtonSigns: Equatable {
    enum Kind { case controller, keyboard }

    var kind: Kind
    /// The stick, or the keys for left and right.
    var walk: [ButtonSign]
    /// The stick, or the keys for left, down and right.
    var dig: [ButtonSign]
    var jump: ButtonSign
    var swing: ButtonSign
    var line: ButtonSign
    /// Does what the door offers.
    var door: ButtonSign
    var pause: ButtonSign
    /// Closes a page.
    var back: ButtonSign
    /// Lights a blast cracker.
    var cracker: ButtonSign

    /// The buttons to print beside a lesson, or none if it has nothing to press.
    func buttons(for sign: LessonSign) -> [ButtonSign] {
        switch sign {
        case .stick: walk
        case .jump: [jump]
        case .swing: [swing]
        case .dig: dig
        // One direction is enough: against the wall.
        case .climb: walk.suffix(1) + [jump]
        case .door: [door]
        case .home, .coin, .lamp: []
        }
    }

    /// The button that does the same as a round button on the screen.
    func button(forRound sign: String) -> ButtonSign? {
        switch sign {
        case "pause": pause
        case "close": back
        default: nil
        }
    }
}

extension ButtonSigns {
    /// The arrow keys, with the other hand on the letters.
    static let keys = ButtonSigns(
        kind: .keyboard,
        walk: [ButtonSign(key: .left), ButtonSign(key: .right)], dig: [ButtonSign(key: .left), ButtonSign(key: .down), ButtonSign(key: .right)],
        jump: ButtonSign(key: .space), swing: ButtonSign(key: .letter("x")), line: ButtonSign(key: .letter("c")), door: ButtonSign(key: .letter("e")),
        pause: ButtonSign(key: .escape), back: ButtonSign(key: .escape), cracker: ButtonSign(key: .letter("v")))

    static let playStation = controller(
        jump: ButtonSign(symbol: "xmark.circle", name: "Cross button"), swing: ButtonSign(symbol: "square.circle", name: "Square button"),
        door: ButtonSign(symbol: "triangle.circle", name: "Triangle button"), back: ButtonSign(symbol: "circle.circle", name: "Circle button"),
        line: ButtonSign(symbol: "r1.rectangle.roundedbottom", name: "R1 button"), pause: ButtonSign(symbol: "line.3.horizontal.circle", name: "Options button"),
        cracker: ButtonSign(symbol: "l2.rectangle.roundedtop", name: "L2 button"))

    static let xbox = controller(
        jump: ButtonSign(symbol: "a.circle", name: "A button"), swing: ButtonSign(symbol: "x.circle", name: "X button"),
        door: ButtonSign(symbol: "y.circle", name: "Y button"), back: ButtonSign(symbol: "b.circle", name: "B button"),
        line: ButtonSign(symbol: "rb.rectangle.roundedbottom", name: "Right bumper"), pause: ButtonSign(symbol: "line.3.horizontal.circle", name: "Menu button"),
        cracker: ButtonSign(symbol: "lt.rectangle.roundedtop", name: "Left trigger"))

    /// A controller's buttons, with its left stick for walking and digging.
    static func controller(jump: ButtonSign, swing: ButtonSign, door: ButtonSign, back: ButtonSign, line: ButtonSign, pause: ButtonSign, cracker: ButtonSign) -> ButtonSigns {
        let stick = ButtonSign(symbol: "l.joystick", name: "Left stick")
        return ButtonSigns(kind: .controller, walk: [stick], dig: [stick], jump: jump, swing: swing, line: line, door: door, pause: pause, back: back, cracker: cracker)
    }
}
