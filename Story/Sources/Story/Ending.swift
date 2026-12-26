import Foundation
import GameCore
import Puppets
import Scenery

/// Gold fills the shrine, the great bowl is made whole, the village comes alight, and a scroll opens with the message.
struct Ending: Act {
    /// The shrine fills on the first big stroke of the music and the village lights up on its last chord.
    static let fills = 1.05, down = 2.4, alight = 12.3, unrolls = 16.2, open = 18.2
    static let shrine: Float = 10
    private static let closing = 3.4

    let sets: Set<SceneName> = [.common, .extras, .village, .shrine, .theSeam, .moreTheSeam, .backTheSeam, .story]
    private(set) var end: Double?
    private var closed: Double?
    var skip: Double? { closed == nil ? Self.open + 0.05 : nil }
    let cues: [(time: Double, cue: StoryCue)] = [
        (0, .play("finale")), (alight + 0.05, .play("firework_1")), (13.6, .play("firework_2")), (15.1, .play("firework_3")), (unrolls, .play("scroll_unrolls")),
        (17.9, .music("music_village_festival")),
    ]

    private var backdrop: Backdrop
    /// The same person in three places: by the shrine, in the hall, and home again.
    private var lead: Lead, watcher: Lead, back: Lead
    private var elara: Hopper?, cat: Hopper?
    private let home: Vec2

    init(_ game: Game, _ scenery: Scenery, _ sheets: [SceneName: PartSheet]) {
        backdrop = Backdrop(game, scenery, sheets, sets: sets)
        backdrop.scenery.startFinale()
        home = Vec2(game.player.position.x, 0)
        lead = Lead(game.player, x: Double(Self.shrine) + 1.55, facing: -1)
        watcher = Lead(game.player, x: Double(Finale.watcher.x), y: Double(Finale.watcher.y))
        back = Lead(game.player, x: home.x)
        if Layer.allCases.contains(where: { game.progress.finds.contains(.elara($0)) }) {
            elara = Hopper(at: home.x + (home.x > 36 ? -0.9 : 0.9))
            cat = Hopper(at: Double(Finale.cat.x), y: Double(Finale.cat.y))
        }
    }

    mutating func update(_ dt: Double, at time: Double) {
        func passes(_ moment: Double) -> Bool { time >= moment && time - dt < moment }
        if time < Finale.watched { backdrop.scenery.update(backdrop.game.world, player: Finale.watcher, speed: 0, elapsed: Float(dt)) }
        if passes(Self.fills) { lead.cheer() }
        if passes(Self.alight + 0.25) { back.cheer() }
        if time < Self.down + 0.5 { lead.update(dt, x: Double(Self.shrine) + 1.55, look: time < 0.8 ? 0.4 : -0.4, facing: -1) }
        if time > Self.down - 0.5, time < Self.alight { watcher.update(dt, x: Double(Finale.watcher.x), y: Double(Finale.watcher.y), look: time > 10.5 ? -1 : 0, facing: 1) }
        if time > Self.down - 0.5, time < Self.alight { cat?.update(dt, looksAt: Finale.watcher) }
        if time > Self.alight - 0.5 {
            back.update(dt, x: home.x, look: closed == nil && time > 13.6 ? -1 : 0)
            elara?.update(dt, looksAt: SIMD2(Float(home.x), 0))
        }
    }

    func nextRow(at time: Double) -> Float? { time < Self.down ? Finale.watcher.y : 0 }

    mutating func close(at time: Double) {
        guard closed == nil, time >= Self.open else { return }
        closed = time
        end = time + Self.closing
    }

    func frame(at t: Double, _ screen: SIMD2<Float>) -> StoryFrame {
        switch t {
        case ..<Self.down: shrine(t, screen)
        case ..<Self.alight: hall(t, screen)
        default: night(t, screen)
        }
    }

    private func shrine(_ t: Double, _ screen: SIMD2<Float>) -> StoryFrame {
        var shot = Shot(10.4, -1.5, 5.6, 4.6, up: 0.35).to(Shot(10.3, -1.3, 4.7, 4, up: 0.35), ease(t, 0, 2.2))
        shot.middle.y += 3 * Float(pow(max(0, t - 1.8) / 0.6, 2))
        let (view, tile) = shot.camera(screen)
        let filled = ease(t, Self.fills, Self.fills + 0.25)
        let picture = backdrop.village(view, t, night: 0.35) { $0 == .shrine && t < Self.fills ? .broken : .mended }
        var frame = StoryFrame(view: view, tile: tile, map: backdrop.map(view, t), lamps: [], scenery: picture, figures: [lead.figure], time: t)
        let middle = SIMD2(Self.shrine, -1.3)
        frame.scenery.batch(.common, inFront: true) { list in
            // Gold gathers from all round, and then bursts.
            if let glint = backdrop.common.parts["glint"], t < Self.fills {
                for i in 0..<26 {
                    let part = Float(min(max((t - 0.5 * Double(roll(i, 1))) / 0.6, 0), 1)), angle = roll(i, 2) * 2 * .pi
                    guard part > 0, part < 1 else { continue }
                    let far = SIMD2(cos(angle) * 2.6, sin(angle) * 1.9)
                    list.append(PartInstance(glint, backdrop.common, at: middle + far * (1 - part * part), scale: 0.3 + 0.3 * part, angle: part * 4))
                }
            }
            Burst(kind: .gold, time: Self.fills, middle: middle, half: SIMD2(1.3, 1.2), count: 60, power: 1.3).add(to: &list, backdrop.common, at: t)
            Burst(kind: .dust, time: Self.fills, middle: middle, half: SIMD2(1.4, 1.3), count: 8).add(to: &list, backdrop.common, at: t)
        }
        frame.lamps = Backdrop.lamps([lead.lamp, Lamp(position: SIMD2(Self.shrine, 0.6), radius: 5, strength: filled)], frame.scenery, view)
        frame.veil = max(1 - ease(t, 0, 0.4), blink(t, at: Self.down, 0.25))
        return frame
    }

    private func hall(_ t: Double, _ screen: SIMD2<Float>) -> StoryFrame {
        let (middle, across) = Finale.camera(Float(t))
        var shot = Shot(middle.x, middle.y, across, across * 0.78)
        // Near enough to see the gold run along each crack.
        shot = shot.to(Shot(20, Float(Layer.rows * 5) + 4.2, 6.6, 5.6), ease(t, 8.4, 9.8))
        // The eye goes up with the light.
        shot.middle.y -= 7 * Float(pow(max(0, t - 11.4) / 0.9, 2.4))
        let (view, tile) = shot.camera(screen)
        var frame = StoryFrame(view: view, tile: tile, map: backdrop.map(view, t), lamps: [], scenery: backdrop.mountain(nil, view, t), figures: [], time: t)
        if let cat = cat?.figure(at: t) { frame.figures.append(cat) }
        frame.figures.append(watcher.figure)
        frame.lamps = Backdrop.lamps([watcher.lamp, Lamp(position: Finale.heart, radius: 8, strength: 0.8)], frame.scenery, view)
        frame.veil = max(blink(t, at: Self.down, 0.25), ease(t, 11.75, Self.alight - 0.05))
        return frame
    }

    // MARK: The village alight

    private func night(_ t: Double, _ screen: SIMD2<Float>) -> StoryFrame {
        let after = closed.map { t - $0 } ?? 0
        let x = Float(home.x), leaving = ease(after, 0.7, Self.closing - 0.1)
        // From the shrine along the whole street to where she stands.
        let start = Shot(Self.shrine + (x > 14 ? 1.5 : 8), -3.7, 10.5, 9, up: 0.4), rest = Shot(x, -3.3, 8.6, 8, up: 0.4)
        let shot = start.to(rest, ease(t, Self.alight + 0.3, 16.6)).to(.play(home, screen), leaving)
        let (view, tile) = shot.camera(screen)
        let dark = 0.86 * (1 - leaving)
        let picture = backdrop.village(view, t, night: dark, behind: { picture in
            picture.batch(.story) { list in
                addFireworks(t, view, strength: 1 - leaving, to: &list)
                addLanterns(t, view, strength: 1 - leaving, to: &list)
            }
        }, state: { _ in .mended })
        var frame = StoryFrame(view: view, tile: tile, map: backdrop.map(view, t), lamps: [], scenery: picture, figures: [], time: t)
        if let cat = elara?.figure(at: t) { frame.figures.append(cat) }
        frame.figures.append(back.figure)
        frame.scenery.batch(.common, inFront: true) { list in
            for (repair, buildings) in backdrop.street.buildings where repair != .lanterns {
                for building in buildings {
                    Burst(kind: .gold, time: Self.alight + 0.05 * Double(building.middle.x.truncatingRemainder(dividingBy: 7)), middle: building.middle, half: building.half, count: 14)
                        .add(to: &list, backdrop.common, at: t)
                }
            }
        }
        frame.lamps = Backdrop.lamps([back.lamp], frame.scenery, view)
        frame.veil = 1 - ease(t, Self.alight, Self.alight + 0.9)

        let scroll = Scroll(screen)
        let unrolled = ease(t, Self.unrolls, Self.open) * (1 - ease(after, 0, 0.9))
        if unrolled > 0 {
            scroll.add(to: &frame.scenery, backdrop.story, view, tile, unrolled: unrolled)
            if unrolled == 1 { frame.message = scroll.words }
        }
        return frame
    }

    /// New ones go up for as long as the scroll is open.
    private func addFireworks(_ t: Double, _ view: View, strength: Float, to list: inout [PartInstance]) {
        let gap = 0.95, life = 2.3
        let since = t - Self.alight
        guard since > 0, strength > 0 else { return }
        // Three together on the chord, and then one after another.
        for i in max(0, Int((since - life) / gap))...Int(since / gap) + 3 {
            let start = i < 3 ? 0.05 + 0.12 * Double(i) : Double(i - 2) * gap + 0.3 * Double(roll(i, 9))
            let age = Float(since - start)
            guard age > -0.6, age < Float(life) else { continue }
            let side = i < 3 ? [Float(0.05), -0.62, 0.66][i] : (roll(i, 1) - 0.5) * 1.7
            let place = SIMD2(view.camera.x + side * min(view.reach.x, 8), mix(-5.2, max(-13, min(view.camera.y - view.reach.y + 2, -5.6)), roll(i, 2)))
            if age < 0 {
                // The shell on its way up.
                guard let part = backdrop.story.parts["spark"] else { continue }
                var shell = PartInstance(part, backdrop.story, at: place + SIMD2(0.2 * sin(age * 20), 9 * age * age), scale: 0.28)
                shell.opacity = strength
                list.append(shell)
                continue
            }
            guard let part = backdrop.story.parts["firework_\(i % 4 + 1)"] else { continue }
            var flower = PartInstance(part, backdrop.story, at: place + SIMD2(0, 0.25 * age * age), scale: (0.12 + 0.88 * (1 - exp(-4.5 * age))) * (0.85 + 0.45 * roll(i, 3)), angle: roll(i, 4) * 2)
            flower.opacity = strength * min(1, (Float(life) - age) / 1.1)
            flower.flags |= PartInstance.sky
            list.append(flower)
        }
    }

    private func addLanterns(_ t: Double, _ view: View, strength: Float, to list: inout [PartInstance]) {
        guard let part = backdrop.story.parts["sky_lantern"], strength > 0 else { return }
        for i in 0..<46 {
            let speed = 0.28 + 0.3 * roll(i, 1), rise: Float = 15
            let since = Float(t - Self.alight) + 4 * roll(i, 2) - 1.5
            guard since > 0 else { continue }
            let up = (since * speed + (i % 3 == 0 ? 5 * roll(i, 8) : 0)).truncatingRemainder(dividingBy: rise)
            // Farther ones are smaller and slide less with the eye.
            let near = 0.35 + 0.65 * roll(i, 3)
            let x = roll(i, 4) * 40 + (view.camera.x - 20) * (1 - near) + 0.4 * sin(Float(t) * 0.5 + Float(i))
            var lantern = PartInstance(part, backdrop.story, at: SIMD2(x, -0.8 - up), scale: 0.28 + 0.42 * near, angle: 0.07 * sin(Float(t) * 1.1 + Float(i) * 2))
            lantern.opacity = strength * min(1, up * 1.2) * min(1, (rise - up) * 0.5)
            list.append(lantern)
        }
    }
}

/// A hanging scroll in front of everything, sized for the screen and not for the world.
struct Scroll: Sendable {
    private let low, high: SIMD2<Float>
    /// Points for one tile of its drawing.
    private let scale: Float
    private static let width: Float = 5.5, roll: Float = 0.7, margin: Float = 0.36

    init(_ screen: SIMD2<Float>) {
        let wide = min(screen.x * 0.84, 460, (screen.y - 60) * 1.15)
        let tall = min(screen.y * 0.80, wide * 1.75)
        low = SIMD2((screen.x - wide) / 2, (screen.y - tall) / 2)
        high = low + SIMD2(wide, tall)
        scale = wide / (Self.width + 0.7)
    }

    /// Clear paper, in points.
    var words: (low: SIMD2<Float>, high: SIMD2<Float>) {
        let side = scale * (0.35 + Self.margin + 0.2)
        return (low + SIMD2(side, scale * (Self.roll + 0.35)), high - SIMD2(side, scale * (Self.roll + 0.85)))
    }

    func add(to picture: inout Scenery.Picture, _ sheet: PartSheet, _ view: View, _ tile: Float, unrolled: Float) {
        let size = scale / tile, middle = view.camera.x
        let top = view.camera.y - view.reach.y + low.y / tile, bottom = top + (high.y - low.y) / tile * unrolled
        let head = top + Self.roll * size, foot = max(head, bottom - Self.roll * size)
        picture.batch(.story, inFront: true) { list in
            func put(_ name: String, _ y: Float, tall: Float = 1, x: Float = 0) {
                guard let part = sheet.parts[name] else { return }
                var instance = PartInstance(part, sheet, at: SIMD2(middle + x, y), scale: size)
                instance.axes.w *= tall
                instance.opacity = min(1, unrolled * 12)
                list.append(instance)
            }
            put("scroll_paper", head, tall: max(0.01, (foot - head) / size + 0.02))
            put("scroll_head", top)
            put("scroll_foot", foot)
            if unrolled > 0.97 { put("scroll_paw", foot - 0.42 * size, x: (Self.width / 2 - 0.85) * size) }
            put("scroll_rod", top)
            put("scroll_rod", foot + 0.62 * size)
        }
    }
}
