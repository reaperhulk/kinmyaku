import Foundation
import GameCore

/// The walled garden: the daylight on its way from mirror to mirror, the plants that it wakes, and the roots that shut the way on.
extension Scenery {
    func addGarden(_ place: SidePlace, _ game: Game, _ view: View, _ t: Float, to picture: inout Picture) {
        guard let sheet = sheets[.sideStories] else { return }
        picture.batch(.sideStories) { list in
            func add(_ name: String, _ at: SIMD2<Float>, wide: Float = 1, tall: Float = 1) {
                guard let part = sheet.parts[name], view.shows(at, within: 7) else { return }
                var instance = PartInstance(part, sheet, at: at, scale: 1)
                instance.axes = SIMD4(wide, 0, 0, tall)
                list.append(instance)
            }
            for grate in place.grates { add("garden_grate", middle(grate)) }
            for seed in place.seeds.indices {
                let cell = place.seeds[seed], size = Float(game.growth(of: seed, in: place)), isAwake = game.hasGrown(seed, in: place)
                let name = Self.plant(seed, in: place)
                // A pot hangs, everything else stands.
                let at = game.world.isSolid(cell.x, cell.y - 1) ? SIMD2(Float(cell.x) + 0.5, Float(cell.y)) : foot(cell)
                add(isAwake ? name + "_bloom" : name, at, wide: isAwake ? size : 1, tall: isAwake ? size : 1)
                let hatch = place.hatch(of: seed)
                if !isAwake, let first = hatch.first, let last = hatch.last { add("garden_roots", (middle(first) + middle(last)) / 2) }
            }
            for (index, mirror) in place.mirrors.enumerated() {
                add("garden_stand", foot(mirror))
                let lean = Float(game.lean(of: index, in: place))
                // Seen from the edge it is still as thick as its frame.
                add("garden_mirror", middle(mirror), wide: abs(lean) < 0.12 ? 0.12 : lean)
            }
        }
        addDaylight(place, game, view, t, to: &picture)
        for seed in place.seeds.indices where game.hasGrown(seed, in: place) {
            let light = middle(place.seeds[seed]) - SIMD2(0, seed == place.seeds.count - 1 ? 2.4 : 0)
            if view.shows(light, within: 7) { picture.glows.append(Glow(place: light, radius: seed == place.seeds.count - 1 ? 7 : 4, strength: 0.75)) }
        }
    }

    /// One piece of light from corner to corner, in front of everything that stands there, with a little dust in it.
    private func addDaylight(_ place: SidePlace, _ game: Game, _ view: View, _ t: Float, to picture: inout Picture) {
        guard let sheet = sheets[.places], let part = sheet.parts["garden_beam"] else { return }
        let corners = game.lightPath(in: place)
        for (index, (from, to)) in zip(corners, corners.dropFirst()).enumerated() {
            var (start, end) = (middle(from), middle(to))
            guard start != end else { continue }
            let long = abs(end.x - start.x) + abs(end.y - start.y), way = (end - start) / long
            // In at the very top, and up to the rock where it ends.
            if index == 0 { start -= way * 0.5 }
            if index == corners.count - 2, !place.mirrors.contains(to) { end += way * 0.5 }
            let length = abs(end.x - start.x) + abs(end.y - start.y)
            guard view.shows((start + end) / 2, within: length / 2 + 2) else { continue }
            picture.batch(.places, inFront: true) { list in
                var beam = PartInstance(part, sheet, at: start, scale: 1)
                beam.axes = SIMD4(way.y, -way.x, way.x * length, way.y * length)
                beam.flags |= PartInstance.shines
                beam.opacity = 0.86 + 0.06 * sin(t * 0.9) + 0.04 * sin(t * 2.3)
                list.append(beam)
            }
            for along in stride(from: Float(0.8), through: length, by: 2.6) where view.shows(start + way * along, within: 4) {
                picture.glows.append(Glow(place: start + way * along, radius: 2.7, strength: 0.55))
            }
        }
    }

    /// Pots and beds, and the tree that comes last.
    private static func plant(_ seed: Int, in place: SidePlace) -> String {
        seed == place.seeds.count - 1 ? "garden_tree" : seed == 1 ? "garden_pot" : "garden_bed"
    }

    func gardenThings(_ place: SidePlace, _ game: Game) -> [SceneSounds.Thing] {
        guard place.skylight != nil, game.isAwake(place), let tree = place.seeds.last else { return [] }
        return [.init(part: "garden_tree_bloom", place: middle(tree) - SIMD2(0, 2.4))]
    }

    private func middle(_ cell: Cell) -> SIMD2<Float> { SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.5) }
    private func foot(_ cell: Cell) -> SIMD2<Float> { SIMD2(Float(cell.x) + 0.5, Float(cell.y + 1) + 0.03) }
}
