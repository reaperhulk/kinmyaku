import Foundation
import GameCore
import Puppets
import Scenery

/// Far up in the first layer a wall falls, and there is Finn at play in a lit room.
struct Nursery: Act {
    static let knocks = [1.0, 1.75], falls = 2.5, leaves = 7.3, length = 7.8

    let sets: Set<SceneName>
    let end: Double? = length, skip: Double? = leaves
    let cues: [(time: Double, cue: StoryCue)]

    private let backdrop: Backdrop
    private let closed: World
    private var finn: Finn
    private var lead: Lead
    private let floor: SIMD2<Float>, bursts: [Burst]

    init(_ game: Game, _ scenery: Scenery, _ sheets: [SceneName: PartSheet]) {
        let cell = game.world.nursery ?? Cell(33, 24)
        floor = SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 1)
        // Where she is when it happens has to be ready too, for the way back.
        sets = scenery.sets(near: Float(game.player.position.y)).union([SceneName.common, .extras, .cedarRoots, .nursery, .story])
        cues = Self.knocks.map { ($0, .play("boulder_loosened")) } + [(Self.falls, .play("boulder_landed")), (Self.falls + 0.5, .play("spark_rises"))]
        backdrop = Backdrop(game, scenery, sheets, sets: sets)
        var closed = game.world
        for y in (cell.y - 3)...cell.y { for x in (cell.x - 3)...(cell.x + 3) { closed[x, y] = Tile(.clay) } }
        self.closed = closed
        finn = Finn(at: Vec2(Double(floor.x), Double(floor.y)))
        lead = Lead(game.player, x: game.player.position.x, y: game.player.position.y, facing: game.player.facing)
        lead.carriesElara = true
        let middle = floor - SIMD2(0, 2)
        bursts = [
            Burst(kind: .rubble, time: Self.knocks[0], middle: middle, half: SIMD2(1, 0.8), count: 10, power: 0.5),
            Burst(kind: .dust, time: Self.knocks[0], middle: middle, half: SIMD2(1, 0.8), count: 4, power: 0.5),
            Burst(kind: .rubble, time: Self.knocks[1], middle: middle, half: SIMD2(2, 1.2), count: 18, power: 0.7),
            Burst(kind: .dust, time: Self.knocks[1], middle: middle, half: SIMD2(2, 1.2), count: 7, power: 0.7),
            Burst(kind: .rubble, time: Self.falls, middle: middle, half: SIMD2(3.2, 1.7), count: 46, power: 1.1),
            Burst(kind: .dust, time: Self.falls, middle: middle, half: SIMD2(3.4, 1.9), count: 34, power: 1.1),
            Burst(kind: .gold, time: Self.falls, middle: middle, half: SIMD2(3, 1.7), count: 40, power: 1),
        ]
    }

    mutating func update(_ dt: Double, at time: Double) {
        // Nobody is near him yet.
        if time > 0.5 { finn.update(dt, miner: Vec2(Double(floor.x), Double(floor.y) + 100)) }
        let place = backdrop.game.player.position
        lead.update(dt, x: place.x, y: place.y)
    }

    mutating func close(at time: Double) {}
    func nextRow(at time: Double) -> Float? { Float(backdrop.game.player.position.y) }

    func frame(at t: Double, _ screen: SIMD2<Float>) -> StoryFrame {
        guard t < Self.leaves else { return home(t, screen) }
        var shot = Shot(floor.x, floor.y - 1.9, 8.6, 6.4).to(Shot(floor.x + 0.1, floor.y - 1.1, 4.0, 3.1), ease(t, Self.falls + 1, 6.4))
        for moment in Self.knocks + [Self.falls] where t >= moment {
            let force = Float(exp(-(t - moment) * 5)) * (moment == Self.falls ? 0.12 : 0.06)
            shot.middle += SIMD2(Float(sin(t * 61)), Float(sin(t * 47 + 1))) * force
        }
        let (view, tile) = shot.camera(screen)
        let isOpen = t >= Self.falls
        var backdrop = backdrop
        if !isOpen { backdrop.hide(.nursery) }
        var frame = StoryFrame(view: view, tile: tile, map: backdrop.map(view, t, of: isOpen ? nil : closed), lamps: [], scenery: backdrop.mountain(nil, view, t), figures: [], time: t)
        frame.scenery.batch(.common, inFront: true) { list in for burst in bursts { burst.add(to: &list, backdrop.common, at: t) } }
        if isOpen {
            var figure = Cast.Figure()
            finn.draw(into: &figure.mesh)
            frame.figures.append(figure)
        } else {
            frame.scenery.glows.removeAll { abs($0.place.x - floor.x) < 5 && abs($0.place.y - floor.y) < 6 }
        }
        // Light finds its way through the rock before the wall goes.
        let light = isOpen ? 0.95 : 0.35 + 0.3 * ease(t, Self.knocks[0], Self.knocks[0] + 0.3) + 0.2 * ease(t, Self.knocks[1], Self.knocks[1] + 0.3)
        frame.lamps = Backdrop.lamps([Lamp(position: floor - SIMD2(0, 1.8), radius: isOpen ? 7 : 4.6, strength: light)], frame.scenery, view)
        frame.veil = max(1 - ease(t, 0, 0.5), blink(t, at: Self.leaves, 0.35))
        return frame
    }

    /// Back to the game, as it was left.
    private func home(_ t: Double, _ screen: SIMD2<Float>) -> StoryFrame {
        let (view, tile) = Shot.play(backdrop.game.player.position, screen).camera(screen)
        var frame = StoryFrame(view: view, tile: tile, map: backdrop.map(view, t), lamps: [], scenery: backdrop.mountain(nil, view, t), figures: [lead.figure], time: t)
        frame.lamps = Backdrop.lamps([lead.lamp], frame.scenery, view)
        frame.veil = blink(t, at: Self.leaves, 0.35)
        return frame
    }
}
