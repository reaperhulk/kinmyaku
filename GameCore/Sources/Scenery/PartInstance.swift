import Foundation

/// One part ready to draw. Must match `PartInstance` in Parts.h.
public struct PartInstance: Sendable, Equatable, BitwiseCopyable {
    /// World direction of the part's own x, then of its y.
    public var axes: SIMD4<Float>
    /// Own corner and size around the pivot, in tiles.
    public var box: SIMD4<Float>
    /// Push of the far end, power, ripple and wind.
    public var bend = SIMD4<Float>(0, 1, 0, 0)
    /// World place of the pivot.
    public var origin: SIMD2<Float>
    /// Where the two waves of a bend are, in turns.
    public var waves = SIMD2<Float>()
    /// The number of its first piece among those of its set, then how many it has in the lowest bits.
    public var pieces: UInt32
    public var flags: UInt32 = 0
    public var opacity: Float = 1
    /// Which running part this is, for its flow settings.
    public var flow: UInt32 = 0

    /// Bends along its own x instead of y.
    public static let bendsAlongX: UInt32 = 1
    /// Set in the rock, so it takes the light that falls on rock and cannot be seen in the dark.
    public static let inRock: UInt32 = 2
    /// Behind the ground line, so it stops there.
    public static let sky: UInt32 = 4
    public static let flows: UInt32 = 8
    /// Shines by itself.
    public static let shines: UInt32 = 16
    /// Seen through the openings in the cave wall. `waves` then holds the first and last row it may cover.
    public static let beyond: UInt32 = 32
    /// Painted or fixed on the cave wall, so it stops where the wall opens.
    public static let onWall: UInt32 = 64
    /// The sun, the moon and the stars, which the light of the sky does not change.
    public static let heavenly: UInt32 = 128
    /// How far away it is, from 0 to 127, stands in the bits from here up.
    public static let distance: UInt32 = 8
    /// How many bits of `pieces` hold the count.
    public static let pieceCountBits: UInt32 = 3
}

/// Wind in the village and the air that a running player stirs up.
public struct Breeze: Sendable {
    private var place = SIMD2<Float>()
    private var push: Float = 0

    public init() {}

    public mutating func update(player: SIMD2<Float>, speed: Float, elapsed: Float) {
        let rate = 1 - Float(exp(Double(-elapsed * 6)))
        let gap = player - place
        place += (gap * gap).sum() > 9 ? gap : gap * rate
        push += (min(max(speed / 5, -1.2), 1.2) - push) * rate
    }

    /// A push of wind that crosses the village about every eight seconds, from 0 to 1.
    public static func gust(at x: Float, _ time: Float) -> Float {
        func wave(_ along: Float, _ wrap: Float, _ shift: Float, _ width: Float) -> Float {
            let place = (along - wrap * (along / wrap).rounded(.down) - shift) / width
            return exp(-place * place)
        }
        return wave(time * 3.2 - x + 40, 52, 26, 2.2) + 0.35 * wave(time * 2.1 - x + 9, 31, 15, 1.6)
    }

    func stirred(at spot: SIMD2<Float>) -> Float {
        let gap = (spot - place) / SIMD2(0.9, 1.1)
        return push * exp(-(gap * gap).sum())
    }
}

private let turn = 2 * Float.pi

/// A move from a part's own space to the world: world = origin + across * x + down * y.
struct Pose {
    var across = SIMD2<Float>(1, 0), down = SIMD2<Float>(0, 1), origin = SIMD2<Float>()

    func callAsFunction(_ p: SIMD2<Float>) -> SIMD2<Float> { origin + across * p.x + down * p.y }

    func then(_ outer: Pose) -> Pose {
        Pose(across: outer.across * across.x + outer.down * across.y,
             down: outer.across * down.x + outer.down * down.y, origin: outer(origin))
    }
}

extension Placement {
    /// How far the drift has carried it. It starts again off to the left when it leaves on the right.
    private func drifted(_ part: Part, _ time: Float) -> Float {
        for case .drift(let speed, let wrap) in part.motion {
            let far = (speed * time).truncatingRemainder(dividingBy: wrap)
            return !self.repeat && x + far > wrap - 6 ? far - wrap : far
        }
        return 0
    }

    func pose(_ part: Part, _ time: Float, wind: Float) -> Pose {
        var pose = Pose()
        // The inverse in play.py undoes these from first to last, so here the last comes first.
        for motion in part.motion.reversed() {
            switch motion {
            case .sway(let degrees, let period):
                let swing = sin(turn * (time / period + phase)) * (0.72 + 0.28 * sin(turn * (time / period / 3.7 + phase * 5)))
                let lean = cos(1.1 * time * turn / period)
                pose = pose.then(.turned(degrees * (swing + 1.7 * wind * lean * lean) * .pi / 180))
            case .spin(let speed):
                pose = pose.then(.turned((speed * time).truncatingRemainder(dividingBy: 360) * .pi / 180))
            case .squash(let period, let x, let y):
                let e = 0.5 + 0.5 * sin(turn * (time / period + phase))
                let tall = y.x + (y.y - y.x) * e
                pose = pose.then(Pose(across: SIMD2(x.x + (x.y - x.x) * e, 0),
                                      down: SIMD2(0, abs(tall) > 0.08 ? tall : tall < 0 ? -0.08 : 0.08)))
            case .bend, .bob, .drift, .flow: break
            }
        }
        var place = SIMD2(x + drifted(part, time), y)
        for case .bob(let far, let up, let periodX, let periodY) in part.motion {
            place += SIMD2(far * sin(turn * (time / periodX + phase)), up * sin(turn * (time / periodY + phase + 0.25)))
        }
        return pose.then(Pose(across: SIMD2(flip ? -scale : scale, 0), down: SIMD2(0, scale), origin: place))
    }

    func wind(_ part: Part, _ time: Float, _ breeze: Breeze?) -> Float {
        guard part.gust else { return 0 }
        guard let breeze else { return Breeze.gust(at: x, time) }
        // Wind stays outdoors. The air a player stirs up moves things everywhere.
        return (y <= 0.5 ? Breeze.gust(at: x, time) : 0) + breeze.stirred(at: SIMD2(x, y))
    }
}

private extension Pose {
    static func turned(_ angle: Float) -> Pose {
        Pose(across: SIMD2(cos(angle), sin(angle)), down: SIMD2(-sin(angle), cos(angle)))
    }
}

extension PartInstance {
    init(_ part: Part, _ sheet: PartSheet, _ pose: Pose) {
        axes = SIMD4(pose.across.x, pose.across.y, pose.down.x, pose.down.y)
        box = SIMD4(-part.pivot.x * part.size.x, -part.pivot.y * part.size.y, part.size.x, part.size.y)
        pieces = part.pieceNumbers
        origin = pose.origin
        if part.flow != nil {
            flags |= Self.flows
            flow = part.flowNumber
        }
    }

    mutating func setBend(_ placement: Placement, _ part: Part, _ time: Float, wind: Float) {
        for case .bend(let amount, let period, let power, let ripple, let alongX) in part.motion {
            let way: Float = !alongX && placement.flip ? -1 : 1
            bend = SIMD4(way * amount / placement.scale, power, ripple, 1.9 * wind)
            let beat = time / period
            waves = SIMD2(beat + placement.phase, beat * 2.3 + placement.phase * 3)
            waves -= SIMD2(waves.x.rounded(.down), waves.y.rounded(.down))
            if alongX { flags |= Self.bendsAlongX }
        }
    }

    /// Whether a place in the world is within the box of the part as it stands without bending.
    func covers(_ place: SIMD2<Float>) -> Bool {
        let away = place - origin, area = axes.x * axes.w - axes.y * axes.z
        guard area != 0 else { return false }
        let x = (away.x * axes.w - away.y * axes.z) / area - box.x, y = (away.y * axes.x - away.x * axes.y) / area - box.y
        return x >= 0 && x <= box.z && y >= 0 && y <= box.w
    }

    /// Where a point of the part, measured from its pivot, stands in the world. The shader does the same.
    public func place(_ point: SIMD2<Float>) -> SIMD2<Float> {
        var p = point
        let alongX = flags & Self.bendsAlongX != 0
        let far = min(abs(alongX ? p.x / box.z : p.y / box.w), 1.2)
        let wave = sin(turn * (waves.x - bend.z * far)) + 0.35 * sin(turn * (waves.y - bend.z * far))
        let push = bend.x * pow(far, bend.y) * (wave + bend.w)
        if alongX { p.y += push } else { p.x += push }
        return origin + SIMD2(axes.x, axes.y) * p.x + SIMD2(axes.z, axes.w) * p.y
    }
}
