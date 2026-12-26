import Foundation
import GameCore

/// The last door in the hall of the great bowl, and the three behind it.
extension Scenery {
    /// The hall shows nothing until the wall has done as it was told.
    func addFinnsWay(_ game: Game, _ view: View, _ t: Float, to picture: inout Picture) {
        let shown = game.isFinnsWayOpen ? 1 : Float(game.opening(of: Game.finnsWay))
        let foot = SIMD2(Float(SidePlace.finnsDoors.door), Float(LiftStop.seam.floor) + 0.03)
        guard shown > 0, view.shows(foot, within: 4), let sheet = sheets[.landings], let part = sheet.parts["finn_way"] else { return }
        picture.batch(.landings) { list in
            var instance = PartInstance(part, sheet, at: foot, scale: 1)
            instance.opacity = shown
            list.append(instance)
        }
        picture.glows.append(Glow(place: foot - SIMD2(0, 0.9), radius: 4.4, strength: shown * (0.9 + 0.05 * sin(t * 1.3))))
    }

    func addFinnsDoors(_ place: SidePlace, _ game: Game, _ view: View, _ t: Float, to picture: inout Picture) {
        guard let sheet = sheets[.sideStories], let toys = sheets[.nursery] else { return }
        let left = Float(place.corner.x), floor = Float(place.corner.y + 9) + 0.03
        picture.batch(.nursery) { list in
            for (name, x, up, scale) in Self.toys {
                guard let part = toys.parts[name], view.shows(SIMD2(left + x, floor - up), within: 4) else { continue }
                list.append(PartInstance(part, toys, at: SIMD2(left + x, floor - up), scale: scale))
            }
        }
        picture.batch(.sideStories) { list in
            func add(_ name: String, _ at: SIMD2<Float>, scale: Float = 1) {
                guard let part = sheet.parts[name], view.shows(at, within: 6) else { return }
                list.append(PartInstance(part, sheet, at: at, scale: scale))
            }
            for painting in place.paintings { add("finn_drawing", SIMD2(Float(painting.x) - 0.1, Float(painting.y) + 0.8), scale: 0.85) }
            if let gift = place.gift, !game.isAwake(place) { add("finn_pebble", SIMD2(Float(gift.x) + 0.5, Float(gift.y + 1) + 0.03)) }
            for door in place.finnsDoors where game.world.isSolid(door[0].x, door[0].y) {
                guard let part = sheet.parts["finn_door_\(door.count)"] else { continue }
                // It rolls up like a blind.
                let open = Float(game.opening(of: door.last!))
                let pose = Pose(down: SIMD2(0, 1 - 0.94 * open * open * (3 - 2 * open)), origin: SIMD2(Float(door[0].x) + 0.5, Float(door[0].y)))
                if view.shows(pose.origin, within: 6) { list.append(PartInstance(part, sheet, pose)) }
            }
        }
        for x: Float in [7, 18.4, 27.4, 34] where view.shows(SIMD2(left + x, floor), within: 8) {
            picture.glows.append(Glow(place: SIMD2(left + x, floor - 1.6), radius: 5, strength: 0.8))
        }
    }

    /// What somebody small has carried here over time: the part, its place from the left and above the floor, and its size.
    private static let toys: [(String, Float, Float, Float)] = [
        ("handprints", 9.2, 1.6, 0.8), ("toy_train", 8.4, 0, 0.8), ("toy_blocks", 5.4, 0, 0.8),
        ("toy_boat", 20.6, 0, 0.7), ("toy_ball", 19.3, 0, 0.7), ("paper_star_lamp", 18.2, 6, 0.8),
        ("rug", 27.4, -0.02, 0.8), ("stacking_rings", 25.4, 0, 0.7), ("moon_light", 28.6, 2.2, 0.7),
    ]
}
