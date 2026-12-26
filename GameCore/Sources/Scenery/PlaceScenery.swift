import Foundation
import GameCore

/// What a place beside the mountain needs on top of its room: the distance behind its walls, steam and falling rocks in the look
/// of its layer, and the lanterns, the gates and the doorways, which change as she goes.
extension Scenery {
    func addPlace(_ place: SidePlace, _ game: Game, _ view: View, _ blend: Double, _ t: Float, to picture: inout Picture) {
        guard let sheet = sheets[.places] else { return }
        let look = dressing.rooms.filter { $0.layer == place.look }
        if let room = look.first(where: { $0.style.set == .fireAndIce }) { addVents(room, game, view, to: &picture) }
        if place.look != .cedarRoots, let room = look.first(where: { $0.style.set == SceneName(more: place.look) }) {
            picture.batch(room.style.set) { addBoulders(game, view, blend, of: place.look, room.sheet, to: &$0) }
        }

        let lanterns = game.lanterns(in: place), isOpen = game.isGateOpen(in: place)
        picture.batch(.places) { list in
            func add(_ name: String, _ at: SIMD2<Float>, scale: Float = 1, opacity: Float = 1) {
                guard let part = sheet.parts[name], view.shows(at, within: 6), opacity > 0 else { return }
                var instance = PartInstance(part, sheet, at: at, scale: scale)
                instance.opacity = opacity
                list.append(instance)
            }
            for door in place.doorways { add("place_doorway", foot(door)) }
            for lantern in lanterns {
                add("stone_light", foot(lantern.cell))
                guard lantern.isLit else { continue }
                let flicker = 1 + 0.06 * sin(t * 9 + Float(lantern.cell.x)) + 0.04 * sin(t * 14.3 + Float(lantern.cell.y))
                add("stone_light_flame", foot(lantern.cell) - SIMD2(0, 0.62), scale: flicker)
            }
            if !isOpen { for cell in place.gates { add("place_gate", SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.5)) } }
        }
        for lantern in lanterns where lantern.isLit {
            let light = foot(lantern.cell) - SIMD2(0, 0.7)
            if view.shows(light, within: 6) { picture.glows.append(Glow(place: light, radius: 5.2, strength: 0.86)) }
        }
        for door in place.doorways where view.shows(foot(door), within: 5) {
            picture.glows.append(Glow(place: foot(door) - SIMD2(0, 1.1), radius: 3, strength: 0.6))
        }
        // The light of all of them together falls on the last painting.
        if isOpen, let last = place.paintings.last, !lanterns.isEmpty {
            for side: Float in [-5, 0, 5] where view.shows(foot(last), within: 14) {
                picture.glows.append(Glow(place: foot(last) + SIMD2(side, -4.4), radius: 7, strength: 0.8))
            }
        }
    }

    /// The little stairs in the street that lead to the places. A rope hangs across one that nobody can go down yet.
    func addPlaceDoors(_ game: Game, _ view: View, _ t: Float, to picture: inout Picture) {
        guard let stair = extras.parts["place_stair"], let rope = extras.parts["place_rope"] else { return }
        for place in SidePlace.allCases {
            let foot = SIMD2(Float(place.door), 0.03)
            guard view.shows(foot, within: 3) else { continue }
            let isOpen = game.isOpen(place), isBright = isOpen && !place.lanterns.isEmpty && game.isGateOpen(in: place)
            picture.batch(.extras) { list in
                list.append(PartInstance(stair, extras, at: foot, scale: 1))
                if !isOpen { list.append(PartInstance(rope, extras, at: foot - SIMD2(0, 1.17), scale: 1, angle: 0.03 * sin(t * 1.4))) }
            }
            // Once its lanterns burn, the light reaches up to the street.
            if isBright { picture.glows.append(Glow(place: foot - SIMD2(0, 0.7), radius: 2.2, strength: 0.7)) }
        }
    }

    private func foot(_ cell: Cell) -> SIMD2<Float> { SIMD2(Float(cell.x) + 0.5, Float(cell.y + 1) + 0.03) }
}
