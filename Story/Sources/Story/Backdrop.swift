import GameCore
import Puppets
import Scenery

extension Scenery.Picture {
    /// Adds what is behind the figures, or in front of them, from another picture.
    mutating func add(_ other: Scenery.Picture, inFront: Bool, where isWanted: (SceneName) -> Bool = { _ in true }) {
        for part in other.batches where part.inFront == inFront && isWanted(part.set) {
            batch(part.set, inFront: inFront) { $0 += other.instances[part.range] }
        }
    }
}

/// The game's own mountain, drawn for a scene.
struct Backdrop: Sendable {
    let game: Game
    var scenery: Scenery
    /// Sets of parts that the scene has loaded. The rest is left out.
    private(set) var sets: Set<SceneName>
    let street: Street
    let common, story, villageSheet: PartSheet

    init(_ game: Game, _ scenery: Scenery, _ sheets: [SceneName: PartSheet], sets: Set<SceneName>) {
        (self.game, self.scenery, self.sets) = (game, scenery, sets)
        // The ending has fireworks of its own.
        self.scenery.flourishes.remove(.fireworks)
        street = Street(sheets)
        (common, story, villageSheet) = (sheets[.common]!, sheets[.story]!, sheets[.village]!)
    }

    /// Leaves a set out, such as a room that nobody can see yet.
    mutating func hide(_ set: SceneName) { sets.remove(set) }

    func map(_ view: View, _ time: Double, of world: World? = nil) -> GroundMap {
        GroundMap(world ?? game.world, cuts: FreshCuts(), at: time,
                  rows: Int((view.camera.y - view.reach.y).rounded(.down)) ... Int((view.camera.y + view.reach.y).rounded(.down)))
    }

    /// The village and the rock below it. Closures draw behind the buildings and in front of everyone.
    func village(_ view: View, _ time: Double, night: Float = 0, hasMine: Bool = true, behind: (inout Scenery.Picture) -> Void = { _ in },
                 between: (inout Scenery.Picture) -> Void = { _ in }, state: (Repair) -> Street.State) -> Scenery.Picture {
        let rock = scenery.picture(game, view, time: time, blend: 1)
        var street = Scenery.Picture()
        self.street.add(to: &street, view, Float(time), night: night, hasMine: hasMine, behind: behind, state: state)
        let isWanted = { (set: SceneName) in ![.village, .townWest, .townEast, .villageFlourishes].contains(set) && sets.contains(set) }
        var picture = Scenery.Picture()
        picture.add(street, inFront: false)
        picture.add(rock, inFront: false, where: isWanted)
        between(&picture)
        picture.add(street, inFront: true)
        picture.add(rock, inFront: true, where: isWanted)
        (picture.glows, picture.sky) = (rock.glows, street.sky)
        return picture
    }

    /// Everything as the game draws it.
    func mountain(_ game: Game? = nil, _ view: View, _ time: Double) -> Scenery.Picture {
        let all = scenery.picture(game ?? self.game, view, time: time, blend: 1)
        var picture = Scenery.Picture()
        picture.add(all, inFront: false, where: sets.contains)
        picture.add(all, inFront: true, where: sets.contains)
        (picture.glows, picture.sky) = (all.glows, all.sky)
        return picture
    }

    /// The scene's own lights, and then the nearest of the others.
    static func lamps(_ own: [Lamp], _ picture: Scenery.Picture, _ view: View) -> [Lamp] {
        func gap(_ glow: Scenery.Glow) -> Float {
            let away = glow.place - view.camera
            return (away * away).sum().squareRoot() - glow.radius
        }
        let others = picture.glows.sorted { gap($0) < gap($1) }.map { Lamp(position: $0.place, radius: $0.radius, strength: $0.strength) }
        return Array((own + others).prefix(Lamps.most))
    }
}
