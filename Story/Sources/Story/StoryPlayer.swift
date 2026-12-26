import GameCore
import Puppets
import Scenery

/// Everything needed to draw one moment of a scene, in the words of the app's renderer.
public struct StoryFrame: Sendable {
    public var view: View
    /// Points on the screen for each tile. It changes as the camera moves nearer and farther.
    public var tile: Float
    public var map: GroundMap
    public var lamps: [Lamp]
    public var scenery: Scenery.Picture
    public var figures: [Cast.Figure]
    public var time: Double
    /// Paper laid over the whole picture, from 0 to 1.
    public var veil: Float = 0
    /// Where the words of the message go, in points from the play area's top left corner, once the scroll is open.
    public var message: (low: SIMD2<Float>, high: SIMD2<Float>)?

    /// A few words over the picture, and how clearly they show, from 0 to 1.
    public var card: StoryCard?
    public var cardStrength: Float = 0

    public init(view: View, tile: Float, map: GroundMap, lamps: [Lamp], scenery: Scenery.Picture, figures: [Cast.Figure], time: Double) {
        (self.view, self.tile, self.map, self.lamps, self.scenery, self.figures, self.time) = (view, tile, map, lamps, scenery, figures, time)
    }
}

/// Something for the sound player to do now.
public enum StoryCue: Sendable, Equatable {
    case play(String)
    /// Music that belongs to the scene, by the name of its file.
    case music(String)
    /// Lets the scene's own music and sounds go quiet over this many seconds.
    case quiet(Double)
}

/// The scenes that play by themselves.
public enum StoryScene: Sendable, Equatable, CaseIterable {
    /// Before the first dig: the earthquake, and Elara going after a spark of gold.
    case opening
    /// The last repair. It waits with the message open until `close` is called.
    case ending
    /// Everyone together at the foot bath, for finding everything. It goes on until `close` is called.
    case family
    /// Finn's room opens, right after the last Elara has been found.
    case nursery
    /// Down through her own mountain once more, and home to everyone. For after the message.
    case credits
}

protocol Act: Sendable {
    /// The sets of parts that it draws from.
    var sets: Set<SceneName> { get }
    /// Seconds to the end, or nil while it waits to be closed.
    var end: Double? { get }
    /// When a skip would jump to, if there is anything left to skip.
    var skip: Double? { get }
    var cues: [(time: Double, cue: StoryCue)] { get }
    mutating func update(_ dt: Double, at time: Double)
    mutating func close(at time: Double)
    /// Goes straight to a later time. False when everything in between has to be played.
    mutating func jump(to time: Double) -> Bool
    /// The row where the eye will suddenly be next, once that is near.
    func nextRow(at time: Double) -> Float?
    func frame(at time: Double, _ screen: SIMD2<Float>) -> StoryFrame
}

extension Act {
    mutating func jump(to time: Double) -> Bool { false }
    func nextRow(at time: Double) -> Float? { nil }
}

/// Plays one scene. Call `update` once for each drawn frame, start the sounds it returns, and draw `frame`.
/// The last frame shows the game as it was given, seen as the game shows it, so that play goes on without a jump.
public struct StoryPlayer: Sendable {
    public let scene: StoryScene
    public private(set) var time = 0.0
    private var act: any Act
    /// Seconds since a skip was asked for. The paper covers the jump.
    private var skipping: (from: Double, target: Double, age: Double)?

    static let skipLength = 0.5

    /// - Parameters:
    ///   - scenery: the game's own scenery, which knows the caves that have been dug.
    ///   - carriesElara: whether Elara is in her basket just now.
    public init(_ scene: StoryScene, _ game: Game, _ scenery: Scenery, sheets: [SceneName: PartSheet], carriesElara: Bool = false) {
        self.scene = scene
        act = switch scene {
        case .opening: Opening(game, scenery, sheets)
        case .ending: Ending(game, scenery, sheets)
        case .family: Family(game, sheets)
        case .nursery: Nursery(game, scenery, sheets, carriesElara: carriesElara)
        case .credits: Credits(game, scenery, sheets)
        }
    }

    /// Have these loaded before the first frame. A scene that travels also needs `Scenery.sets(near:)` for where its eye is.
    public var sets: Set<SceneName> { act.sets }
    /// Have everything around this row loaded too, because the eye will be there without having passed what is between.
    public var nextRow: Float? { act.nextRow(at: skipping?.target ?? time) }
    public var isFinished: Bool { skipping == nil && (act.end.map { time >= $0 } ?? false) }
    /// False when there is nothing left to skip, as when the message is open.
    public var canSkip: Bool { skipping == nil && (act.skip.map { time < $0 - Self.skipLength } ?? false) }
    /// True while the scene waits for a tap to go on.
    public var isWaiting: Bool { act.end == nil && skipping == nil && time >= act.skip ?? 0 }

    public mutating func update(_ dt: Double) -> [StoryCue] {
        guard dt > 0, !isFinished else { return [] }
        if var skip = skipping {
            skip.age += dt
            if skip.age >= Self.skipLength / 2, time < skip.target {
                if act.jump(to: skip.target) { time = skip.target }
                // Everyone has to arrive where the scene would have left them.
                while time < skip.target { step(min(1.0 / 60, skip.target - time)) }
            }
            skipping = skip.age < Self.skipLength ? skip : nil
        }
        let before = time
        step(dt)
        guard skipping == nil else { return [] }
        return act.cues.filter { $0.time >= before && $0.time < time }.map(\.cue)
    }

    private mutating func step(_ dt: Double) {
        act.update(dt, at: time + dt)
        time += dt
    }

    /// Jumps to the end, or to the open message. Returns what the sound player should do.
    public mutating func skip() -> [StoryCue] {
        guard canSkip, let target = act.skip else { return [] }
        skipping = (time, target, 0)
        return scene == .ending ? [] : [.quiet(Self.skipLength)]
    }

    /// Call when the message has been read, or when the last scene has been watched for long enough.
    public mutating func close() -> [StoryCue] {
        guard isWaiting else { return [] }
        act.close(at: time)
        return scene == .family ? [.quiet(1.2)] : []
    }

    /// - Parameter screen: size of the play area in points.
    public func frame(_ screen: SIMD2<Float>) -> StoryFrame {
        var frame = act.frame(at: time, screen)
        if let skip = skipping {
            frame.veil = max(frame.veil, Float(1 - abs(skip.age / Self.skipLength * 2 - 1)))
        }
        return frame
    }
}
