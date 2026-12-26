import GameCore

/// The street of the village with everything that the sky, the shrine and the festival may bring to it, in the order it is drawn.
enum VillageStreet {
    /// When a part of the street is there.
    struct Condition: Hashable, Sendable {
        var look = Look.always
        var repair: Repair?, mended = false
        /// The stages of the shrine that it is there for.
        var shrine: ClosedRange<Int>?
        var isFestive = false
        /// 0 for the shop as it is at first, and 1 for the one that it becomes.
        var shop: Int?
        /// It is only there while this flourish is on.
        var flourish: Flourish?

        func strength(_ repairs: Set<Repair>, _ flourishes: Set<Flourish>, _ sky: (Look) -> Float) -> Float {
            if let flourish, !flourishes.contains(flourish) { return 0 }
            if let repair, repairs.contains(repair) != mended { return 0 }
            if let shrine, !shrine.contains(VillageStreet.shrineStage(repairs)) { return 0 }
            if let shop, (shop == 1) != (repairs.count >= VillageStreet.smartShop) { return 0 }
            if isFestive, !VillageStreet.isFestival(repairs) { return 0 }
            return sky(look)
        }
    }

    struct Item {
        var placement: Placement, condition: Condition

        init(_ placement: Placement, _ look: Look = .always, shrine: ClosedRange<Int>? = nil, isFestive: Bool = false) {
            self.placement = placement
            condition = Condition(look: look, repair: placement.repair, mended: placement.repair != nil && placement.mended, shrine: shrine, isFestive: isFestive)
        }
    }

    /// One more for each layer whose four repairs are done, and 6 once the shrine itself is mended.
    static func shrineStage(_ repairs: Set<Repair>) -> Int {
        if repairs.contains(.shrine) { return 6 }
        return Layer.allCases.count { layer in Repair.allCases.allSatisfy { $0.layer != layer || repairs.contains($0) } }
    }

    /// The shop is smartened up after this many repairs. Nobody has to pay for it.
    static let smartShop = 7

    /// Nothing that stands between these two is in the sets for the ends of the street. The same as in Art/world/street.py.
    static let west: Float = -6, east: Float = 28

    static func isFestival(_ repairs: Set<Repair>) -> Bool { repairs.count == Repair.allCases.count }

    /// The sets that have to be loaded near the village for these repairs.
    /// `column` is where she is. Without it, all of the street is wanted.
    static func sets(_ repairs: Set<Repair>, near column: Float? = nil) -> Set<SceneName> {
        var sets: Set<SceneName> = shrineStage(repairs) > 0 ? [.shrine] : []
        // Half of the widest screen, and a second or two of running.
        let margin: Float = 15
        if (column ?? -.infinity) < west + margin { sets.insert(.townWest) }
        if (column ?? .infinity) > east - margin { sets.insert(.townEast) }
        if isFestival(repairs) { sets.insert(.festival) }
        return sets
    }

    /// Above everything that is seen from the street. The nearer ones slide past faster.
    private static let highClouds: [(part: Int, x: Float, y: Float, depth: Float)] = [
        (3, 4.5, -9.2, 0.16), (2, 10.5, -10.4, 0.1), (3, 17, -9.6, 0.2), (1, 24, -10.8, 0.14),
        (1, 7, -12.2, 0.12), (2, 14.6, -12.8, 0.18), (3, 21.5, -13.4, 0.1), (2, 1.6, -13.8, 0.2),
        (3, 9.5, -15.8, 0.14), (2, 16.8, -16.6, 0.1), (1, 23.6, -17, 0.18), (1, 4, -18.2, 0.1),
        (2, 12.4, -19.4, 0.16), (3, 19.6, -20.4, 0.12), (2, 7.6, -21.8, 0.1)
    ]

    static func dressed(_ street: [Placement], _ sheets: [SceneName: PartSheet]) -> [Item] {
        func scene(_ set: SceneName, _ name: String, _ look: Look = .always) -> [Item] { (sheets[set]?.scenes[name] ?? []).map { Item($0, look) } }
        func lone(_ part: String, _ x: Float, _ y: Float, _ depth: Float, _ look: Look) -> Item {
            var placement = Placement(part, x: x, y: y)
            placement.depth = depth
            return Item(placement, look)
        }
        // Snow lies on one thing each, and moves with what that moves with.
        let lying = Dictionary(uniqueKeysWithValues: (sheets[.villageSnow]?.scenes["street_snow"] ?? []).compactMap { placement -> (Int, Placement)? in
            guard let over = placement.over else { return nil }
            var placement = placement
            placement.parent = placement.rides
            return (over, placement)
        })
        let festival = (sheets[.festival]?.scenes["festival"] ?? []).map { Item($0, isFestive: true) }

        var list = scene(.weather, "stars", .stars)
        list += [lone("sun", 13.4, -2.8, 0, .risingSun), lone("sun_pale", 13.4, -4.4, 0, .highSun), lone("sun", 12.6, -2.95, 0, .settingSun)]
        // Banks of cloud that only the rocket gets to see. Lower ones are bigger, and the cup has a clear sky around it.
        list += highClouds.map { lone("cloud_\($0.part)", $0.x, $0.y, $0.depth, .always) }
        // Trees stand behind the houses of the lower street, and lanterns float on the sea in front of the boats.
        let firstHouse = street.firstIndex { $0.depth >= 1 && $0.part.hasSuffix("_mended") && $0.y > -0.5 }, shore = street.firstIndex { $0.depth >= 1 }
        let lastOfShrine = street.lastIndex { $0.repair == .shrine }
        for (index, placement) in street.enumerated() {
            if index == 5 { list += (0..<8).map { lone("storm_cloud_\(1 + $0 % 2)", Float($0) * 4.2, -4.3 - 0.4 * Float($0 % 3), 0.12, .rain) } }
            if index == shore { list += festival.filter { $0.placement.depth < 1 } }
            if index == firstHouse { list += scene(.weather, "cherry", .cherry) + scene(.weather, "maple", .maple) }
            let isRuin = placement.part == "shrine_broken"
            if isRuin { list += (sheets[.shrine]?.scenes["blessing"] ?? []).map { Item($0, shrine: 6...6) } }
            let look: Look = placement.part == "moon" ? .moon : placement.part.hasPrefix("pine_") ? .pine : .always
            var item = Item(placement, look, shrine: isRuin ? 0...0 : nil)
            item.condition.shop = placement.stage
            list.append(item)
            if isRuin {
                for stage in 1...5 {
                    guard var step = sheets[.shrine]?.scenes["shrine_\(stage)"]?.first else { continue }
                    step.tag = nil
                    list.append(Item(step, shrine: stage...stage))
                }
            }
            if let cover = lying[index] {
                var snow = Item(cover, .snow)
                snow.condition.shop = placement.stage
                list.append(snow)
            }
            // What the village brings to the shrine stands in front of it, after the last part of the shrine itself.
            if index == lastOfShrine { list += (sheets[.shrine]?.scenes["gifts"] ?? []).map { Item($0, shrine: ($0.stage ?? 1)...6) } }
        }
        return list + festival.filter { $0.placement.depth >= 1 }
    }

    /// What lies on the ground itself, and has to go where she digs.
    static func lying(_ sheets: [SceneName: PartSheet]) -> [Item] {
        (sheets[.weather]?.scenes["puddles"] ?? []).map { Item($0, .rain) }
            + (sheets[.villageSnow]?.scenes["street_ground_snow"] ?? []).filter { !$0.repeat }.map { Item($0, .snow) }
    }
}
