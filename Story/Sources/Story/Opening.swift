import Foundation
import GameCore
import Puppets
import Scenery

/// A calm evening, the earthquake, the fall down the crack to the bowl, and Elara going after a spark of gold.
struct Opening: Act {
    static let shock = 6.2, fall = 9.0, hall = 13.0, breaks = 14.0, back = 16.0, dive = 19.0, length = 24.0
    /// Where the street opens, under the red gate, and where Elara sits, before the shrine. The mine is made from the crack, once its `boards` are laid.
    static let boards = 21.75
    static let crack: Float = 12, porch = 10.4
    private static let layerTime = (hall - fall) / 5

    let sets: Set<SceneName> = [.common, .extras, .village, .theSeam, .moreTheSeam, .backTheSeam, .story]
    let end: Double? = length, skip: Double? = length - 0.05
    let cues: [(time: Double, cue: StoryCue)] = [
        (0, .music("music_opening")), (shock, .play("quake")), (7, .play("lantern_out")),
        (breaks, .play("bowl_breaks")), (16.2, .play("spark_rises")), (17.3, .play("jumped_1")), (18.2, .play("jumped_2")), (dive, .play("jumped_3")),
    ]

    private var backdrop: Backdrop
    private var lead: Lead
    private var elara: Hopper
    private let shaft: Game
    /// The mountain before anybody dug a way down.
    private let untouched: World
    private let shaftX: [Float]
    private let bursts: [Burst]
    private let breaking: [Repair: Double]
    private let home: Double

    init(_ game: Game, _ scenery: Scenery, _ sheets: [SceneName: PartSheet]) {
        backdrop = Backdrop(game, scenery, sheets, sets: sets)
        home = game.player.position.x
        lead = Lead(game.player, x: 9.45)
        let porch = Float(Self.porch)
        elara = Hopper(at: Self.porch, hops: [
            .init(start: 17.3, length: 0.42, from: SIMD2(porch, 0), to: SIMD2(porch + 0.35, 0), height: 0.5),
            .init(start: 18.2, length: 0.45, from: SIMD2(porch + 0.35, 0), to: SIMD2(porch + 0.95, 0), height: 0.45),
            .init(start: Self.dive, length: 0.55, from: SIMD2(porch + 0.95, 0), to: SIMD2(Self.crack, 1.0), height: 0.75, leaves: true),
        ])

        // The crack goes all the way down, a little from side to side.
        var untouched = game.world
        for x in World.mouth { untouched[x, 0] = Tile(.soil) }
        self.untouched = untouched
        var world = game.world, line: [Float] = []
        let bottom = Layer.rows * Layer.allCases.count
        for y in 0..<bottom {
            let deep = Float(y) / Float(bottom)
            let x = mix(Self.crack, 20.5, deep) + sin(Float(y) * 0.21) * 1.7 * min(1, Float(y) / 12) + sin(Float(y) * 0.087 + 2) * 1.4 * min(1, Float(y) / 12)
            line.append(x)
            for column in Int(min(x, line.dropLast().last ?? x) - 0.1)...Int(max(x, line.dropLast().last ?? x) + 0.1) { world[column, y] = Tile(.air) }
        }
        shaftX = line
        shaft = Game(world: world)

        var breaking: [Repair: Double] = [:], bursts: [Burst] = []
        for (repair, buildings) in backdrop.street.buildings {
            let near = buildings.map { abs($0.middle.x - Self.crack) }.min() ?? 0, delay = Double(min(near, 14))
            breaking[repair] = repair == .lanterns ? 7.0 : Self.shock + 0.15 + 0.17 * delay
            for building in buildings {
                let isSmall = building.half.x < 0.6
                bursts.append(Burst(kind: .dust, time: breaking[repair]!, middle: building.middle, half: building.half, count: isSmall ? 3 : 12))
                bursts.append(Burst(kind: .rubble, time: breaking[repair]!, middle: building.middle, half: building.half, count: isSmall ? 3 : 16))
            }
        }
        let mouth = SIMD2(Self.crack, 0)
        bursts += [
            Burst(kind: .rubble, time: Self.shock, middle: mouth, half: SIMD2(0.4, 0.1), count: 26, power: 1.2),
            Burst(kind: .dust, time: Self.shock, middle: mouth, half: SIMD2(0.6, 0.1), count: 12, power: 1.6),
            Burst(kind: .dust, time: Self.dive + 0.5, middle: mouth, half: SIMD2(0.3, 0.1), count: 4, power: 0.6),
            Burst(kind: .gold, time: Self.dive + 0.55, middle: mouth, half: SIMD2(0.3, 0.1), count: 10),
            Burst(kind: .dust, time: Self.boards, middle: mouth, half: SIMD2(0.6, 0.1), count: 9, power: 0.8),
        ]
        (self.breaking, self.bursts) = (breaking, bursts)
    }

    mutating func update(_ dt: Double, at time: Double) {
        var events: [Event] = []
        func passes(_ moment: Double) -> Bool { time >= moment && time - dt < moment }
        for (moment, force) in [(Self.shock, 9.0), (6.9, 5), (7.7, 6), (8.4, 4)] where passes(moment) { events.append(.landed(speed: force)) }
        if passes(21.35) { lead.cheer() }
        let run = Double(ease(time, 19.3, 20.25))
        let look = time > Self.shock + 0.6 && time < Self.fall ? 0.5 : time > 20.2 && time < 21.3 ? 1 : 0
        lead.update(dt, x: 9.45 + (home - 9.45) * run, look: look, facing: 1, events: events)
        elara.update(dt, looksAt: time < Self.back ? SIMD2(Float(9.45), 0) : Self.spark(time) ?? SIMD2(Self.crack, 0))
    }

    mutating func close(at time: Double) {}

    /// The spark's way out of the crack, past Elara's nose and home again.
    static func spark(_ t: Double) -> SIMD2<Float>? {
        let way: [(Double, SIMD2<Float>)] = [
            (15.9, SIMD2(crack, 1.2)), (16.5, SIMD2(crack, 0.1)), (17.0, SIMD2(11.45, -0.95)), (17.45, SIMD2(10.9, -0.80)), (17.75, SIMD2(11.2, -1.15)),
            (18.3, SIMD2(11.75, -0.70)), (18.7, SIMD2(12.1, -0.85)), (19.0, SIMD2(12.1, -0.35)), (19.35, SIMD2(crack, 1.4)), (19.6, SIMD2(crack, 2.6)),
        ]
        guard t > way[0].0, t < way[way.count - 1].0, let next = way.firstIndex(where: { $0.0 > t }) else { return nil }
        let (a, b) = (way[max(next - 2, 0)].1, way[next - 1].1), (c, d) = (way[next].1, way[min(next + 1, way.count - 1)].1)
        let u = Float((t - way[next - 1].0) / (way[next].0 - way[next - 1].0))
        let bend = (a * 2 - b * 5 + c * 4 - d) * u * u, twist = (b * 3 - a - c * 3 + d) * u * u * u
        return (b * 2 + (c - a) * u + bend + twist) * 0.5
    }

    private func shake(_ t: Double) -> SIMD2<Float> {
        let first = 0.018 * ease(t, 5, 5.3) * (1 - ease(t, 5.7, 6.1))
        let main = t < Self.shock ? 0 : 0.13 * Float(exp(-(t - Self.shock) * 0.75)), last = t < Self.breaks ? 0 : 0.07 * Float(exp(-(t - Self.breaks) * 3))
        let force = Double(first + main + last)
        return SIMD2(Float(force * (sin(t * 47) + 0.6 * sin(t * 71 + 1))), Float(force * 0.7 * (sin(t * 53 + 2) + 0.6 * sin(t * 83))))
    }

    func frame(at t: Double, _ screen: SIMD2<Float>) -> StoryFrame {
        switch t {
        case ..<Self.fall: street(t, screen)
        case ..<Self.hall: falling(t, screen)
        case ..<Self.back: bowl(t, screen)
        default: street(t, screen)
        }
    }

    // MARK: The street

    private func street(_ t: Double, _ screen: SIMD2<Float>) -> StoryFrame {
        var shot: Shot
        if t < Self.back {
            shot = Shot(11.45, -2.8, 9, 7.4, up: 0.4).to(Shot(10.85, -1.4, 5.2, 4.2, up: 0.4), ease(t, 0.4, 4.6)).to(Shot(11.75, -2.4, 9, 7, up: 0.4), ease(t, 5.9, 7.2))
            shot.middle.y += 2.4 * ease(t, 8.3, 9.2)
        } else {
            shot = Shot(11.15, -0.9, 5.0, 4.2, up: 0.3).to(Shot(11.15, -0.9, 4.2, 3.7, up: 0.3), ease(t, 16, 18.6)).to(Shot(11.35, -0.8, 5.6, 4.6, up: 0.15), ease(t, 19.1, 20.6))
                .to(.play(backdrop.game.player.position, screen), ease(t, Self.boards, 23.7))
        }
        shot.middle += shake(t)
        let (view, tile) = shot.camera(screen)
        let open = ease(t, Self.shock, Self.shock + 0.5) * (t < Self.boards ? 1 : 0)
        let place = SIMD2(Self.crack, 0.02)
        let picture = backdrop.village(view, t, hasMine: t >= Self.boards, between: { picture in
            guard open > 0 else { return }
            picture.batch(.story) { list in
                for (name, strength) in [("quake_gap", Float(1)), ("quake_gap_light", 0.75 + 0.25 * Float(sin(t * 3.1)))] {
                    guard let part = backdrop.story.parts[name] else { continue }
                    var instance = PartInstance(part, backdrop.story, at: place, scale: 0.9)
                    instance.axes *= SIMD4(0.4 + 0.6 * open, 1, 1, open)
                    instance.opacity = strength * min(1, open * 3)
                    list.append(instance)
                }
            }
        }, state: { t < Self.shock ? .whole : t < (breaking[$0] ?? 0) ? .whole : .broken })
        var frame = StoryFrame(view: view, tile: tile, map: backdrop.map(view, t, of: t < Self.boards ? untouched : nil), lamps: [], scenery: picture, figures: [], time: t)
        var lamps = [lead.lamp]
        if open > 0 { lamps.append(Lamp(position: place + SIMD2(0, 1.1), radius: 4.5, strength: 0.8 * open)) }
        frame.scenery.batch(.common, inFront: true) { list in for burst in bursts { burst.add(to: &list, backdrop.common, at: t) } }
        if let spark = Self.spark(t) {
            add(spark, t, to: &frame.scenery)
            lamps.append(Lamp(position: spark, radius: 3, strength: 0.9))
        }
        addBirds(t, to: &frame.scenery)
        if let cat = elara.figure(at: t) { frame.figures.append(cat) }
        frame.figures.append(lead.figure)
        frame.lamps = Backdrop.lamps(lamps, frame.scenery, view)
        frame.veil = max(1 - ease(t, 0.1, 1.3), blink(t, at: Self.fall, 0.16), blink(t, at: Self.back, 0.3), blink(t, at: Self.boards, 0.35))
        return frame
    }

    private func add(_ spark: SIMD2<Float>, _ t: Double, to picture: inout Scenery.Picture) {
        picture.batch(.common, inFront: true) { list in
            guard let glint = backdrop.common.parts["glint"] else { return }
            for i in 1..<9 {
                guard let place = Self.spark(t - Double(i) * 0.05) else { continue }
                list.append(PartInstance(glint, backdrop.common, at: place + SIMD2(0, 0.02 * Float(i)), scale: 0.42 * (1 - Float(i) / 9), angle: Float(i)))
            }
        }
        picture.batch(.story, inFront: true) { list in
            guard let part = backdrop.story.parts["spark"] else { return }
            list.append(PartInstance(part, backdrop.story, at: spark, scale: 0.5 + 0.07 * Float(sin(t * 9)), angle: Float(t) * 0.7))
        }
    }

    /// Sparrows on the roof know first.
    private func addBirds(_ t: Double, to picture: inout Scenery.Picture) {
        let sheet = backdrop.villageSheet
        guard t < 9, let part = sheet.parts["sparrow"] else { return }
        let perches: [SIMD2<Float>] = [SIMD2(11.3, -2.8), SIMD2(11.7, -2.76), SIMD2(12.9, -2.82), SIMD2(9.85, -2.4), SIMD2(13.1, -2.86)]
        picture.batch(.village, inFront: true) { list in
            for (i, perch) in perches.enumerated() {
                let age = Float(max(0, t - 5.15 - Double(roll(i, 3)) * 0.35)), side: Float = i % 2 == 0 ? -1 : 1
                let place = perch + SIMD2(side * (1.6 * age + 0.6 * age * age), -(2.4 * age + 0.5 * age * age))
                let flap = age > 0 ? sin(Float(t) * 38 + Float(i)) : 0
                var bird = PartInstance(part, sheet, at: place, scale: 0.55, angle: age > 0 ? side * 0.3 + 0.25 * flap : 0)
                if side < 0 { bird.axes.x *= -1; bird.axes.y *= -1 }
                if age > 0 { bird.axes.z *= 0.8 + 0.3 * flap; bird.axes.w *= 0.8 + 0.3 * flap }
                list.append(bird)
            }
        }
    }

    // MARK: Underground

    /// The first row that is seen of each layer.
    private static func glimpse(_ index: Int) -> Float { Float(index * Layer.rows + [4, 20, 22, 20, 22][index]) }

    func nextRow(at time: Double) -> Float? {
        switch time {
        case ..<Self.fall: return Self.glimpse(0)
        case ..<Self.hall:
            let index = min(Int((time - Self.fall) / Self.layerTime), 4)
            return index < 4 ? Self.glimpse(index + 1) : Float(Layer.rows * 5) + 4.1
        default: return 0
        }
    }

    /// One glimpse of each layer, faster and faster.
    private func falling(_ t: Double, _ screen: SIMD2<Float>) -> StoryFrame {
        let index = min(Int((t - Self.fall) / Self.layerTime), 4), part = (t - Self.fall) / Self.layerTime - Double(index)
        let y = Self.glimpse(index) + Float(part) * (11 + Float(index))
        func middle(_ y: Float) -> Float {
            let row = min(max(y, 0), Float(shaftX.count - 2)), i = Int(row)
            return mix(shaftX[i], shaftX[i + 1], row - Float(i)) + 0.5
        }
        // The eye follows the crack softly.
        let x = (-4...4).reduce(Float(0)) { $0 + middle(y + Float($1) * 0.8) } / 9
        let (view, tile) = Shot(x, y, 7.6, 7).camera(screen)
        var frame = StoryFrame(view: view, tile: tile, map: backdrop.map(view, t, of: shaft.world), lamps: [], scenery: backdrop.mountain(shaft, view, t), figures: [], time: t)
        var lamps: [Lamp] = []
        for step in stride(from: Float(-6), through: 6, by: 3) {
            let row = ((y + step) / 3).rounded() * 3
            lamps.append(Lamp(position: SIMD2(middle(row), row), radius: 5.5, strength: 1 - 0.1 * abs(row - y)))
        }
        frame.scenery.batch(.common, inFront: true) { list in
            // Stones and gold that fall a little slower or faster than the eye.
            for i in 0..<34 {
                let speed = 0.75 + 0.6 * roll(i, 5), span: Float = 18
                var row = roll(i, 1) * span + (speed - 1) * 16 * Float(t - Self.fall)
                row -= (row / span).rounded(.down) * span
                let place = SIMD2(middle(y - 9 + row) + (roll(i, 2) - 0.5) * 0.9, y - 9 + row)
                let name = i % 3 == 0 ? "chip_\(1 + i % 4)" : i % 7 == 0 ? "piece_gold" : "glint"
                guard let shape = backdrop.common.parts[name] else { continue }
                list.append(PartInstance(shape, backdrop.common, at: place, scale: 0.3 + 0.35 * roll(i, 4), angle: Float(t) * (roll(i, 6) - 0.5) * 9))
            }
        }
        frame.lamps = lamps
        frame.veil = max(blink(t, at: Self.fall, 0.16), 0.85 * blink(part, at: 0, 0.14), 0.85 * blink(part, at: 1, 0.14))
        return frame
    }

    /// The great bowl stands whole for a breath, and then the last shock reaches it.
    private func bowl(_ t: Double, _ screen: SIMD2<Float>) -> StoryFrame {
        var shot = Shot(20, Float(Layer.rows * 5) + 4.1, 9.4, 7).to(Shot(20, Float(Layer.rows * 5) + 4.0, 7.6, 6), ease(t, 13, 14.2))
        // At the end the eye leaves with the spark, upward.
        shot.middle.y -= 5 * Float(pow(max(0, t - 15.1) / 0.9, 2.2))
        shot.middle += shake(t)
        let (view, tile) = shot.camera(screen)
        var backdrop = backdrop
        let broken = 1 - Float(pow(1 - min(max((t - Self.breaks) / 0.9, 0), 1), 3))
        backdrop.scenery.showFinale(at: t < Self.breaks ? Finale.joined + 0.01 : mix(Finale.joined - 0.01, 0, broken))
        var frame = StoryFrame(view: view, tile: tile, map: backdrop.map(view, t), lamps: [], scenery: backdrop.mountain(nil, view, t), figures: [], time: t)
        let heart = SIMD2<Float>(20.3, Float(Layer.rows * 5) + 4.7)
        frame.scenery.batch(.common, inFront: true) { list in
            Burst(kind: .gold, time: Self.breaks, middle: heart, half: SIMD2(1.8, 1.1), count: 60, power: 1.6).add(to: &list, backdrop.common, at: t)
            Burst(kind: .rubble, time: Self.breaks, middle: heart, half: SIMD2(1.4, 1), count: 18, power: 0.8).add(to: &list, backdrop.common, at: t)
            Burst(kind: .dust, time: Self.breaks, middle: heart + SIMD2(0, 2), half: SIMD2(2.6, 0.4), count: 10, power: 1.4).add(to: &list, backdrop.common, at: t)
        }
        var lamps: [Lamp] = [Lamp(position: heart, radius: 7, strength: t < Self.breaks ? 0.9 : 0.9 - 0.45 * broken + Float(exp(-(t - Self.breaks) * 5)) * 0.4)]
        if t > 14.5 {
            // One spark is left over, and it wants to go up.
            let age = t - 14.5, rise = Float(age * 0.5 + 1.9 * pow(age, 3))
            let place = heart + SIMD2(0.35 * Float(sin(age * 5)), -0.4 - rise)
            frame.scenery.batch(.story, inFront: true) { list in
                guard let part = backdrop.story.parts["spark"] else { return }
                list.append(PartInstance(part, backdrop.story, at: place, scale: 0.7 * Float(min(1, age * 3)), angle: Float(t)))
            }
            lamps.append(Lamp(position: place, radius: 4, strength: 0.95))
        }
        frame.lamps = Backdrop.lamps(lamps, frame.scenery, view)
        frame.veil = max(0.85 * blink(t, at: Self.hall, 0.12), blink(t, at: Self.back, 0.3))
        return frame
    }
}
