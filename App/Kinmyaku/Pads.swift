import GameController
import GameCore

/// Game controllers and keyboards. They are asked once a frame, because the game wants to know what is held, and work beside the touches.
@MainActor
struct Pads {
    /// Everything somebody can press, whatever they hold in their hands.
    struct Keys: OptionSet, Equatable {
        let rawValue: Int
        static let jump = Keys(rawValue: 1), swing = Keys(rawValue: 2), line = Keys(rawValue: 4), door = Keys(rawValue: 8)
        static let pause = Keys(rawValue: 16), map = Keys(rawValue: 32), confirm = Keys(rawValue: 64), back = Keys(rawValue: 128)
        static let cracker = Keys(rawValue: 256)
    }

    enum Kind: Equatable { case touch, controller, keyboard }

    #if targetEnvironment(macCatalyst)
    static let isMac = true
    #else
    static let isMac = false
    #endif
    /// What the game expects until something is used.
    static let usual = isMac ? Kind.keyboard : .touch

    struct State: Equatable {
        var stick = SIMD2<Double>()
        var held: Keys = []
        var kind = Kind.touch
        var isUsed: Bool { !held.isEmpty || stick != .zero }
    }

    private var last: Keys = []
    private var way: MenuFocus.Way?
    private var nextStep = 0.0
    private(set) var state = State()
    /// Went down since the last frame.
    private(set) var pressed: Keys = []

    static let deadZone = 0.22

    /// The buttons to print on the screen. A controller tells what its own are called.
    static func signs(for kind: Kind) -> ButtonSigns? {
        guard kind != .touch else { return nil }
        guard kind == .controller, let pad = GCController.current?.extendedGamepad else { return .keys }
        func sign(_ button: GCControllerButtonInput, or other: ButtonSign) -> ButtonSign {
            button.sfSymbolsName.map { ButtonSign(symbol: $0, name: button.localizedName ?? other.name) } ?? other
        }
        let usual = ButtonSigns.xbox
        return .controller(jump: sign(pad.buttonA, or: usual.jump), swing: sign(pad.buttonX, or: usual.swing), door: sign(pad.buttonY, or: usual.door),
                           back: sign(pad.buttonB, or: usual.back), line: sign(pad.rightShoulder, or: usual.line), pause: sign(pad.buttonMenu, or: usual.pause),
                           cracker: sign(pad.leftTrigger, or: usual.cracker))
    }

    /// - Parameter time: for repeating a step while the stick is held over.
    mutating func read(at time: Double) -> MenuFocus.Way? {
        state = Self.controller() ?? Self.keyboard() ?? State()
        pressed = state.held.subtracting(last)
        last = state.held
        let new = Self.way(of: state.stick)
        defer { way = new }
        guard let new else { return nil }
        if new != way { nextStep = time + 0.38; return new }
        guard time >= nextStep else { return nil }
        nextStep = time + 0.13
        return new
    }

    static func way(of stick: SIMD2<Double>) -> MenuFocus.Way? {
        guard max(abs(stick.x), abs(stick.y)) > 0.55 else { return nil }
        return abs(stick.x) > abs(stick.y) ? (stick.x < 0 ? .left : .right) : (stick.y < 0 ? .up : .down)
    }

    /// Length 0 to 1 beyond the dead zone, with y down as in the game.
    static func stick(_ x: Double, _ y: Double) -> SIMD2<Double> {
        let length = (x * x + y * y).squareRoot()
        guard length > deadZone else { return .zero }
        return SIMD2(x, y) / length * min(1, (length - deadZone) / (0.95 - deadZone))
    }

    /// Nil while nothing on it is touched, so that a keyboard works beside a controller that lies on the table.
    private static func controller() -> State? {
        guard let pad = GCController.current?.extendedGamepad else { return nil }
        var state = State(kind: .controller)
        state.stick = stick(Double(pad.leftThumbstick.xAxis.value), -Double(pad.leftThumbstick.yAxis.value))
        let cross = SIMD2(Double(pad.dpad.xAxis.value), -Double(pad.dpad.yAxis.value))
        if cross != .zero { state.stick = SIMD2(cross.x.rounded(), cross.y.rounded()) }
        func add(_ keys: Keys, _ button: GCControllerButtonInput?) { if button?.isPressed == true { state.held.formUnion(keys) } }
        add([.jump, .confirm], pad.buttonA)
        add([.line, .back], pad.buttonB)
        add(.swing, pad.buttonX)
        add(.door, pad.buttonY)
        add(.line, pad.rightShoulder)
        add(.line, pad.rightTrigger)
        add(.swing, pad.leftShoulder)
        add(.cracker, pad.leftTrigger)
        add(.pause, pad.buttonMenu)
        add(.map, pad.buttonOptions)
        return state.isUsed ? state : nil
    }

    private static func keyboard() -> State? {
        guard let keys = GCKeyboard.coalesced?.keyboardInput else { return nil }
        func isDown(_ codes: GCKeyCode...) -> Bool { codes.contains { keys.button(forKeyCode: $0)?.isPressed == true } }
        // Command and a letter is for the menus, such as Command-M.
        guard !isDown(.leftGUI, .rightGUI) else { return nil }
        var state = State(kind: .keyboard)
        state.stick.x = (isDown(.rightArrow, .keyD) ? 1 : 0) - (isDown(.leftArrow, .keyA) ? 1 : 0)
        state.stick.y = (isDown(.downArrow, .keyS) ? 1 : 0) - (isDown(.upArrow, .keyW) ? 1 : 0)
        if isDown(.spacebar) { state.held.formUnion([.jump, .confirm]) }
        if isDown(.keyJ, .keyX) { state.held.insert(.swing) }
        if isDown(.keyK, .keyC) { state.held.insert(.line) }
        if isDown(.keyE) { state.held.insert(.door) }
        if isDown(.returnOrEnter) { state.held.formUnion([.door, .confirm]) }
        if isDown(.escape) { state.held.formUnion([.pause, .back]) }
        if isDown(.keyV) { state.held.insert(.cracker) }
        if isDown(.keyM) { state.held.insert(.map) }
        return state.isUsed ? state : nil
    }
}
