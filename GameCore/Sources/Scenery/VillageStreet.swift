import GameCore

/// The street of the village with everything that any sky may bring to it, in the order it is drawn.
enum VillageStreet {
    struct Item { var placement: Placement, look = Look.always }

    static func dressed(_ street: [Placement], weather: PartSheet?, snow: PartSheet?) -> [Item] {
        func scene(_ sheet: PartSheet?, _ name: String, _ look: Look) -> [Item] { (sheet?.scenes[name] ?? []).map { Item(placement: $0, look: look) } }
        func lone(_ part: String, _ x: Float, _ y: Float, _ depth: Float, _ look: Look) -> Item {
            var placement = Placement(part, x: x, y: y)
            placement.depth = depth
            return Item(placement: placement, look: look)
        }
        // Snow lies on one thing each, and moves with what that moves with.
        let lying = Dictionary(uniqueKeysWithValues: (snow?.scenes["street_snow"] ?? []).compactMap { placement -> (Int, Placement)? in
            guard let over = placement.over else { return nil }
            var placement = placement
            placement.parent = placement.rides
            return (over, placement)
        })

        var list = scene(weather, "stars", .stars)
        list += [lone("sun", 13.4, -1.5, 0, .risingSun), lone("sun_pale", 13.4, -4.4, 0, .highSun), lone("sun", 11.4, -1.9, 0, .settingSun)]
        // Trees stand behind the houses of the lower street.
        let firstHouse = street.firstIndex { $0.depth >= 1 && $0.part.hasSuffix("_mended") && $0.y > -0.5 }
        for (index, placement) in street.enumerated() {
            if index == 5 { list += (0..<8).map { lone("storm_cloud_\(1 + $0 % 2)", Float($0) * 4.2, -4.3 - 0.4 * Float($0 % 3), 0.12, .rain) } }
            if index == firstHouse { list += scene(weather, "cherry", .cherry) + scene(weather, "maple", .maple) }
            list.append(Item(placement: placement, look: placement.part == "moon" ? .moon : placement.part.hasPrefix("pine_") ? .pine : .always))
            if let cover = lying[index] { list.append(Item(placement: cover, look: .snow)) }
        }
        return list
    }

    /// What lies on the ground itself, and has to go where she digs.
    static func lying(weather: PartSheet?, snow: PartSheet?) -> [Item] {
        (weather?.scenes["puddles"] ?? []).map { Item(placement: $0, look: .rain) }
            + (snow?.scenes["street_ground_snow"] ?? []).filter { !$0.repeat }.map { Item(placement: $0, look: .snow) }
    }
}
