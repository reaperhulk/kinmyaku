import Foundation

/// The part of the world that is on screen, in tiles.
public struct View: Sendable {
    public var camera: SIMD2<Float>
    /// From the middle to the edges.
    public var reach: SIMD2<Float>
    public init(camera: SIMD2<Float>, reach: SIMD2<Float>) { (self.camera, self.reach) = (camera, reach) }

    /// Row in the middle of the screen while somebody plays. Below the street it stays with her. Above it the village hardly
    /// moves when she jumps, because a whole view with a mountain far away must not hop along. `reach` is half the height of the screen.
    public static func row(feet: Float, reach: Float) -> Float {
        let up = max(0, -feet), calm = min(1.5, reach / 4)
        guard up > 0 else { return feet - 0.44 }
        return -0.44 - (up > calm ? (up - calm) * (up - calm) / (up + calm) : 0)
    }

    /// The street, and the mountain under it.
    public static let street: ClosedRange<Float> = -40...80, mountain: ClosedRange<Float> = 0...40

    /// Column in the middle of the screen while somebody plays. It stops at the sides of the mountain, or in the middle of it when the
    /// screen is wider. In the street it goes on to the ends of that, and on the way down it slides from one to the other.
    public static func column(feet: SIMD2<Float>, reach: Float) -> Float {
        func middle(_ sides: ClosedRange<Float>) -> Float {
            let low = sides.lowerBound + reach, high = sides.upperBound - reach
            return low < high ? min(max(feet.x, low), high) : (low + high) / 2
        }
        let share = min(max(feet.y / 6, 0), 1), eased = share * share * (3 - 2 * share)
        return middle(street) + (middle(mountain) - middle(street)) * eased
    }

    func shows(_ spot: SIMD2<Float>, within radius: Float) -> Bool {
        abs(spot.x - camera.x) < reach.x + radius && abs(spot.y - camera.y) < reach.y + radius
    }
}

/// A list of placed parts that can be drawn at any moment. Nothing is remembered between frames.
public struct Stage: Sendable {
    private struct Item {
        var placement: Placement
        let part: Part
        let parent: Int?
        let radius: Float
        let group: Int
        /// Drawn like the sky wherever it is.
        let isBlessing: Bool
        /// All of it but the sliding, for the many things that never move by themselves.
        var still: PartInstance?
    }

    /// Where something is looked for before anything else about it, side by side for all of them.
    private struct Spot: BitwiseCopyable { let place: SIMD2<Float>, depth, radius: Float, stays: Bool }

    public let sheet: PartSheet
    /// Of the sheet. A sheet is large, and must not be copied for each thing on it.
    private let home: Float
    private var items: [Item] = []
    private var spots: [Spot] = []
    /// World place of the scene's own zero.
    private let offset: SIMD2<Float>
    /// Set on every part, such as `PartInstance.onWall`.
    private let flags: UInt32

    /// `groups` gives each placement a number that `add` can leave out, such as everything on one tile.
    public init(_ sheet: PartSheet, _ placements: [Placement], groups: [Int] = [], offset: SIMD2<Float> = .zero, flags: UInt32 = 0) {
        self.sheet = sheet
        home = sheet.home
        self.offset = offset
        self.flags = flags
        // A tail is behind the animal it belongs to, so a parent may come later in the list.
        let known = placements.filter { sheet.parts[$0.part] != nil }
        let tags = Dictionary(known.enumerated().compactMap { index, placement in placement.tag.map { ($0, index) } },
                              uniquingKeysWith: { first, _ in first })
        for (index, placement) in placements.enumerated() {
            var placement = placement
            guard let part = sheet.parts[placement.part] else { continue }
            if placement.depth == 1 { placement.x += offset.x; placement.y += offset.y }
            let size = (part.size * part.size).sum().squareRoot()
            let parent = placement.parent.flatMap { tags[$0] }
            var item = Item(placement: placement, part: part, parent: parent, radius: size * placement.scale * 1.15 + 0.35,
                            group: groups.isEmpty ? 0 : groups[index], isBlessing: placement.part.hasPrefix("blessing"))
            // What stands where it was put need not be worked out while that is off the screen.
            let stays = parent == nil && !placement.repeat && !placement.isHeavenly
                && !part.motion.contains { if case .drift = $0 { true } else { false } }
            if stays, !part.gust, part.motion.allSatisfy({ if case .flow = $0 { true } else { false } }) {
                item.still = finished(PartInstance(part, placement.pose(part, 0, wind: 0)), item)
            }
            items.append(item)
            spots.append(Spot(place: SIMD2(placement.x, placement.y), depth: placement.depth, radius: item.radius, stays: stays))
        }
    }

    /// With all the marks that do not change.
    private func finished(_ instance: PartInstance, _ item: Item) -> PartInstance {
        var instance = instance
        instance.flags |= flags
        if item.placement.depth < 1 {
            if item.placement.y <= 0 { instance.flags |= PartInstance.sky }
            instance.flags |= UInt32((1 - item.placement.depth) * 127) << PartInstance.distance
        }
        if item.placement.isHeavenly { instance.flags |= PartInstance.heavenly }
        if item.isBlessing { instance.flags |= PartInstance.sky }
        return instance
    }

    public func add(to list: inout [PartInstance], _ view: View, time: Float, breeze: Breeze?,
                    where isShown: (Int) -> Bool = { _ in true }) {
        for index in spots.indices where canBeSeen(index, view) && isShown(items[index].group) {
            add(index, to: &list, view, time, breeze, 1)
        }
    }

    /// The name and the place at rest of everything in a view that stands in the world rather than far behind it.
    func forEach(in view: View, where isShown: (Int) -> Bool, _ body: (String, SIMD2<Float>) -> Void) {
        for item in items where item.placement.depth == 1 {
            let place = SIMD2(item.placement.x, item.placement.y)
            if view.shows(place, within: 0), isShown(item.group) { body(item.placement.part, place) }
        }
    }

    /// The same for a sheet that was joined from several. `strength` says how solid each group is, from 0 to 1.
    public func add(to picture: inout Scenery.Picture, _ set: SceneName, inFront: Bool = false, _ view: View, time: Float, breeze: Breeze?,
             strength: (Int) -> Float) {
        for index in spots.indices where canBeSeen(index, view) {
            let opacity = strength(items[index].group)
            guard opacity > 0 else { continue }
            picture.batch(items[index].part.set ?? set, inFront: inFront) { add(index, to: &$0, view, time, breeze, opacity) }
        }
    }

    /// How much things far behind the village slide against it: at depth 0 they follow the camera all the way.
    private func slide(_ depth: Float, _ view: View) -> SIMD2<Float> {
        depth < 1 ? SIMD2(offset.x + (view.camera.x - offset.x - home) * (1 - depth), offset.y) : .zero
    }

    /// Asked first of everything. Most of a stage is off the screen.
    private func canBeSeen(_ index: Int, _ view: View) -> Bool {
        let spot = spots[index]
        return !spot.stays || view.shows(spot.place + slide(spot.depth, view), within: spot.radius)
    }

    /// Adds something that `canBeSeen`.
    private func add(_ index: Int, to list: inout [PartInstance], _ view: View, _ time: Float, _ breeze: Breeze?, _ opacity: Float) {
        if var instance = items[index].still {
            instance.origin += slide(spots[index].depth, view)
            instance.opacity = opacity
            return list.append(instance)
        }
        let item = items[index], (placement, part) = (item.placement, item.part)
        let wind = placement.wind(part, time, breeze)
        var pose = placement.pose(part, time, wind: wind)
        if let index = item.parent {
            let (base, basePart) = (items[index].placement, items[index].part)
            let baseWind = base.wind(basePart, time, breeze)
            let whole = base.pose(basePart, time, wind: baseWind)
            var carrier = PartInstance(basePart, whole)
            carrier.setBend(base, basePart, time, wind: baseWind)
            // Placed in the world, so first find it on the parent as it stands at rest.
            let flip: Float = base.flip ? -1 : 1
            pose = pose.then(Pose(across: SIMD2(flip / base.scale, 0), down: SIMD2(0, 1 / base.scale),
                                  origin: SIMD2(-base.x * flip, -base.y) / base.scale))
            // A parent that bends carries the child along without bending it too.
            let spot = carrier.place(pose.origin)
            pose = pose.then(whole)
            pose.origin = spot
        }
        pose.origin += slide(placement.depth, view)

        var instance = PartInstance(part, pose)
        instance.setBend(placement, part, time, wind: wind)
        instance = finished(instance, item)
        instance.opacity = opacity
        guard placement.repeat else {
            if view.shows(pose.origin, within: item.radius) { list.append(instance) }
            return
        }
        let width = part.size.x * placement.scale
        let left = view.camera.x - view.reach.x
        let first = ((left - pose.origin.x) / width).rounded(.down)
        var x = pose.origin.x + first * width
        while x < view.camera.x + view.reach.x {
            instance.origin.x = x
            list.append(instance)
            x += width
        }
    }
}
