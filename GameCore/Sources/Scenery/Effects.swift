import Foundation
import GameCore

/// Short-lived splashes, puffs and pieces that answer what the player does.
public struct Effects: Sendable {
    struct Particle: Sendable {
        var part: String
        var place: SIMD2<Float>, speed: SIMD2<Float>
        var angle: Float, spin: Float
        var scale: Float
        /// How much larger it is at the end of its life.
        var swell: Float = 0
        var gravity: Float = 0, drag: Float = 0
        var age: Float = 0, life: Float
        /// Pieces of ore fly to the player instead of falling.
        var isDrawnIn = false
        /// Shown one after the other over its life. `part` is then the start of their names.
        var pictures = 0
    }

    /// A drawn blast or ring of dust, whose pictures follow each other at their own pace.
    struct Burst: Sendable {
        /// The start of the names of its pictures, and when each of them ends.
        let part: String, ends: [Float]
        let place: SIMD2<Float>
        var age: Float = 0

        static func blast(at place: SIMD2<Float>) -> Burst { Burst(part: "blast", ends: [0.05, 0.13, 0.23, 0.35], place: place) }
        static func dust(at place: SIMD2<Float>) -> Burst { Burst(part: "dust_ring", ends: [0.07, 0.16, 0.3], place: place) }

        /// The number of the picture that shows now, and how much of it is left. The last one fades.
        var now: (picture: Int, opacity: Float)? {
            guard let index = ends.firstIndex(where: { age < $0 }) else { return nil }
            guard index == ends.count - 1 else { return (index + 1, 1) }
            return (index + 1, (ends[index] - age) / (ends[index] - ends[index - 1]))
        }
    }

    static let most = 260
    private(set) var bursts: [Burst] = []
    private(set) var particles: [Particle] = []
    private var random: SplitMix64

    /// The same seed throws every chip the same way.
    public init(seed: UInt64 = .random(in: 0 ... .max)) { random = SplitMix64(seed: seed) }

    private mutating func any(_ range: ClosedRange<Float>) -> Float { .random(in: range, using: &random) }

    /// `debris` is for the ground that the event is about.
    public mutating func handle(_ event: Event, player: SIMD2<Float>, debris: Debris = .plain) {
        switch event {
        case .hit(let cell, _):
            let face = Self.face(of: cell, toward: player)
            swing(toward: face, from: player)
            burst(at: face, isGold: debris.bits == "gold")
            fling(debris, at: face, count: 3, from: player, power: 3.2)
        case .tooHard(let cell):
            let face = Self.face(of: cell, toward: player)
            swing(toward: face, from: player)
            burst(at: face, isGold: false)
            fling(debris, at: face, count: 1, from: player, power: 2)
        case .broke(let cell, _):
            let middle = SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.5)
            fling(debris, at: middle, count: debris.count, from: player, power: 5)
            for _ in 0..<3 { puff(at: middle, spread: 0.35, size: 0.42, rise: 0.4, of: debris.powder) }
        case .landed(let speed) where speed > 5:
            let strong = min(Float(speed) / 14, 1)
            for side: Float in [-1, 1] {
                puff(at: player + SIMD2(side * 0.2, -0.05), spread: 0.05, size: 0.18 + 0.2 * strong, rise: 0.2, drift: side * (0.8 + strong))
            }
        case .jumped: puff(at: player, spread: 0.1, size: 0.2, rise: 0.1)
        case .boulderLanded(let cell):
            for side: Float in [-1, -0.4, 0.4, 1] {
                puff(at: SIMD2(Float(cell.x) + 0.5 + side * 0.4, Float(cell.y) + 0.95), spread: 0.08, size: 0.5, rise: 0.35, drift: side * 1.6)
            }
            fling(debris, at: SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.9), count: 7, from: nil, power: 4)
        case .smashed(let cell):
            let middle = SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.6)
            for _ in 0..<4 { puff(at: middle, spread: 0.35, size: 0.4, rise: 0.4) }
            for _ in 0..<6 {
                add(Particle(part: "glint", place: middle, speed: SIMD2(any(-1.5...1.5), any(-3...(-1))), angle: any(-3...3), spin: any(-2...2),
                             scale: any(0.25...0.5), drag: 2, life: any(0.4...0.9)))
            }
        case .poured(let cell):
            puff(at: SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.8), spread: 0.35, size: 0.22, rise: -0.4, of: "sand")
        case .grappled(let cell): fling(debris, at: Self.face(of: cell, toward: player), count: 4, from: player, power: 2.6)
        case .sealBroken(let cells):
            for cell in cells {
                let middle = SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.5)
                fling(debris, at: middle, count: 4, from: player, power: 3)
                puff(at: middle, spread: 0.3, size: 0.4, rise: 0.4, of: debris.powder)
            }
        case .splashed(let speed): spray(at: player - SIMD2(0, 0.55), power: min(Float(speed) * 0.6, 7), count: 6 + Int(min(speed, 14)))
            // A crown of water, and a ring that runs out from it.
            let strong = min(Float(speed) / 12, 1)
            add(Particle(part: "splash", place: player - SIMD2(0, 0.55), speed: .zero, angle: 0, spin: 0, scale: 0.7 + 0.7 * strong, life: 0.4, pictures: 4))
            add(Particle(part: "splash_ring", place: player - SIMD2(0, 0.55), speed: .zero, angle: 0, spin: 0, scale: 0.6, swell: 1.6, life: 0.8))
        case .surfaced: spray(at: player - SIMD2(0, 0.55), power: 2.6, count: 5)
        case .swam: spray(at: player - SIMD2(0, 0.3), power: 1.2, count: 3)
        case .exploded(let cell):
            let middle = SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.5)
            bursts.append(.blast(at: middle))
            for _ in 0..<6 { puff(at: middle, spread: 1.1, size: 0.7, rise: 0.7) }
            sparks(at: middle, count: 26, speed: 9)
        case .stomped(let cell):
            bursts.append(.dust(at: SIMD2(Float(cell.x) + 0.5, Float(cell.y))))
            for side: Float in [-1.4, -0.7, 0.7, 1.4] {
                puff(at: SIMD2(Float(cell.x) + 0.5 + side, Float(cell.y)), spread: 0.2, size: 0.6, rise: 0.5, drift: side * 1.6)
            }
        case .launched: sparks(at: player - SIMD2(0, 0.2), count: 10, speed: 4)
        case .rose: sparks(at: player - SIMD2(0, 0.5), count: 16, speed: 5)
        case .healed: sparks(at: player - SIMD2(0, 0.6), count: 6, speed: 2)
        case .turned(let cell): sparks(at: SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.5), count: 5, speed: 2.4)
        case .rang(let cell, _, let isHers): if isHers { sparks(at: SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.9), count: 7, speed: 2.6) }
        case .sungBack(let cell, _):
            mended(at: SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.5), half: SIMD2(0.9, 0.8))
            guard let song = SidePlace.at(row: cell.y)?.songs.first(where: { $0.stone == cell }) else { break }
            for board in song.floor { puff(at: SIMD2(Float(board.x) + 0.5, Float(board.y) + 0.5), spread: 0.35, size: 0.6, rise: 0.4) }
        case .bloomed(let cell, let left):
            let middle = SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.5)
            mended(at: middle - SIMD2(0, left == 0 ? 2.2 : 0), half: left == 0 ? SIMD2(3, 2.4) : SIMD2(1.1, 0.7))
            // The way that its roots push open.
            guard let place = SidePlace.at(row: cell.y), let seed = place.seeds.firstIndex(of: cell) else { break }
            for stone in place.hatch(of: seed) {
                let crack = SIMD2(Float(stone.x) + 0.5, Float(stone.y) + 0.5)
                fling(debris, at: crack, count: 6, from: nil, power: 3)
                puff(at: crack, spread: 0.35, size: 0.5, rise: 0.4, of: debris.powder)
            }
        case .steamLift: puff(at: player, spread: 0.2, size: 0.45, rise: 1.5)
        case .collected(let ore):
            add(Particle(part: Self.piece(ore), place: player + SIMD2(any(-0.5...0.5), -0.9), speed: SIMD2(any(-1.5...1.5), -3),
                         angle: 0, spin: any(-3...3), scale: 0.6, swell: -0.6, life: 0.55, isDrawnIn: true))
        default: break
        }
    }

    mutating func footfall(at place: SIMD2<Float>) { puff(at: place, spread: 0.04, size: 0.10, rise: 0.12) }

    /// Bright bits that fly out to every side and fall.
    private mutating func sparks(at middle: SIMD2<Float>, count: Int, speed: Float) {
        for _ in 0..<count {
            let way = any(0...(2 * .pi)), fast = speed * any(0.4...1)
            add(Particle(part: "glint", place: middle, speed: SIMD2(cos(way), sin(way)) * fast, angle: any(-3...3), spin: any(-3...3),
                         scale: any(0.3...0.75), gravity: 7, drag: 3, life: any(0.35...0.9)))
        }
    }

    /// Dust from the work, and gold that rises like sparks.
    mutating func mended(at middle: SIMD2<Float>, half: SIMD2<Float>) {
        for _ in 0..<(half.x > 1 ? 9 : 2) {
            puff(at: middle + SIMD2(any(-half.x...half.x), half.y - 0.1), spread: 0.1, size: 0.6, rise: 0.5)
        }
        for _ in 0..<(half.x > 1 ? 22 : 4) {
            add(Particle(part: any(0...1) < 0.7 ? "glint" : "piece_gold", place: middle + SIMD2(any(-half.x...half.x), any(-half.y...half.y)),
                         speed: SIMD2(any(-0.5...0.5), any(-2.2...(-0.6))), angle: any(-3...3), spin: any(-2...2), scale: any(0.25...0.6),
                         drag: 0.8, life: any(0.9...2.2)))
        }
    }

    static func piece(_ ore: Ore) -> String {
        switch ore {
        case .copper: "piece_copper"
        case .silver: "piece_silver"
        case .amethyst: "piece_amethyst"
        case .gold: "piece_gold"
        case .opal: "piece_opal"
        case .pearl: "piece_pearl"
        }
    }

    private static func face(of cell: Cell, toward player: SIMD2<Float>) -> SIMD2<Float> {
        let middle = SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.5), eye = player - SIMD2(0, 0.45)
        let gap = eye - middle
        return middle + (abs(gap.x) > abs(gap.y) ? SIMD2(gap.x > 0 ? 0.5 : -0.5, 0) : SIMD2(0, gap.y > 0 ? 0.5 : -0.5))
    }

    /// The pale arc that a tool leaves.
    private mutating func swing(toward place: SIMD2<Float>, from player: SIMD2<Float>) {
        let hand = player - SIMD2(0, 0.5), gap = place - hand
        add(Particle(part: "swing_\(Int.random(in: 1...3, using: &random))", place: hand, speed: .zero, angle: atan2(gap.y, gap.x), spin: 0, scale: 0.55, life: 0.13))
    }

    /// Cut strokes round the point of the tool, for a moment.
    private mutating func burst(at place: SIMD2<Float>, isGold: Bool) {
        add(Particle(part: isGold ? "hit_gold" : "hit_\(Int.random(in: 1...3, using: &random))", place: place, speed: .zero, angle: any(-3...3), spin: 0,
                     scale: 0.4, swell: 1, life: 0.1))
    }

    /// Pieces of the ground itself, each kind with its own weight.
    private mutating func fling(_ debris: Debris, at place: SIMD2<Float>, count: Int, from player: SIMD2<Float>?, power: Float) {
        let away = player.map { $0.x - place.x } ?? 0, power = power * debris.jump
        for index in 0..<count {
            let angle = any(-2.8...(-0.35))
            var speed = SIMD2(cos(angle), sin(angle)) * any(power * 0.4...power)
            if abs(away) > 0.3 { speed.x += away > 0 ? power * 0.25 : -power * 0.25 }
            add(Particle(part: "bits_\(debris.bits)_\(1 + index % 4)", place: place + SIMD2(any(-0.25...0.25), any(-0.25...0.25)),
                         speed: speed, angle: any(-3...3), spin: any(-7...7), scale: any(0.3...0.6), gravity: debris.fall, life: any(0.5...0.95)))
            guard any(0...1) < debris.sparkle * 0.6 else { continue }
            add(Particle(part: "sparkle_\(1 + index % 4)", place: place + SIMD2(any(-0.4...0.4), any(-0.4...0.4)), speed: SIMD2(any(-0.4...0.4), any(-1.2...(-0.2))),
                         angle: any(-1...1), spin: any(-1...1), scale: any(0.25...0.5), drag: 1, life: any(0.5...1.1)))
        }
    }

    /// Drops thrown up from the water.
    private mutating func spray(at place: SIMD2<Float>, power: Float, count: Int) {
        for index in 0..<count {
            let angle = any(-2.5...(-0.65))
            add(Particle(part: "splash_drop_\(1 + index % 3)", place: place + SIMD2(any(-0.25...0.25), 0), speed: SIMD2(cos(angle), sin(angle)) * any(power * 0.4...power),
                         angle: any(-3...3), spin: any(-5...5), scale: any(0.35...0.8), gravity: 15, life: any(0.4...0.8)))
        }
    }

    private mutating func puff(at place: SIMD2<Float>, spread: Float, size: Float, rise: Float, drift: Float = 0, of powder: String? = nil) {
        let part = powder.map { "powder_\($0)_\(Int.random(in: 1...2, using: &random))" } ?? "puff_\(Int.random(in: 1...3, using: &random))"
        add(Particle(part: part,
                     place: place + SIMD2(any(-spread...spread), any(-spread...spread)), speed: SIMD2(drift + any(-0.3...0.3), -rise),
                     angle: any(-0.6...0.6), spin: any(-0.8...0.8), scale: size * any(0.7...1), swell: 0.8, drag: 2.5, life: any(0.5...0.9)))
    }

    private mutating func add(_ particle: Particle) {
        if particles.count >= Self.most { particles.removeFirst() }
        particles.append(particle)
    }

    public mutating func update(elapsed: Float, world: World, player: SIMD2<Float>) {
        guard elapsed > 0 else { return }
        for index in bursts.indices { bursts[index].age += elapsed }
        bursts.removeAll { $0.now == nil }
        for index in particles.indices {
            var p = particles[index]
            p.age += elapsed
            if p.isDrawnIn {
                let pull = min(p.age / p.life, 1)
                p.place += p.speed * elapsed * (1 - pull) + (player - SIMD2(0, 0.5) - p.place) * min(1, elapsed * 14 * pull)
            } else {
                p.speed.y += p.gravity * elapsed
                p.speed *= max(0, 1 - p.drag * elapsed)
                let next = p.place + p.speed * elapsed
                if p.gravity > 0, p.age > 0.06, world.isSolid(Int(next.x.rounded(.down)), Int(next.y.rounded(.down))),
                   !world.isSolid(Int(p.place.x.rounded(.down)), Int(p.place.y.rounded(.down))) {
                    p.speed = SIMD2(p.speed.x * 0.5, -abs(p.speed.y) * 0.3)
                    p.spin *= 0.4
                } else {
                    p.place = next
                }
            }
            p.angle += p.spin * elapsed
            particles[index] = p
        }
        particles.removeAll { $0.age >= $0.life }
    }

    func add(to list: inout [PartInstance], _ sheet: PartSheet, _ view: View) {
        for p in particles where view.shows(p.place, within: 1) {
            let old = p.age / p.life
            guard let part = sheet.parts[p.pictures > 0 ? "\(p.part)_\(1 + min(Int(old * Float(p.pictures)), p.pictures - 1))" : p.part] else { continue }
            // They shrink away instead of fading, as cut paper would.
            let size = p.scale * (1 + p.swell * old) * min(1, (1 - old) * 3) * min(1, p.age * 18 + 0.3)
            list.append(PartInstance(part, sheet, at: p.place, scale: size, angle: p.angle))
        }
    }
}

extension PartInstance {
    public init(_ part: Part, _ sheet: PartSheet, at place: SIMD2<Float>, scale: Float, angle: Float = 0) {
        let (c, s) = (cos(angle) * scale, sin(angle) * scale)
        self.init(part, sheet, Pose(across: SIMD2(c, s), down: SIMD2(-s, c), origin: place))
    }
}

extension Effects {
    /// Blasts and dust, which are drawn at half size because their set is in memory everywhere.
    func addBursts(to picture: inout Scenery.Picture, _ sheet: PartSheet, _ view: View) {
        for burst in bursts where view.shows(burst.place, within: 3) {
            guard let now = burst.now, let part = sheet.parts["\(burst.part)_\(now.picture)"] else { continue }
            if burst.part == "blast" { picture.glows.append(Scenery.Glow(place: burst.place, radius: 4.5, strength: 1.2 * (1 - burst.age / burst.ends.last!))) }
            var instance = PartInstance(part, sheet, at: burst.place, scale: 2)
            instance.opacity = now.opacity
            picture.batch(.extras, inFront: true) { $0.append(instance) }
        }
    }
}
