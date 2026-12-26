import Foundation
import GameCore
import Puppets
import Scenery

/// She has struck the wall that somebody called from. It falls, and there is Finn at play in a lit room.
struct Nursery: Act {
    static let knocks = [0.7, 1.35], calls = 1.5, falls = 2.5, leaves = 6.2, length = 7.4

    let sets: Set<SceneName>
    let end: Double? = length, skip: Double? = leaves
    let cues: [(time: Double, cue: StoryCue)]

    private let backdrop: Backdrop
    private let closed: World
    private var finn: Finn
    private var lead: Lead
    private let floor: SIMD2<Float>, bursts: [Burst]

    init(_ game: Game, _ scenery: Scenery, _ sheets: [SceneName: PartSheet], carriesElara: Bool) {
        let cell = game.world.nursery ?? game.world.voice ?? Cell(33, 24)
        floor = SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 1)
        // Where she is has to be ready too.
        sets = scenery.sets(near: Float(game.player.position.y)).union([SceneName.common, .extras, .cedarRoots, .nursery, .story])
        cues = [(Self.knocks[0], .play("wall_cracks_1")), (Self.knocks[1], .play("wall_cracks_2")), (Self.calls, .play("finn_calls")),
                (Self.falls, .play("wall_falls")), (Self.falls + 0.6, .play("nursery_opened"))]
        backdrop = Backdrop(game, scenery, sheets, sets: sets)
        var closed = game.world
        for y in (cell.y - 3)...cell.y { for x in (cell.x - 3)...(cell.x + 3) { closed[x, y] = Tile(.clay) } }
        // But for the hole that she has just made, and wherever she is.
        let feet = game.player.position, body = Cell(Int(feet.x.rounded(.down)), Int((feet.y - Player.height / 2).rounded(.down)))
        for place in [body, Cell(min(max(body.x, cell.x - 3), cell.x + 3), min(max(body.y, cell.y - 3), cell.y))] { closed[place.x, place.y] = Tile(.air) }
        self.closed = closed
        finn = Finn(at: Vec2(Double(floor.x), Double(floor.y)))
        lead = Lead(game.player, x: game.player.position.x, y: game.player.position.y, facing: game.player.facing)
        lead.carriesElara = carriesElara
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
        let play = Shot.play(backdrop.game.player.position, screen)
        var shot = Shot(floor.x, floor.y - 1.9, 8.2, 6.4).to(Shot(floor.x + 0.1, floor.y - 1.1, 5.2, 3.6), ease(t, Self.falls + 0.6, 5))
        // The eye goes over from her to the wall and comes back in the end.
        shot = play.to(shot, ease(t, 0, 1) * (1 - ease(t, Self.leaves, Self.length - 0.1)))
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
        frame.figures.append(lead.figure)
        // Light finds its way through the rock before the wall goes.
        let light = isOpen ? 0.95 : 0.3 * ease(t, Self.knocks[0], Self.knocks[0] + 0.3) + 0.3 * ease(t, Self.knocks[1], Self.knocks[1] + 0.3)
        frame.lamps = Backdrop.lamps([lead.lamp, Lamp(position: floor - SIMD2(0, 1.8), radius: isOpen ? 7 : 4.6, strength: light)], frame.scenery, view)
        frame.card = StoryCard(title: "Obey!", lines: [])
        frame.cardStrength = ease(t, Self.calls, Self.calls + 0.12) * (1 - ease(t, Self.falls + 0.1, Self.falls + 0.5))
        if frame.cardStrength == 0 { frame.card = nil }
        return frame
    }
}
