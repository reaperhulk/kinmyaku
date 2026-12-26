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

        let lanterns = game.lanterns(in: place), isOpen = game.isAwake(place)
        picture.batch(.places) { list in
            func add(_ name: String, _ at: SIMD2<Float>, scale: Float = 1, opacity: Float = 1) {
                guard let part = sheet.parts[name], view.shows(at, within: 6), opacity > 0 else { return }
                var instance = PartInstance(part, sheet, at: at, scale: scale)
                instance.opacity = opacity
                list.append(instance)
            }
            for door in place.doorways { add("place_doorway", foot(door)) }
            for lantern in lanterns where !place.isKiln && !place.isInOpenAir && (place.tide == nil || sheets[.sideStories]?.parts["tide_shrine"] == nil) {
                add("stone_light", foot(lantern.cell))
                guard lantern.isLit else { continue }
                let flicker = 1 + 0.06 * sin(t * 9 + Float(lantern.cell.x)) + 0.04 * sin(t * 14.3 + Float(lantern.cell.y))
                add("stone_light_flame", foot(lantern.cell) - SIMD2(0, 0.62), scale: flicker)
            }
            if !isOpen { for cell in place.gates { add("place_gate", SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.5)) } }
        }
        if place.skylight != nil { addGarden(place, game, view, t, to: &picture) }
        if place.source != nil { addSpring(place, game, view, t, to: &picture) }
        if place.tide != nil { addTide(place, lanterns, game, view, t, to: &picture) }
        if !place.finnsDoors.isEmpty { addFinnsDoors(place, game, view, t, to: &picture) }
        if !place.songs.isEmpty { addBells(place, game, view, t, to: &picture) }
        if place.isKiln { addKiln(place, lanterns, isOpen, view, t, to: &picture) }
        if place.isInOpenAir {
            addPeak(place, game, view, t, to: &picture)
            return
        }
        for lantern in lanterns where lantern.isLit {
            let light = foot(lantern.cell) - SIMD2(0, 0.7)
            if view.shows(light, within: 6) { picture.glows.append(Glow(place: light, radius: 5.2, strength: 0.86)) }
        }
        for door in place.doorways where view.shows(foot(door), within: 5) {
            picture.glows.append(Glow(place: foot(door) - SIMD2(0, 1.1), radius: 3, strength: 0.6))
        }
        // The light of all of them together falls on the last painting.
        if isOpen, let last = place.paintings.last, !lanterns.isEmpty, !place.isKiln {
            for side: Float in [-5, 0, 5] where view.shows(foot(last), within: 14) {
                picture.glows.append(Glow(place: foot(last) + SIMD2(side, -4.4), radius: 7, strength: 0.8))
            }
        }
    }

    /// The carp's head that the water comes out of, and the bath, where nobody sits until it is full again.
    private func addSpring(_ place: SidePlace, _ game: Game, _ view: View, _ t: Float, to picture: inout Picture) {
        guard let sheet = sheets[.sideStories], let source = place.source, let first = place.bath.first, let last = place.bath.last else { return }
        let head = SIMD2(Float(source.x) + 1.1, Float(source.y) + 1.1), runs = game.openPlugs(in: place) == place.plugs.count, isFull = game.isAwake(place)
        let (left, right, line) = (Float(first.x), Float(last.x + 1), Float(first.y) + 0.06)
        picture.batch(.sideStories) { list in
            func add(_ name: String, _ x: Float, _ y: Float, scale: Float = 1) {
                guard let part = sheet.parts[name], view.shows(SIMD2(x, y), within: 4) else { return }
                list.append(PartInstance(part, sheet, at: SIMD2(x, y), scale: scale))
            }
            if runs { add("spring_water", head.x - 1.62, head.y - 0.62) }
            add("spring_mouth", head.x, head.y)
            guard isFull else { return }
            // They were only waiting for the water.
            let bob = 0.03 * sin(t * 1.1)
            add("monkey_1", left + 2.6, line + bob)
            add("monkey_2", left + 6.3, line - bob)
            add("monkey_small", right + 0.2, Float(first.y))
        }
        guard isFull else { return }
        if let hot = sheets[.moreFireAndIce], let steam = hot.parts["spring_steam"] {
            picture.batch(.moreFireAndIce, inFront: true) { list in
                for x in stride(from: left + 1.2, to: right, by: 2.3) where view.shows(SIMD2(x, line), within: 4) {
                    list.append(PartInstance(steam, hot, at: SIMD2(x + 0.2 * sin(t * 0.4 + x), line), scale: 2.1 + 0.3 * sin(x * 2.3)))
                }
            }
        }
        for x in stride(from: left + 1.5, to: right, by: 3.4) where view.shows(SIMD2(x, line), within: 6) {
            picture.glows.append(Glow(place: SIMD2(x, line - 1.2), radius: 4.2, strength: 0.78))
        }
    }

    /// A vault with a hearth in every room, the shelf in the last one, and the chimney, which smokes once the fire has come all the way up.
    private func addKiln(_ place: SidePlace, _ hearths: [Game.StoneLantern], _ isDone: Bool, _ view: View, _ t: Float, to picture: inout Picture) {
        guard let sheet = sheets[.sideStories] else { return }
        picture.batch(.sideStories) { list in
            func add(_ name: String, _ at: SIMD2<Float>, scale: Float = 1) {
                guard let part = sheet.parts[name], view.shows(at, within: 5) else { return }
                list.append(PartInstance(part, sheet, at: at, scale: scale))
            }
            for hearth in hearths {
                let ground = foot(hearth.cell)
                add("kiln_chamber", ground)
                guard hearth.isLit else { continue }
                add("kiln_glow", ground, scale: 1 + 0.03 * sin(t * 3.1 + ground.x))
                add("kiln_fire", ground, scale: 1 + 0.07 * sin(t * 8.7 + ground.x) + 0.04 * sin(t * 13.9 + ground.y))
            }
            guard let shelf = place.paintings.first else { return }
            let hall = foot(shelf)
            add(isDone ? "kiln_shelf_fired" : "kiln_shelf_raw", hall + SIMD2(0.7, 0))
            add("kiln_stack", hall - SIMD2(1.6, 0))
            if isDone { for puff: Float in [0, 1] {
                let rise = (t * 0.16 + puff / 2).truncatingRemainder(dividingBy: 1)
                add("kiln_smoke", hall - SIMD2(1.6 - 0.25 * sin(t * 0.7 + puff * 2), 3 + rise * 1.2), scale: 0.6 + 0.5 * sin(rise * .pi))
            } }
        }
        // The hill itself grows warm.
        for hearth in hearths where hearth.isLit && view.shows(foot(hearth.cell), within: 7) {
            picture.glows.append(Glow(place: foot(hearth.cell) - SIMD2(0, 2.6), radius: 4.6, strength: 0.6 + 0.05 * sin(t * 2.3 + Float(hearth.cell.x))))
        }
    }

    /// The shrine at the end of the cave, small boats that rise and fall with the sea, and posts that show how high it comes.
    private func addTide(_ place: SidePlace, _ lamps: [Game.StoneLantern], _ game: Game, _ view: View, _ t: Float, to picture: inout Picture) {
        guard let sheet = sheets[.sideStories], let line = game.seaLine(in: place) else { return }
        let left = Float(place.corner.x), top = Float(place.top)
        picture.batch(.sideStories) { list in
            func add(_ name: String, _ x: Float, _ y: Float, scale: Float = 1, angle: Float = 0) {
                guard let part = sheet.parts[name], view.shows(SIMD2(x, y), within: 6) else { return }
                list.append(PartInstance(part, sheet, at: SIMD2(x, y), scale: scale, angle: angle))
            }
            add("tide_net", left + 12.8, top + 4)
            add("tide_net", left + 27.6, top + 5, scale: 0.8)
            for (x, floor): (Float, Float) in [(12.5, 26), (24.5, 26)] { add("tide_post", left + x, top + floor + 0.03) }
            for lamp in lamps {
                add("tide_shrine", foot(lamp.cell).x, foot(lamp.cell).y)
                if lamp.isLit { add("tide_lamp", foot(lamp.cell).x, foot(lamp.cell).y) }
            }
            for (index, x) in [Float(15.2), 26].enumerated() {
                add("tide_boat", left + x, top + Float(line - Double(place.top)) + 0.04 * sin(t * 1.3 + x), scale: 0.9 - 0.15 * Float(index), angle: 0.05 * sin(t * 0.9 + x))
            }
        }
        // The sea shines a little by itself, so that nobody climbs down into the dark. The light rises and falls with it.
        for (x, floor) in [(Float(13), Float(24.5)), (20, 24.5), (27, 24.5), (13, 17), (27, 17)] {
            let light = SIMD2(left + x, top + floor)
            if view.shows(light, within: 7) { picture.glows.append(Glow(place: light, radius: 4.6, strength: 0.42 + 0.08 * sin(t * 0.6 + x + floor))) }
        }
        for lamp in lamps where lamp.isLit && view.shows(foot(lamp.cell), within: 9) {
            picture.glows.append(Glow(place: foot(lamp.cell) - SIMD2(0, 2), radius: 8, strength: 0.86))
        }
    }

    /// What changes there as she goes and can be heard: burning lanterns, running water, and those who sit in it.
    func placeThings(_ place: SidePlace, _ game: Game) -> [SceneSounds.Thing] {
        var things = place.isInOpenAir ? [] : game.lanterns(in: place).filter(\.isLit).map { SceneSounds.Thing(part: place.isKiln ? "kiln_fire" : "stone_light_flame", place: foot($0.cell) - SIMD2(0, 0.62)) }
        if let source = place.source, let first = place.bath.first, let last = place.bath.last {
            if game.openPlugs(in: place) == place.plugs.count { things.append(.init(part: "spring_water", place: SIMD2(Float(source.x) - 0.5, Float(source.y) + 1))) }
            if game.isAwake(place) { things.append(.init(part: "monkey_1", place: SIMD2(Float(first.x + last.x + 1) / 2, Float(first.y)))) }
        }
        things += gardenThings(place, game)
        return things
    }

    /// The little stairs in the street that lead to the places. A rope hangs across one that nobody can go down yet.
    func addPlaceDoors(_ game: Game, _ view: View, _ t: Float, to picture: inout Picture) {
        guard let rope = extras.parts["place_rope"] else { return }
        for place in SidePlace.allCases where place.isInStreet {
            let foot = SIMD2(Float(place.door), 0.03)
            guard view.shows(foot, within: 3), let stair = extras.parts[Self.stair(of: place)] else { continue }
            let isOpen = game.isOpen(place), isBright = isOpen && game.isAwake(place)
            picture.batch(.extras) { list in
                list.append(PartInstance(stair, extras, at: foot, scale: 1))
                if !isOpen { list.append(PartInstance(rope, extras, at: foot - SIMD2(0, 1.17), scale: 1, angle: 0.03 * sin(t * 1.4))) }
            }
            // Once she has been of help there, the light reaches up to the street.
            if isBright { picture.glows.append(Glow(place: foot - SIMD2(0, 0.7), radius: 2.2, strength: 0.7)) }
        }
    }

    /// Each has a way in that looks like what is behind it.
    private static func stair(of place: SidePlace) -> String {
        switch place {
        case .lanternPath, .bellHall, .windyPeak: "place_stair"
        case .hotSpring: "door_spring"
        case .climbingKiln: "door_kiln"
        case .tideCave: "door_tide"
        case .walledGarden, .finnsDoors: "door_garden"
        }
    }

    private func foot(_ cell: Cell) -> SIMD2<Float> { SIMD2(Float(cell.x) + 0.5, Float(cell.y + 1) + 0.03) }
}
