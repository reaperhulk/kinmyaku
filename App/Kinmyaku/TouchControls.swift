import CoreGraphics
import simd

/// A floating stick, and buttons for jumping, the pickaxe and the grapple line. Each follows its own touch, so all work at once.
struct TouchControls: Equatable {
    typealias TouchID = ObjectIdentifier

    struct Stick: Equatable {
        let id: TouchID
        let base: CGPoint
        var knob: CGPoint
    }

    static let stickRadius: CGFloat = 56
    static let deadZone: Float = 0.12

    private(set) var stick: Stick?
    private var jumpTouch: TouchID?
    /// A press that the game has not seen yet. A quick tap can begin and end between two frames.
    private var hasNewJump = false
    private var toolTouch: TouchID?
    private var hasNewTool = false
    private var pickaxeTouch: TouchID?
    private var hasNewSwing = false
    private var crackerTouch: TouchID?
    /// One press lights one cracker.
    private(set) var hasNewCracker = false

    var isToolHeld: Bool { toolTouch != nil || hasNewTool }
    var isPickaxeHeld: Bool { pickaxeTouch != nil || hasNewSwing }
    var isCrackerHeld: Bool { crackerTouch != nil }
    var isJumpHeld: Bool { jumpTouch != nil || hasNewJump }

    /// Length 0 to 1. x is positive to the right, y is positive downwards.
    var vector: SIMD2<Float> {
        guard let stick else { return .zero }
        let v = SIMD2(Float((stick.knob.x - stick.base.x) / Self.stickRadius),
                      Float((stick.knob.y - stick.base.y) / Self.stickRadius))
        let length = simd_length(v)
        guard length > Self.deadZone else { return .zero }
        return v / length * min(1, (length - Self.deadZone) / (1 - Self.deadZone))
    }

    mutating func began(_ id: TouchID, at point: CGPoint, in layout: ScreenLayout, hasTool: Bool = false, hasCracker: Bool = false) {
        let button = layout.button(at: point, hasTool: hasTool, hasCracker: hasCracker)
        if button == .jump, jumpTouch == nil {
            (jumpTouch, hasNewJump) = (id, true)
        } else if button == .tool, toolTouch == nil {
            (toolTouch, hasNewTool) = (id, true)
        } else if button == .pickaxe, pickaxeTouch == nil {
            (pickaxeTouch, hasNewSwing) = (id, true)
        } else if button == .cracker, crackerTouch == nil {
            (crackerTouch, hasNewCracker) = (id, true)
        } else if stick == nil, layout.stickZone.contains(point) {
            stick = Stick(id: id, base: point, knob: point)
        }
    }

    mutating func moved(_ id: TouchID, to point: CGPoint) {
        guard let current = stick, current.id == id else { return }
        let dx = point.x - current.base.x, dy = point.y - current.base.y
        let scale = min(1, Self.stickRadius / max(hypot(dx, dy), 0.001))
        stick?.knob = CGPoint(x: current.base.x + dx * scale, y: current.base.y + dy * scale)
    }

    mutating func ended(_ id: TouchID) {
        if stick?.id == id { stick = nil }
        if jumpTouch == id { jumpTouch = nil }
        if toolTouch == id { toolTouch = nil }
        if pickaxeTouch == id { pickaxeTouch = nil }
        if crackerTouch == id { crackerTouch = nil }
    }

    /// Call after the game has run with these controls.
    mutating func wereRead() { (hasNewJump, hasNewTool, hasNewSwing, hasNewCracker) = (false, false, false, false) }

    mutating func releaseAll() {
        stick = nil
        jumpTouch = nil
        toolTouch = nil
        pickaxeTouch = nil
        crackerTouch = nil
        wereRead()
    }
}
