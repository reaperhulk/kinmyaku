import GameCore
import OSLog
import Scenery
import UIKit

/// Owns the Metal layer, touches, layout and the frame loop.
final class GameView: UIView {
    override class var layerClass: AnyClass { CAMetalLayer.self }
    private var metalLayer: CAMetalLayer { layer as! CAMetalLayer }

    private(set) var screenLayout = ScreenLayout(size: .zero)
    private(set) var controls = TouchControls()
    private var loop = FixedStepLoop()
    private let session: GameSession
    private var lastFrame: TimeInterval?
    private lazy var renderer = Renderer(layer: metalLayer)
    private var displayLink: CADisplayLink?
    private var hingeOpenness = 1.0
    private let log = Logger(subsystem: "com.reaperhulk.kinmyaku", category: "layout")

    #if DEBUG
    private let readout = UILabel()
    private var stepCount = 0
    private var frameCount = 0
    private var readoutTime: TimeInterval = 0
    #endif

    init(session: GameSession) {
        self.session = session
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        // Mid-resize, show the old frame at its true size instead of stretching the tiles.
        metalLayer.contentsGravity = .center
        metalLayer.isOpaque = true

        if #available(iOS 27.1, *) {
            addInteraction(UIHingeInteraction { [weak self] _, update in
                self?.hingeChanged(angle: update.hinge?.angle)
            })
        }

        #if DEBUG
        readout.font = .monospacedSystemFont(ofSize: 11, weight: .medium)
        readout.textColor = .white
        readout.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        readout.numberOfLines = 0
        addSubview(readout)
        #endif
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used") }

    // MARK: Layout

    /// The angle is in radians, with pi meaning flat. Nil means there is no hinge.
    private func hingeChanged(angle: CGFloat?) {
        hingeOpenness = angle.map { min(max(Double($0) / .pi, 0), 1) } ?? 1
        screenLayout.hingeOpenness = hingeOpenness
        session.layout = screenLayout
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0, bounds.height > 0 else { return }

        var fold: CGRect?
        if #available(iOS 27.1, *) {
            fold = reservedRegions(kind: .division).first { $0.isActive }?.frame
        }
        let safe = safeAreaInsets
        let new = ScreenLayout(
            size: bounds.size,
            insets: .init(top: safe.top, left: safe.left, bottom: safe.bottom, right: safe.right),
            fold: fold,
            hingeOpenness: hingeOpenness)

        let scale = traitCollection.displayScale
        metalLayer.contentsScale = scale
        metalLayer.drawableSize = CGSize(width: bounds.width * scale, height: bounds.height * scale)

        if !new.hasSameAreas(as: screenLayout) {
            loop.layoutChanged(at: CACurrentMediaTime())
            controls.releaseAll()
            log.info("size \(new.size.debugDescription) play \(new.playArea.debugDescription) control \(new.controlArea.debugDescription) fold \(fold?.debugDescription ?? "none")")
        }
        screenLayout = new
        if session.layout != new { session.layout = new }
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        setNeedsLayout()
    }

    // MARK: Frames

    override func didMoveToWindow() {
        super.didMoveToWindow()
        displayLink?.invalidate()
        displayLink = nil
        guard window != nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    @objc private func frame(_ link: CADisplayLink) {
        guard screenLayout.size != .zero else { return }
        let steps = loop.advance(to: link.targetTimestamp)
        if session.isPaused { controls.releaseAll() }
        let stick = controls.vector
        let input = Input(move: Vec2(Double(stick.x), Double(stick.y)), jump: controls.isJumpHeld, tool: controls.isToolHeld)
        for _ in 0..<steps { session.step(input) }
        if steps > 0 { controls.wereRead() }
        let elapsed = min(link.targetTimestamp - (lastFrame ?? link.targetTimestamp), 0.1)
        session.frame(elapsed: elapsed)
        lastFrame = link.targetTimestamp
        drawScene(input, elapsed: elapsed)
        #if DEBUG
        updateReadout(steps: steps, time: link.targetTimestamp)
        #endif
    }

    private func drawScene(_ input: Input, elapsed: Double) {
        let feet = session.isFinaleShown ? Finale.watcher : session.playerPosition(blend: Double(loop.blend))
        let play = screenLayout.playArea
        // Only the ending moves the eye away from the tiles' own size, to take in the whole hall.
        let shot = session.scenery.finale.map(Finale.camera)
        let tile = shot.map { min(ScreenLayout.tileSize, play.width / CGFloat($0.across)) } ?? ScreenLayout.tileSize
        let reachX = Float(play.width / tile / 2)
        let reachY = Float(play.height / tile / 2)
        // Stop at the sides of the mountain, unless the screen is wider than all of it.
        let width = Float(session.game.world.width)
        let camera = shot?.middle ?? SIMD2(reachX * 2 >= width ? width / 2 : min(max(feet.x, reachX), width - reachX), feet.y - 0.44)
        session.pose(at: feet, input: input, elapsed: elapsed, reach: SIMD2(reachX, reachY))
        let rows = Int((camera.y - reachY).rounded(.down)) ... Int((camera.y + reachY).rounded(.down))

        renderer.prepare(session.scenery.sets(near: camera.y, isEndingNear: session.isEndingNear))
        let reach = SIMD2(reachX, reachY)
        let scenery = session.scenery.picture(session.game, View(camera: camera, reach: reach), time: session.clock,
                                              blend: session.isPaused ? 1 : Double(loop.blend))

        let stick = controls.stick
        let jump = screenLayout.jumpCenter, tool = screenLayout.toolCenter
        // Nothing to press while the ending plays.
        let showsButtons = shot == nil
        let uniforms = FrameUniforms(
            play: SIMD4(play),
            stick: SIMD4(Float(stick?.base.x ?? 0), Float(stick?.base.y ?? 0),
                         Float(stick?.knob.x ?? 0), Float(stick?.knob.y ?? 0)),
            jump: SIMD4(Float(jump.x), Float(jump.y), showsButtons ? Float(ScreenLayout.jumpRadius) : 0,
                        controls.isJumpHeld ? 1 : 0),
            tool: SIMD4(Float(tool.x), Float(tool.y), showsButtons && session.status.hasLine ? Float(ScreenLayout.toolRadius) : 0,
                        controls.isToolHeld ? 1 : 0),
            size: SIMD2(Float(bounds.width), Float(bounds.height)),
            camera: camera,
            scale: Float(metalLayer.contentsScale),
            tile: Float(tile),
            stickVisible: stick == nil ? 0 : 1)
        renderer.draw(Frame(
            uniforms: uniforms,
            map: GroundMap(session.game.world, cuts: session.cuts, at: session.clock, rows: rows),
            lamps: Lamps.list(for: session.game, feet: feet, lantern: SIMD2<Float>(session.shownCast.miner.lamp),
                              brightness: Float(session.shownCast.miner.lampBrightness), time: session.clock, reach: reach, glows: scenery.glows),
            scenery: scenery, figures: session.shownCast.figures, time: session.clock), to: metalLayer)
    }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            controls.began(ObjectIdentifier(touch), at: touch.location(in: self), in: screenLayout, hasTool: session.status.hasLine)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { controls.moved(ObjectIdentifier(touch), to: touch.location(in: self)) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { controls.ended(ObjectIdentifier(touch)) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches { controls.ended(ObjectIdentifier(touch)) }
    }

    // MARK: Debug readout

    #if DEBUG
    private func updateReadout(steps: Int, time: TimeInterval) {
        stepCount += steps
        frameCount += 1
        let elapsed = time - readoutTime
        guard elapsed >= 0.25 else { return }
        let vector = controls.vector
        let play = screenLayout.playArea
        readout.text = String(
            format: " %@ %.0fx%.0f  play %.0fx%.0f \n hinge %.2f  %.0f steps/s  %.0f fps%@ \n stick %+.2f %+.2f  jump %@  x %.1f y %.1f ",
            "\(screenLayout.arrangement)", screenLayout.size.width, screenLayout.size.height,
            play.width, play.height, screenLayout.hingeOpenness,
            Double(stepCount) / elapsed, Double(frameCount) / elapsed,
            loop.isFrozen(at: time) ? "  FROZEN" : "",
            vector.x, vector.y, controls.isJumpHeld ? "held" : "-", 
            session.game.player.position.x, session.game.player.position.y)
        readout.frame.size = readout.sizeThatFits(CGSize(width: 1000, height: 200))
        readout.frame.origin = CGPoint(x: safeAreaInsets.left + 12, y: play.maxY - readout.bounds.height - max(safeAreaInsets.bottom, 8))
        stepCount = 0
        frameCount = 0
        readoutTime = time
    }
    #endif
}

private extension SIMD4<Float> {
    init(_ rect: CGRect) {
        self.init(Float(rect.minX), Float(rect.minY), Float(rect.width), Float(rect.height))
    }
}
