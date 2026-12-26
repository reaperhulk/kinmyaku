import CoreGraphics

/// Finds room for the words of a villager: over the head, or beside it, or under the street, whichever is clear first.
struct BubblePlacement: Equatable {
    enum Side: Equatable { case above, left, right, below }

    /// What the words belong to and what they must not hide, in points on the screen.
    struct Surroundings: Equatable {
        /// Just over the head of whoever speaks, or at the top of a door.
        var point: CGPoint
        /// The height of the street on the screen.
        var ground: CGFloat
        var isNote = false
        /// Where she stands herself.
        var miner: CGRect
        /// The words stay inside this.
        var area: CGRect
        /// The display and the buttons.
        var taken: [CGRect] = []
    }

    static let width: CGFloat = 280
    /// Beside the head there may be room only for a narrower one.
    private static let narrower: [CGFloat] = [280, 240, 200]
    /// Between the words and the head, with the tail in between.
    private static let gap: CGFloat = 14
    /// From the middle of the head to where the tail ends beside it.
    private static let halfHead = CGSize(width: 24, height: 26)
    /// The tail keeps clear of the corners.
    static let corner: CGFloat = 24

    let rect: CGRect
    let side: Side
    /// Where the tail leaves the edge, or nil for a note.
    let tail: CGPoint?

    static func find(_ around: Surroundings, height: (CGFloat) -> CGFloat) -> BubblePlacement {
        // Areas are never exact, so less than a point does not count.
        let all = candidates(around, height)
        return all.first { hidden($0.rect, around) < 1 } ?? all.min { hidden($0.rect, around) < hidden($1.rect, around) }!
    }

    /// The best first.
    private static func candidates(_ around: Surroundings, _ height: (CGFloat) -> CGFloat) -> [BubblePlacement] {
        let (point, area) = (around.point, around.area), wide = min(width, area.width), tall = height(wide)
        // Over a child's head, and if she is in the way, just over her own.
        var all = [point.y - gap, min(point.y - gap, around.miner.minY - 1)].flatMap { low in
            columns(around, wide).map { x in
                let rect = CGRect(x: x, y: low - tall, width: wide, height: tall)
                return BubblePlacement(rect: rect, side: .above, tail: around.isNote ? nil : CGPoint(x: along(point.x, rect.minX, rect.maxX), y: rect.maxY))
            }
        }
        if !around.isNote {
            // On the far side of the speaker, she is not in the way herself.
            let sides: [Side] = around.miner.midX < point.x ? [.right, .left] : [.left, .right], head = point.y + halfHead.height
            for narrow in narrower where narrow <= area.width {
                let tall = height(narrow)
                for side in sides {
                    let edge = point.x + (halfHead.width + gap) * (side == .left ? -1 : 1), x = side == .left ? edge - narrow : edge
                    let tops = [head - tall / 2] + around.taken.map { $0.maxY + 8 }.sorted { abs($0 + tall / 2 - head) < abs($1 + tall / 2 - head) }
                    for top in tops where top <= head - corner && top + tall >= head + corner {
                        all.append(BubblePlacement(rect: CGRect(x: x, y: top, width: narrow, height: tall), side: side, tail: CGPoint(x: edge, y: head)))
                    }
                }
            }
        }
        return all + columns(around, wide).map { x in
            let rect = CGRect(x: x, y: around.ground + gap + 4, width: wide, height: tall)
            return BubblePlacement(rect: rect, side: .below, tail: around.isNote ? nil : CGPoint(x: along(point.x, rect.minX, rect.maxX), y: rect.minY))
        }
    }

    /// Left edges that keep the tail under the words. The nearest to the middle first, and then those just clear of what is taken.
    private static func columns(_ around: Surroundings, _ wide: CGFloat) -> [CGFloat] {
        let area = around.area, middle = around.point.x - wide / 2, reach = wide / 2 - corner
        let still = { (x: CGFloat) in min(max(x, area.minX), area.maxX - wide) }
        let beside = around.taken.flatMap { [$0.minX - 8 - wide, $0.maxX + 8] }.filter { abs($0 - middle) <= reach && still($0) == $0 }
        return [still(middle)] + beside.sorted { abs($0 - middle) < abs($1 - middle) }
    }

    private static func along(_ x: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat { min(max(x, low + corner), high - corner) }

    /// How much of the words, or of what is behind them, would be hidden.
    private static func hidden(_ rect: CGRect, _ around: Surroundings) -> CGFloat {
        func share(_ other: CGRect) -> CGFloat {
            let both = rect.intersection(other)
            return both.isNull ? 0 : both.width * both.height
        }
        return rect.width * rect.height - share(around.area) + around.taken.reduce(share(around.miner)) { $0 + share($1) }
    }
}
