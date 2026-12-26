import Foundation

extension VillageStreet {
    /// The same things in an order with fewer changes from one set to another, because the graphics chip has to stop for each change.
    /// Things that touch keep their order, so the picture stays as it was.
    static func gathered(_ items: [Item], _ sheet: PartSheet) -> [Item] {
        let boxes = items.map { box($0.placement, sheet) }, sets = items.map { sheet.parts[$0.placement.part]?.set ?? .village }
        // What has to be drawn before each thing. Things without a box may be anywhere, so nothing passes them.
        var waits = [Int](repeating: 0, count: items.count), followers = [[Int]](repeating: [], count: items.count)
        var columns: [Int: [Int]] = [:], barrier: Int?
        func order(_ first: Int, _ second: Int) { followers[first].append(second); waits[second] += 1 }
        for index in items.indices {
            guard let box = boxes[index] else {
                for earlier in (barrier ?? 0)..<index { order(earlier, index) }
                (barrier, columns) = (index, [:])
                continue
            }
            if let barrier { order(barrier, index) }
            // Four tiles to a column, and each pair is found only once.
            let span = Int((box.x / 4).rounded(.down)) ... Int((box.z / 4).rounded(.down))
            var near: Set<Int> = []
            for column in span { near.formUnion(columns[column] ?? []); columns[column, default: []].append(index) }
            for earlier in near {
                let other = boxes[earlier]!
                if box.x < other.z, other.x < box.z, box.y < other.w, other.y < box.w, !areNeverTogether(items[earlier].condition, items[index].condition) {
                    order(earlier, index)
                }
            }
        }

        var ready: [SceneName: [Int]] = [:], result: [Item] = []
        for index in items.indices where waits[index] == 0 { ready[sets[index], default: []].append(index) }
        while let set = ready.filter({ !$0.value.isEmpty }).max(by: { ($0.value.count, $1.value[0]) < ($1.value.count, $0.value[0]) })?.key {
            // Everything of this set that can go now, and what that makes room for.
            while let index = ready[set]?.min() {
                ready[set]!.removeAll { $0 == index }
                result.append(items[index])
                for next in followers[index] {
                    waits[next] -= 1
                    if waits[next] == 0 { ready[sets[next], default: []].append(next) }
                }
            }
        }
        return result
    }

    private static func areNeverTogether(_ a: Condition, _ b: Condition) -> Bool {
        if let one = a.repair, one == b.repair, a.mended != b.mended { return true }
        if let one = a.shop, let other = b.shop, one != other { return true }
        if let one = a.shrine, let other = b.shrine, !one.overlaps(other) { return true }
        return false
    }

    /// Left, top, right and bottom of the place that a part may cover while it moves, or nil if it goes far.
    private static func box(_ placement: Placement, _ sheet: PartSheet) -> SIMD4<Float>? {
        guard let part = sheet.parts[placement.part], placement.depth == 1, !placement.repeat else { return nil }
        var turns = false, moves = placement.parent != nil || !part.motion.isEmpty
        for motion in part.motion {
            switch motion {
            case .drift: return nil
            case .spin, .sway: turns = true
            default: moves = true
            }
        }
        let size = part.size * placement.scale, place = SIMD2(placement.x, placement.y)
        let right = part.pivot.x * size.x, left = size.x - right
        // A mirrored part reaches as far to the other side.
        let side = placement.flip ? SIMD2(left, right) : SIMD2(right, left), up = part.pivot.y * size.y, down = size.y - up
        let far = SIMD2(max(right, left), max(up, down)), radius = (far * far).sum().squareRoot(), room: Float = moves ? 0.35 : 0.05
        return turns ? SIMD4(place.x - radius - room, place.y - radius - room, place.x + radius + room, place.y + radius + room)
            : SIMD4(place.x - side.x - room, place.y - up - room, place.x + side.y + room, place.y + down + room)
    }
}
