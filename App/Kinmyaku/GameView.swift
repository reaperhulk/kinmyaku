import GameCore
import OSLog
import Scenery
import Story
import UIKit

/// Owns the Metal layer, touches, layout and the frame loop.
final class GameView: UIView {
    override class var layerClass: AnyClass { CAMetalLayer.self }
    private var metalLayer: CAMetalLayer { layer as! CAMetalLayer }

    private(set) var screenLayout = ScreenLayout(size: .zero)
    private(set) var controls = TouchControls()
    private var pads = Pads()
    /// Keys that the game has not seen yet, and keys that were pressed on a page and are still held.
    private var unread: Pads.Keys = [], spent: Pads.Keys = []
    private var loop = FixedStepLoop()
    private let session: GameSession
    private var lastFrame: TimeInterval?
    private var hasDrawn = false
    /// The grounds near the eye, and the group of rows that they were last looked up for.
    private var grounds = GroundSet(), groundRow = Int.min
    private var lastRow: Float = 0
    private lazy var renderer = Renderer(layer: metalLayer)
    private var displayLink: CADisplayLink?
    private var queue = PictureQueue(), undrawn = 0.0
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
        // `-readout 0` leaves it out of a picture.
        if UserDefaults.standard.object(forKey: "readout") == nil { addSubview(readout) }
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
        var safe = safeAreaInsets
        // The buttons of a window on an iPad lie over its top left corner, outside the safe area. The hearts go under them.
        if traitCollection.userInterfaceIdiom == .pad {
            safe.top += max(0, edgeInsets(for: .margins(cornerAdaptation: .vertical)).top - layoutMargins.top)
        }
        let new = ScreenLayout(
            size: bounds.size,
            insets: .init(top: safe.top, left: safe.left, bottom: safe.bottom, right: safe.right),
            fold: fold,
            hingeOpenness: hingeOpenness,
            jumpOnLeft: session.settings.jumpOnLeft)

        let scale = graphics.scale(most: traitCollection.displayScale)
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
        guard let window else { return }
        // On an iPad or a Mac. Anything smaller has no room for the menus.
        window.windowScene?.sizeRestrictions?.minimumSize = CGSize(width: 400, height: 600)
        #if targetEnvironment(macCatalyst)
        window.windowScene?.titlebar?.titleVisibility = .hidden
        #endif
        // A CAMetalDisplayLink was tried in its place. It never waits, but leaves the graphics chip less time: 57 pictures a minute came late.
        let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        framesWanted = 0
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    /// Pictures a second. Set again when it changes.
    private var framesWanted = 0

    private func pace(_ link: CADisplayLink) {
        judgeGraphics(at: link.timestamp)
        let frames = min(session.framesNeeded, graphics.frames)
        guard frames != framesWanted else { return }
        framesWanted = frames
        let most = Float(frames)
        link.preferredFrameRateRange = CAFrameRateRange(minimum: min(most, 60), maximum: most, preferred: most)
    }

    private var judge: GraphicsJudge?, nextJudgement = 0.0, graphics = GraphicsLevel.high

    /// Follows the choice in the settings, or the device: every few seconds, as neither changes quickly.
    private func judgeGraphics(at time: Double) {
        guard time > nextJudgement || session.settings.graphics.level.map({ $0 != graphics }) == true else { return }
        nextJudgement = time + 3
        var judge = judge ?? GraphicsJudge(isFast: Pads.isMac || (window?.screen.maximumFramesPerSecond ?? 60) > 60)
        judge.update(at: time, heat: ProcessInfo.processInfo.thermalState, savesPower: ProcessInfo.processInfo.isLowPowerModeEnabled)
        self.judge = judge
        let level = session.settings.graphics.level ?? judge.level
        session.draw(level)
        guard level != graphics else { return }
        log.info("graphics \(level.rawValue)")
        graphics = level
        setNeedsLayout()
    }

    /// The phone does not lock by itself.
    private var staysOn = false

    @objc private func frame(_ link: CADisplayLink) {
        guard screenLayout.size != .zero else { return }
        #if targetEnvironment(macCatalyst)
        // A click on a button of a page may take the keys away.
        if !isFirstResponder { becomeFirstResponder() }
        #endif
        pace(link)
        #if DEBUG || MEASURE
        let start = CACurrentMediaTime()
        Meters.beginLaps()
        defer { Soak.current?.frameEnded(link, began: start, rate: min(framesWanted, window?.screen.maximumFramesPerSecond ?? 120)) }
        #endif
        let steps = loop.advance(to: link.targetTimestamp, speed: session.speed)
        if session.isPaused { controls.releaseAll() }
        if screenLayout.jumpOnLeft != session.settings.jumpOnLeft { setNeedsLayout() }
        if session.touch != controls { session.touch = controls }
        let stick = controls.vector
        var input = Input(move: Vec2(Double(stick.x), Double(stick.y)), jump: controls.isJumpHeld, tool: controls.isToolHeld, swing: controls.isPickaxeHeld)
        readPads(at: link.targetTimestamp, &input)
        #if DEBUG || MEASURE
        if let soak = Soak.current {
            soak.renderer = renderer
            input = soak.input(session, steps: steps)
            soak.isShowing(session)
        }
        #endif
        if steps > 0, controls.hasNewCracker { session.lightCracker() }
        for _ in 0..<steps {
            #if DEBUG || MEASURE
            if let trip = Rehearsal.current { input = trip.input(session) }
            if let leaving = Leaving.current { input = leaving.input(session) }
            #endif
            session.step(input)
        }
        if steps > 0 { controls.wereRead(); unread = [] }
        let elapsed = min(link.targetTimestamp - (lastFrame ?? link.targetTimestamp), 0.1)
        lap("steps")
        session.frame(elapsed: elapsed)
        #if DEBUG || MEASURE
        Rehearsal.current?.look(at: session, elapsed: elapsed)
        Leaving.current?.look(at: session, elapsed: elapsed)
        #endif
        lap("session")
        lastFrame = link.targetTimestamp
        #if DEBUG || MEASURE
        let staysOn = session.needsLight || Soak.minutes > 0 || Measurement.isAsked
        #else
        let staysOn = session.needsLight
        #endif
        if staysOn != self.staysOn {
            self.staysOn = staysOn
            UIApplication.shared.isIdleTimerDisabled = staysOn
        }
        // The title covers everything. One frame is drawn behind it, to have the pictures ready.
        if session.screen != .title || !hasDrawn {
            undrawn += elapsed
            if queue.skips(at: link.targetTimestamp) {
                #if DEBUG || MEASURE
                Meters.skips += 1
                #endif
            } else {
                drawScene(input, elapsed: undrawn)
                undrawn = 0
                queue.waited(renderer.pictureWait)
            }
        }
        #if DEBUG || MEASURE
        if !hasDrawn { Meters.titleAge = Meters.age }
        #endif
        hasDrawn = true
        #if DEBUG
        updateReadout(steps: steps, time: link.targetTimestamp)
        #endif
    }

    /// Adds what a controller or a keyboard says, or moves over the page that is open.
    private func readPads(at time: TimeInterval, _ input: inout Input) {
        let way = pads.read(at: time), held = pads.state.held, focus = MenuFocus.shared
        if pads.state.isUsed { session.use(pads.state.kind) }
        if session.isOnPage {
            (unread, spent) = ([], held)
            guard session.hands != .touch else { return }
            focus.show()
            if let way { focus.move(way) }
            if pads.pressed.contains(.confirm) { focus.press() } else if pads.pressed.contains(.back) { session.back() }
            return
        }
        focus.hide()
        spent.formIntersection(held)
        guard pads.state.isUsed || !unread.isEmpty else { return }
        let new = pads.pressed
        if new.contains(.pause) { return session.pause() }
        if new.contains(.map) { session.pause(); return session.open(.map) }
        if new.contains(.door) { session.actHere() }
        if new.contains(.cracker) { session.lightCracker() }
        unread.formUnion(new)
        let keys = held.subtracting(spent).union(unread)
        if pads.state.stick != .zero { input.move = Vec2(pads.state.stick.x, pads.state.stick.y) }
        input.jump = input.jump || keys.contains(.jump)
        input.swing = input.swing || keys.contains(.swing)
        input.tool = input.tool || keys.contains(.line)
    }

    private func drawScene(_ input: Input, elapsed: Double) {
        let play = screenLayout.playArea, size = SIMD2(Float(play.width), Float(play.height))
        func uniforms(_ camera: SIMD2<Float>, _ tile: Float) -> FrameUniforms {
            FrameUniforms(play: SIMD4(play), size: SIMD2(Float(bounds.width), Float(bounds.height)), camera: camera,
                          scale: Float(metalLayer.contentsScale), tile: tile)
        }
        defer { lap("drawing") }
        if let story = session.storyFrame(size) {
            lap("story")
            load(near: story.view.camera.y)
            lap("loading")
            renderer.draw(Frame(uniforms: uniforms(story.view.camera, story.tile), map: story.map, lamps: story.lamps, scenery: story.scenery,
                                figures: story.figures, time: story.time), to: metalLayer)
            return
        }

        let feet = session.playerPosition(blend: Double(loop.blend))
        var tile = Float(screenLayout.tile)
        var reach = size / tile / 2
        var camera = SIMD2(View.column(feet: feet, reach: reach.x), View.row(feet: feet.y, reach: reach.y))
        let place = Vec2(Double(feet.x), Double(feet.y))
        if let shot = session.moment?.camera(feet: place, size) {
            (camera, reach, tile) = (shot.view.camera, shot.view.reach, shot.tile)
        }
        // The picture goes on beside the play area, to the edges of the screen.
        let left = Double(camera.x) - Double((play.midX - bounds.minX) / CGFloat(tile)), right = Double(camera.x) + Double((bounds.maxX - play.midX) / CGFloat(tile))
        session.pose(at: feet, input: input, elapsed: elapsed, reach: reach, seen: left...right)
        let rows = Int((camera.y - reach.y).rounded(.down)) ... Int((camera.y + reach.y).rounded(.down))

        lap("pose")
        load(near: camera.y)
        lap("loading")
        let view = View(camera: camera, reach: reach)
        var scenery = session.scenery.picture(session.game, view, time: session.clock, blend: session.isPaused ? 1 : Double(loop.blend))
        lap("scenery")
        session.moment?.add(to: &scenery, view, tile: tile, sheets: session.sheets)
        var lamps = Lamps.list(for: session.game, feet: feet, lantern: SIMD2<Float>(session.cast.miner.lamp),
                               brightness: Float(session.cast.miner.lampBrightness), time: session.clock, reach: reach, glows: scenery.glows)
        if let lamp = session.moment?.lamp(feet: place) { lamps = [lamp] + lamps.prefix(Lamps.most - 1) }

        session.moveWords { place in
            CGPoint(x: play.midX + CGFloat((place.x - camera.x) * tile), y: play.midY + CGFloat((place.y - camera.y) * tile))
        }
        lap("lamps")
        renderer.draw(Frame(uniforms: uniforms(camera, tile), map: GroundMap(session.game.world, cuts: session.cuts, at: session.clock, rows: rows),
                            lamps: lamps, scenery: scenery, figures: session.cast.figures, time: session.clock), to: metalLayer)
    }

    private func lap(_ name: String) {
        #if DEBUG || MEASURE
        Meters.lap(name)
        #endif
    }

    private func load(near row: Float) {
        let here = session.neededSets(near: row)
        var sets = here
        let next = session.nextRow
        if let next { sets.formUnion(session.neededSets(near: next)) }
        if session.isNearlyOut { sets.formUnion(session.neededSets(near: 0)) }
        // A few rows at a time are enough, because there is much more around them.
        let group = Int((next ?? row) / 4)
        if groundRow != group { (groundRow, grounds) = (group, GroundMap.grounds(session.game.world, near: next ?? row)) }
        // After a jump, as when she faints, the last picture stays until the new one is complete.
        // When a scene has named the next place there is time for that one, and what is on the screen now was asked for before.
        let jumps = abs(row - lastRow) > 12
        renderer.prepare(sets, grounds, now: jumps ? here : [], groundsWait: jumps && next == nil)
        lastRow = row
        session.arePicturesReady = renderer.isReady(sets) && (next == nil || renderer.areGroundsSettled)
    }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        // A mouse has no thumbs. It is for the pages.
        guard !Pads.isMac else { return }
        session.use(.touch)
        for touch in touches {
            controls.began(ObjectIdentifier(touch), at: touch.location(in: self), in: screenLayout, hasTool: session.status.hasLine, hasCracker: session.status.crackers > 0)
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

    // MARK: Keys

    #if targetEnvironment(macCatalyst)
    // `Pads` asks which keys are held. A Mac beeps at every key that nobody takes, so they end here, apart from the shortcuts of the menus.
    override var canBecomeFirstResponder: Bool { true }

    private func forMenus(_ presses: Set<UIPress>) -> Set<UIPress> { presses.filter { $0.key?.modifierFlags.contains(.command) == true } }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        let rest = forMenus(presses)
        if !rest.isEmpty { super.pressesBegan(rest, with: event) }
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        let rest = forMenus(presses)
        if !rest.isEmpty { super.pressesEnded(rest, with: event) }
    }
    #endif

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

/// Finds out when one picture too many waits for the display. That happens after a frame that came late, and stays: from then on every frame
/// has to wait about 6 ms until the layer gives back a picture, and now and then half of the frames come late for a while.
/// Leaving out one picture ends it.
struct PictureQueue {
    /// Frames in a row that had to wait, and until when no other picture is left out.
    private var waits = 0, rest = -Double.infinity

    /// How long the last frame waited for a picture to draw into.
    mutating func waited(_ seconds: Double) { waits = seconds > 0.003 ? waits + 1 : 0 }

    /// Whether to leave this picture out. Not more than twice a second, in case that the wait has another reason.
    mutating func skips(at time: Double) -> Bool {
        guard waits >= 4, time >= rest else { return false }
        (waits, rest) = (0, time + 0.5)
        return true
    }
}
