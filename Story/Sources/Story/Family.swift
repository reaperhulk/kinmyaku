import Foundation
import GameCore
import Puppets
import Scenery

/// Everyone at the foot bath, under the painting of Fuji, with a stamp for each journey on the wall.
struct Family: Act {
    static let curtain = 0.5, stamps = 3.2, near = 8.5, waves = 13.0, rest = 17.0
    private static let middle: Float = 20.5, pool: Float = 1.5, closing = 1.6

    let sets: Set<SceneName> = [.common, .nursery, .stamps, .story]
    private(set) var end: Double?
    private var closed: Double?
    var skip: Double? { closed == nil ? Self.rest : nil }
    let cues: [(time: Double, cue: StoryCue)]

    private let sheets: [SceneName: PartSheet]
    private let map: GroundMap
    private var lead: Lead
    private var companion = Companion(facing: -1)
    private var elara: Hopper

    init(_ game: Game, _ sheets: [SceneName: PartSheet]) {
        self.sheets = sheets
        lead = Lead(game.player, x: Double(Self.middle) - 1.85, sits: true)
        companion.sits = true
        elara = Hopper(at: Double(Self.middle) - 2.42)
        cues = [(0, .music("music_family")), (Self.waves + 0.4, .play("found_finn"))]
            + Place.allCases.indices.map { (Self.stampTime($0), .play("menu_tap")) }

        // A tiled floor with a pool let into it.
        let (width, height) = (40, 12), rock = GroundMaterial.number("mosaic") + 1, wall = GroundMaterial.number("seawall")
        var texels = [SIMD4<UInt8>](repeating: SIMD4(rock, wall, 0, 0), count: width * height)
        for x in Int((Self.middle - Self.pool).rounded())..<Int((Self.middle + Self.pool).rounded()) {
            texels[x] = SIMD4(0, wall, 200, 0)
            texels[width + x] = SIMD4(0, wall, 255, 0)
        }
        map = GroundMap(width: width, height: height, texels: texels)
    }

    private static func stampTime(_ index: Int) -> Double { stamps + 0.36 * Double(index) }

    mutating func update(_ dt: Double, at time: Double) {
        func passes(_ moment: Double) -> Bool { time >= moment && time - dt < moment }
        let seat = Double(Self.middle) + 1.85
        if passes(Self.waves) { companion.wave() }
        if passes(Self.waves + 0.7) { lead.cheer() }
        // Later on they wave again now and then.
        if time > Self.rest, passes((time / 11).rounded(.down) * 11) { companion.wave() }
        lead.update(dt, x: Double(Self.middle) - 1.85, facing: 1)
        companion.update(dt, position: Vec2(seat, 0), friend: Vec2(seat - 2, 0))
        elara.update(dt, looksAt: SIMD2(Self.middle, 0))
    }

    mutating func close(at time: Double) {
        guard closed == nil else { return }
        closed = time
        end = time + Self.closing
    }

    func frame(at t: Double, _ screen: SIMD2<Float>) -> StoryFrame {
        // The stamps first, and then everyone. A tall screen has room for both at the end.
        let wide = Shot(Self.middle, -4.2, 8.0, 8.6, up: 0.2), near = Shot(Self.middle, -0.9, 5.4, 3.7, up: 0.36)
        let shot = Shot(Self.middle, -4.6, 7.0, 7).to(wide, ease(t, 0.6, 3.6)).to(near, ease(t, Self.near, Self.near + 4.5)).to(Shot(Self.middle, -0.9, 5.2, 3.4, up: 0.36), ease(t, Self.rest, Self.rest + 40))
        let (view, tile) = shot.camera(screen)
        var picture = Scenery.Picture()
        let story = sheets[.story]!, time = Float(t)
        picture.batch(.story) { list in
            func put(_ name: String, _ x: Float, _ y: Float, _ scale: Float = 1, phase: Float = 0) {
                guard story.parts[name] != nil else { return }
                Stage(story, [Placement(name, x: x, y: y, phase: phase, scale: scale)]).add(to: &list, view, time: time, breeze: nil)
            }
            func row(_ name: String, _ y: Float, _ width: Float, _ scale: Float) {
                var x = ((view.camera.x - view.reach.x) / width).rounded(.down) * width
                while x < view.camera.x + view.reach.x { put(name, x, y, scale); x += width }
            }
            row("bath_planks", -12, 4.5, 1.5)
            row("bath_planks", 0, 4.5, 1.5)
            row("bath_beam", -9.6, 4.5, 1.5)
            row("bath_beam", -12.6, 4.5, 1.5)
            row("bath_beam", -5.62, 3, 1)
            put("bath_mural", Self.middle, -1.25)
            for (i, x) in [Float(-3.55), 3.55, -9.5, 9.5].enumerated() { put("bath_lantern", Self.middle + x, -5.6, 1, phase: Float(i) * 0.31) }
            for i in 0..<15 { put("plaque", Self.plaque(i).x, Self.plaque(i).y, 0.86, phase: roll(i)) }
        }
        if let ink = sheets[.stamps] {
            picture.batch(.stamps) { list in
                for (i, place) in Place.allCases.enumerated() {
                    let age = Float(t - Self.stampTime(i))
                    guard age > 0, let part = ink.parts["stamp_\(place.partName)"] else { continue }
                    let press = 1 + 0.9 * max(0, 1 - age * 7)
                    var stamp = PartInstance(part, ink, at: Self.plaque(i) + SIMD2(0, 0.5), scale: 0.165 * press, angle: (roll(i, 5) - 0.5) * 0.3)
                    stamp.opacity = min(1, age * 9)
                    list.append(stamp)
                }
            }
        }
        picture.batch(.story) { list in
            func put(_ name: String, _ x: Float, flip: Bool = false) {
                guard let part = story.parts[name] else { return }
                var instance = PartInstance(part, story, at: SIMD2(x, 0), scale: 1)
                if flip { instance.axes.x = -1 }
                list.append(instance)
            }
            put("bath_things", Self.middle + 3.35)
            for i in 0..<9 { put("bath_deck", Self.middle - Self.pool - 1.5 - Float(i + 1) * 2); put("bath_deck", Self.middle + Self.pool + 1.5 + Float(i) * 2) }
            put("bath_rim", Self.middle - Self.pool + 0.1)
            put("bath_rim", Self.middle + Self.pool - 0.1, flip: true)
        }
        picture.batch(.nursery) { list in
            guard let boat = sheets[.nursery]?.parts["toy_boat"] else { return }
            let sway = sin(time * 1.3)
            list.append(PartInstance(boat, sheets[.nursery]!, at: SIMD2(Self.middle + 0.35 * sin(time * 0.23), 0.33 + 0.03 * sway), scale: 0.62, angle: 0.06 * sin(time * 1.7)))
        }
        picture.batch(.common, inFront: true) { list in
            // Steam comes off the water in slow curls.
            for i in 0..<16 {
                let life: Float = 5 + 2 * roll(i, 1), age = (time + roll(i, 2) * 40).truncatingRemainder(dividingBy: life) / life
                guard let part = sheets[.common]?.parts["puff_\(1 + i % 3)"] else { continue }
                let x = Self.middle + (roll(i, 3) - 0.5) * 3 + 0.25 * sin(time * 0.6 + Float(i)) * age
                var puff = PartInstance(part, sheets[.common]!, at: SIMD2(x, 0.1 - 2.2 * age), scale: 0.25 + 0.5 * age, angle: 0.5 * sin(time * 0.3 + Float(i)))
                puff.opacity = 0.55 * min(1, age * 5) * (1 - age)
                list.append(puff)
            }
        }
        // The curtain in the doorway parts as we come in.
        let parted = ease(t, Self.curtain, 3.1)
        if parted < 1 {
            picture.batch(.story, inFront: true) { list in
                let size = max(view.reach.x / 3.05, 1), top = view.camera.y - view.reach.y - 0.1
                for (name, side) in [("noren_left", Float(-1)), ("noren_right", 1)] {
                    guard let part = story.parts[name] else { continue }
                    var cloth = PartInstance(part, story, at: SIMD2(view.camera.x + side * parted * view.reach.x * 2.3, top - parted * 1.2), scale: size * (1 + 0.5 * parted), angle: -side * 0.35 * parted)
                    cloth.bend = SIMD4(0.10, 1.4, 0.3, side * parted * 6)
                    cloth.waves = SIMD2(time / 3.1, time / 1.4)
                    list.append(cloth)
                }
            }
        }
        var frame = StoryFrame(view: view, tile: tile, map: map, lamps: [], scenery: picture, figures: [], time: t)
        var both = Cast.Figure()
        companion.draw(into: &both.mesh)
        if let cat = elara.figure(at: t) { frame.figures.append(cat) }
        frame.figures += [both, lead.figure]
        frame.lamps = [lead.lamp, Lamp(position: SIMD2(Self.middle, 0.3), radius: 5, strength: 0.75), Lamp(position: SIMD2(Self.middle - 4, 0.2), radius: 6, strength: 0.8),
                       Lamp(position: SIMD2(Self.middle + 4, 0.2), radius: 6, strength: 0.8)]
        frame.veil = max(1 - ease(t, 0, 0.5), closed.map { ease(t, $0, $0 + Self.closing) } ?? 0)
        return frame
    }

    /// Two rows above the painting.
    private static func plaque(_ index: Int) -> SIMD2<Float> {
        index < 8 ? SIMD2(middle + (Float(index) - 3.5) * 0.98, -7.35) : SIMD2(middle + (Float(index) - 11) * 0.98, -6.3)
    }
}
