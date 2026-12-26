import Foundation

/// A hand as five fingers on a palm. Every shape has the same parts, so one shape can turn smoothly into another.
/// Drawn for an adult. The wrist is at 0,0, the fingers point along x, and the thumb is on the side of negative y.
struct Hand: Equatable {
    /// The thumb, then the four fingers, each from its root over the middle to its tip.
    private(set) var points: [Point]
    /// The spot of the hand that lies at the end of the arm.
    private(set) var middle: Point

    private init(_ thumb: [Point], _ fingers: [[Point]], middle: Point) {
        points = thumb + fingers.flatMap { $0 }
        self.middle = middle
    }

    /// Hanging, with the fingers a little curled.
    static let relaxed = Hand(
        [Point(3, -5), Point(10, -10.5), Point(18, -9.5)],
        [[Point(12, -5.2), Point(22, -6.5), Point(27, -11)], [Point(13, -1.8), Point(24.5, -3), Point(30, -8)],
         [Point(13, 1.8), Point(24, 1.6), Point(29.5, -3)], [Point(12, 5), Point(20.5, 6), Point(25, 2.6)]],
        middle: Point(5, 0))
    /// Spread, for a wave or a cheer.
    static let open = Hand(
        [Point(2, -5), Point(7, -13), Point(13, -19)],
        [[Point(12, -6.4), Point(21, -11), Point(29, -14.5)], [Point(13, -2.2), Point(24, -4), Point(34, -5.5)],
         [Point(13, 2.2), Point(23, 3.6), Point(32, 5.4)], [Point(12, 6), Point(19, 10), Point(25, 14)]],
        middle: Point(5, 0))
    /// Fingers together, for a pat, a stroke or a push.
    static let flat = Hand(
        [Point(3, -5), Point(10, -11), Point(18, -13)],
        [[Point(12, -5.6), Point(22, -6), Point(30, -4.5)], [Point(13, -1.9), Point(24, -2), Point(33, 0)],
         [Point(13, 1.9), Point(23, 2.2), Point(31.5, 4)], [Point(12, 5.6), Point(20, 6.2), Point(27, 7.6)]],
        middle: Point(5, 0))
    /// Closed round something that lies along y.
    static let grip = Hand(
        [Point(3, -6), Point(10, -11.5), Point(18, -9)],
        [[Point(9, -6.6), Point(14, -6.8), Point(18.5, -6.6)], [Point(9, -2.2), Point(15, -2.3), Point(20, -2.2)],
         [Point(9, 2.2), Point(15, 2.3), Point(19.5, 2.4)], [Point(9, 6.4), Point(13, 6.6), Point(17.5, 6.8)]],
        middle: Point(11, 0))

    /// One finger out, for showing somebody something.
    static let point = Hand(
        [Point(3, -6), Point(10, -11), Point(17, -8)],
        [[Point(12, -5.4), Point(23, -5.6), Point(34, -5)], [Point(10, -1.6), Point(16, -1.6), Point(20, -1.4)],
         [Point(10, 2.4), Point(15.5, 2.6), Point(19, 2.8)], [Point(9, 6.2), Point(13.5, 6.6), Point(17, 6.8)]],
        middle: Point(5, 0))

    func mixed(_ other: Hand, _ t: Double) -> Hand {
        // Most hands rest most of the time.
        if t == 0 { return self }
        var out = self
        for i in points.indices { out.points[i] = lerp(points[i], other.points[i], t) }
        out.middle = lerp(middle, other.middle, t)
        return out
    }

    private static let palm = [
        Point(-5, -5.4), Point(4, -8), Point(12, -8.8), Point(16, -6), Point(17, 0), Point(16, 6), Point(12, 8.6), Point(4, 7.6), Point(-5, 5.4)]
    private static let tip = [54.0, 18, -18, -54].map { Point(cos($0 * degrees), sin($0 * degrees)) }
    private static let widths = [6.4, 6.2, 6.4, 6.2, 5.6]

    /// - Parameters:
    ///   - end: the end of the arm.
    ///   - way: the direction of the fingers, one unit long.
    ///   - chubby: short round fingers, for a toddler.
    ///   - side: 1 or -1. Turns the hand over, which puts the thumb on the other side.
    func draw(_ mesh: inout Mesh, at end: Point, way: Point, side: Double, size: Double = 1, chubby: Bool = false, _ skin: Ink) {
        let across = Point(-way.y, way.x) * side
        func move(_ p: Point) -> Point { end + (way * (p.x - middle.x) + across * (p.y - middle.y)) * size }
        // The outline of the whole hand first, then the parts, with a fine line between the fingers.
        // Small hands have finer lines, so that they stay light.
        let line = min(1.7, 0.2 + 1.45 * size), crease = chubby ? 0.26 : min(0.55, 0.5 * size)
        // Hands are small and there are many, so all of one is laid out in a single piece of memory: twelve points a finger, then the palm.
        let fingers = Self.widths.count, around = 12
        withUnsafeTemporaryAllocation(of: Point.self, capacity: fingers * around + Self.palm.count) { room in
            for i in 0..<fingers {
                let first = i * around
                let a = points[i * 3], short = chubby ? 0.72 : 1, c = lerp(a, points[i * 3 + 2], short)
                let b = lerp(a, points[i * 3 + 1], short) * 2 - (a + c) * 0.5
                func at(_ t: Double) -> Point { lerp(lerp(a, b, t), lerp(b, c, t), t) }
                let line = (a, at(0.35), at(0.7), c), half = Self.widths[i] / 2 * (chubby ? 1.22 : 1)
                // Four steps out along one side, a round tip, and four back.
                func side(_ step: Int, _ middle: Point, _ along: Point) {
                    let off = Point(-along.y, along.x) / (length(along) + 1e-6) * half
                    room.initializeElement(at: first + step, to: move(middle + off))
                    room.initializeElement(at: first + 11 - step, to: move(middle - off))
                }
                side(0, line.0, line.1 - line.0)
                side(1, line.1, line.2 - line.0)
                side(2, line.2, line.3 - line.1)
                side(3, line.3, line.3 - line.2)
                let last = line.3 - line.2, on = last / (length(last) + 1e-9) * half, over = Point(-on.y, on.x)
                for k in Self.tip.indices { room.initializeElement(at: first + 4 + k, to: move(line.3 + on * Self.tip[k].x + over * Self.tip[k].y)) }
            }
            for i in Self.palm.indices { room.initializeElement(at: fingers * around + i, to: move(Self.palm[i])) }
            func finger(_ i: Int) -> Points { Points(rebasing: room[i * around..<(i + 1) * around]) }
            let palm = Points(rebasing: room[(fingers * around)...])
            mesh.stroke(palm, .key, line, closed: true)
            for i in 0..<fingers { mesh.stroke(finger(i), .key, line, closed: true) }
            mesh.round(palm, skin, line: 0)
            // The thumb lies over the fingers.
            for i in 1...fingers {
                let digit = finger(i % fingers)
                mesh.round(digit, skin, line: 0)
                mesh.stroke(digit, .key, crease)
            }
        }
    }
}

/// Carries a hand to where it should be the way an arm does: round the shoulder, past the front of the body,
/// and never faster than an arm can move.
struct Swing {
    private(set) var angle = 0.0, reach = 0.0
    private var isSet = false

    /// Both points are measured from the shoulder, facing right.
    mutating func follow(_ goal: Point, quick: Double, _ dt: Double) -> Point {
        let far = length(goal), wanted = atan2(goal.y, goal.x)
        guard isSet else {
            (angle, reach, isSet) = (wanted, far, true)
            return goal
        }
        var gap = (wanted - angle).remainder(dividingBy: 2 * .pi)
        // A long way round goes past the front, because an arm cannot go past the back.
        let halfway = angle + gap / 2
        if abs(gap) > 2.3, cos(halfway) < 0 { gap -= (gap < 0 ? -1 : 1) * 2 * .pi }
        let pull = share(lerp(38, 400, quick), dt), most = lerp(19, 90, quick) * dt
        angle += clamp(gap * pull, -most, most)
        reach += clamp((far - reach) * pull, -most * 120, most * 120)
        return Point(cos(angle), sin(angle)) * reach
    }
}
