import Foundation
import GameCore

/// The bells below the pagoda. Each lights up when it sounds, so that the phrase can be seen as well as heard.
extension Scenery {
    func addBells(_ place: SidePlace, _ game: Game, _ view: View, _ t: Float, to picture: inout Picture) {
        guard let sheet = sheets[.sideStories], let gates = sheets[.places] else { return }
        let done = game.sung(in: place)
        picture.batch(.places) { list in
            for cell in place.songs.flatMap(\.floor) where game.world.isSolid(cell.x, cell.y) {
                let middle = SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.5)
                if view.shows(middle, within: 3), let part = gates.parts["place_gate"] { list.append(PartInstance(part, gates, at: middle, scale: 1)) }
            }
        }
        for (index, song) in place.songs.enumerated() {
            let stone = SIMD2(Float(song.stone.x) + 0.5, Float(song.stone.y + 1) + 0.03)
            // How much of the phrase she has, as the light in the stone, which stays once it is whole.
            let share = index < done ? 1 : index == done ? Float(game.songNote(in: place)) / Float(song.phrase.count) : 0
            picture.batch(.sideStories) { list in
                func add(_ name: String, _ at: SIMD2<Float>, scale: Float = 1, angle: Float = 0, opacity: Float = 1) {
                    guard opacity > 0, let part = sheet.parts[name], view.shows(at, within: 3) else { return }
                    var instance = PartInstance(part, sheet, at: at, scale: scale, angle: angle)
                    instance.opacity = opacity
                    list.append(instance)
                }
                add("song_stone", stone)
                add("song_stone_lit", stone, opacity: share)
                // The phrase as a row of small bells over the stone, higher for a higher note, because a narrow screen does not show the
                // whole hall. Each lights up when its bell sounds, and stays lit once she has rung it.
                for (step, note) in song.phrase.enumerated() {
                    let at = stone + SIMD2(0.5 * (Float(step) - Float(song.phrase.count - 1) / 2), -1.45 - 0.2 * Float(note)), size = 0.42 - 0.05 * Float(note)
                    let isRung = index < done || index == done && step < game.songNote(in: place), light = Float(game.ringing(of: song.bells[note]))
                    add("song_bell", at, scale: size)
                    add("song_bell_lit", at, scale: size, opacity: isRung ? 0.8 : min(1, light * light * 1.25))
                }
                for (note, bell) in song.bells.enumerated() {
                    // The top of the bell, up to which the chain comes down from the roof.
                    let top = SIMD2(Float(bell.x) + 0.5, Float(bell.y) - 0.1)
                    var row = bell.y - 1
                    while row > bell.y - 12, !game.world.isSolid(bell.x, row) {
                        add("song_chain", SIMD2(top.x, Float(row)))
                        row -= 1
                    }
                    let since = Float(game.sinceRang(bell) ?? 9), swing = since < 2.4 ? 0.2 * exp(-since * 1.6) * sin(since * 7) : 0.012 * sin(t * 0.9 + Float(note))
                    let size = 1.12 - 0.1 * Float(note), light = Float(game.ringing(of: bell))
                    add("song_bell", top, scale: size, angle: swing)
                    // Bright enough to follow with the sound off.
                    add("song_bell_lit", top, scale: size, angle: swing, opacity: min(1, light * light * 1.25))
                    if since < 0.9 { add("song_ring", top + SIMD2(0, 0.6 * size), scale: size * (0.8 + 1.6 * since), opacity: 0.8 * (1 - since / 0.9)) }
                }
            }
            if share > 0, view.shows(stone, within: 6) { picture.glows.append(Glow(place: stone - SIMD2(0, 0.45), radius: 2.6 + share, strength: 0.75 * share)) }
            for bell in song.bells {
                let middle = SIMD2(Float(bell.x) + 0.5, Float(bell.y) + 0.45), light = Float(game.ringing(of: bell))
                guard view.shows(middle, within: 6) else { continue }
                picture.glows.append(Glow(place: middle, radius: 1.7 + 2 * light, strength: 0.3 + 0.75 * light))
            }
        }
        for painting in place.paintings where view.shows(SIMD2(Float(painting.x), Float(painting.y)), within: 6) {
            picture.glows.append(Glow(place: SIMD2(Float(painting.x) + 0.5, Float(painting.y)), radius: 3, strength: 0.6))
        }
    }
}
