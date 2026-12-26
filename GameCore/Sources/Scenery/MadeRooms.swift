import GameCore

/// The hand-made rooms of the mountain, dressed as their files say.
struct MadeRooms: Sendable {
    private struct Dressed: Sendable {
        let place: PlacedRoom
        let middle: SIMD2<Float>, radius: Float
        let stages: [(set: SceneName, stage: Stage)]
        let glows: [Scenery.Glow]
    }

    private let rooms: [Dressed]
    private static let lights = ["lamp", "lantern", "torch", "flame", "mushroom_glow"]

    init(_ world: World, _ sheets: [SceneName: PartSheet]) {
        rooms = world.rooms.compactMap { place in
            guard let room = Room.named(place.name) else { return nil }
            let corner = SIMD2(Float(place.corner.x), Float(place.corner.y)), size = SIMD2(Float(place.width), Float(place.height))
            var lists: [SceneName: [Placement]] = [:]
            var glows: [Scenery.Glow] = []
            for (index, prop) in room.scenery.enumerated() {
                guard let set = SceneName(rawValue: prop.set) else { continue }
                var placement = Placement(prop.part, x: Float(prop.x), y: Float(prop.y), phase: prop.phase.map(Float.init) ?? scatter(place.corner.x, place.corner.y, index),
                                          scale: Float(prop.scale ?? 1), flip: prop.flip ?? false)
                (placement.parent, placement.tag) = (prop.parent, prop.tag)
                lists[set, default: []].append(placement)
                if prop.parent == nil, Self.lights.contains(where: prop.part.contains), let part = sheets[set]?.parts[prop.part] {
                    // The light is in the middle of the part, wherever that hangs or stands.
                    let down = (0.5 - part.pivot.y) * part.size.y * placement.scale
                    glows.append(.init(place: corner + SIMD2(placement.x, placement.y + down), radius: prop.part.contains("mushroom") ? 1.6 : 3.8,
                                       strength: prop.part.contains("mushroom") ? 0.3 : 0.75))
                }
            }
            let stages = SceneName.allCases.compactMap { set in
                lists[set].flatMap { list in sheets[set].map { (set: set, stage: Stage($0, list, offset: corner)) } }
            }
            return Dressed(place: place, middle: corner + size / 2, radius: max(size.x, size.y) / 2 + 2, stages: stages, glows: glows)
        }
    }

    /// The sets that the rooms around a row need, large landmarks included, so that no others have to be loaded.
    func sets(near row: Float) -> Set<SceneName> {
        Set(rooms.filter { abs($0.middle.y - row) < $0.radius + 20 }.flatMap { $0.stages.map(\.set) })
    }

    /// The sets that one of them needs.
    func sets(of name: String) -> Set<SceneName> { Set(rooms.filter { $0.place.name == name }.flatMap { $0.stages.map(\.set) }) }

    func stages(in view: View) -> [Stage] { rooms.filter { view.shows($0.middle, within: $0.radius) }.flatMap { $0.stages.map(\.stage) } }

    /// The large lamps in a view.
    func lamps(in view: View) -> [Scenery.Glow] {
        rooms.filter { view.shows($0.middle, within: $0.radius) }.flatMap(\.glows).filter { $0.radius > 3 && view.shows($0.place, within: $0.radius) }
    }

    func add(to picture: inout Scenery.Picture, _ view: View, time: Float, breeze: Breeze) {
        for room in rooms where view.shows(room.middle, within: room.radius) {
            for (set, stage) in room.stages { picture.batch(set) { stage.add(to: &$0, view, time: time, breeze: breeze) } }
            picture.glows += room.glows.filter { view.shows($0.place, within: $0.radius) }
        }
    }
}
