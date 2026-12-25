import Foundation

/// A place, a turn and a size: points inside a part of a body become points in the world.
struct Frame {
    var origin: Point
    var across = Point(1, 0), down = Point(0, 1)

    func callAsFunction(_ p: Point) -> Point { origin + across * p.x + down * p.y }
    func callAsFunction(_ x: Double, _ y: Double) -> Point { self(Point(x, y)) }

    /// A part that sits at a point of this one, turned clockwise as the creature sees it.
    func part(_ x: Double, _ y: Double, turn: Double = 0, wide: Double = 1, high: Double = 1) -> Frame {
        let (c, s) = (cos(turn), sin(turn))
        return Frame(origin: self(x, y), across: (across * c + down * s) * wide, down: (down * c - across * s) * high)
    }
}

/// A rounded, bending shape along a line: bodies, legs, tails, necks.
struct Tube {
    private(set) var left: [Point] = [], right: [Point] = []
    /// How far along the line each pair of points is, from 0 to 1.
    private var along: [Double] = []

    /// `widths` are spread evenly over the line, which is made smooth. The ends are round unless told otherwise.
    init(_ line: [Point], _ widths: [Double], in frame: Frame, detail: Int = 4, roundStart: Bool = true, roundEnd: Bool = true) {
        let spine = smooth(line, detail: detail), last = spine.count - 1
        func width(_ t: Double) -> Double {
            let k = t * Double(widths.count - 1), i = min(Int(k), widths.count - 2)
            return max(lerp(widths[i], widths[i + 1], ramp(0, 1, k - Double(i))), 0.5) / 2
        }
        func add(_ middle: Point, _ direction: Point, _ half: Double, _ t: Double) {
            let normal = Point(direction.y, -direction.x)
            left.append(frame(middle + normal * half))
            right.append(frame(middle - normal * half))
            along.append(t)
        }
        func direction(_ i: Int) -> Point {
            let d = spine[min(i + 1, last)] - spine[max(i - 1, 0)]
            return d / (length(d) + 1e-6)
        }
        let turns = [80.0, 55, 28].map { $0 * degrees }
        left.reserveCapacity(last + 7)
        right.reserveCapacity(last + 7)
        along.reserveCapacity(last + 7)
        if roundStart { for a in turns { add(spine[0] - direction(0) * width(0) * sin(a), direction(0), width(0) * cos(a), 0) } }
        for i in 0...last { add(spine[i], direction(i), width(Double(i) / Double(last)), Double(i) / Double(last)) }
        if roundEnd { for a in turns.reversed() { add(spine[last] + direction(last) * width(1) * sin(a), direction(last), width(1) * cos(a), 1) } }
    }

    /// The outline, down the upper side of a line that runs to the right and back along the lower side.
    var edges: [Point] { left + right.reversed() }

    /// A patch between two places along the shape and two places across it. 0 is the upper side.
    func patch(_ from: Double, _ to: Double, across top: Double = 0, _ bottom: Double = 1) -> [Point] {
        let picked = along.indices.filter { along[$0] >= from && along[$0] <= to }
        return picked.map { lerp(left[$0], right[$0], top) } + picked.reversed().map { lerp(left[$0], right[$0], bottom) }
    }

    /// A point on the shape.
    func point(_ t: Double, across a: Double) -> Point {
        let i = along.firstIndex { $0 >= t } ?? along.count - 1
        return lerp(left[i], right[i], a)
    }
}

/// A closed smooth outline through a few points.
func rounded(_ points: [Point], detail: Int = 4) -> [Point] {
    let n = points.count
    var out: [Point] = []
    out.reserveCapacity(n * detail)
    for i in 0..<n {
        let a = points[(i + n - 1) % n], b = points[i], c = points[(i + 1) % n], d = points[(i + 2) % n]
        for j in 0..<detail {
            let t = Double(j) / Double(detail)
            let square = (a * 2 - b * 5 + c * 4 - d) * (t * t), cube = (b * 3 - a - c * 3 + d) * (t * t * t)
            out.append((b * 2 + (c - a) * t + square + cube) * 0.5)
        }
    }
    return out
}

extension Mesh {
    mutating func tube(_ tube: Tube, _ ink: Ink, line: Double = 1) { band(tube.edges, ink, line: line) }

    /// Fills a patch of a tube. Draw the outline again afterwards with `outline`.
    mutating func patch(_ tube: Tube, _ from: Double, _ to: Double, across top: Double, _ bottom: Double, _ ink: Ink) {
        let edges = tube.patch(from, to, across: top, bottom)
        if edges.count >= 4 { band(edges, ink, line: 0) }
    }
    /// A band right across it.
    mutating func patch(_ tube: Tube, _ from: Double, _ to: Double, _ ink: Ink) { patch(tube, from, to, across: 0, 1, ink) }
    mutating func outline(_ tube: Tube, _ weight: Double = 1) { stroke(tube.edges, .key, weight, closed: true) }

    /// A smooth closed shape that can be seen whole from its middle.
    mutating func blob(_ points: [Point], _ ink: Ink, line: Double = 1, in frame: Frame) { round(rounded(points).map { frame($0) }, ink, line: line) }
    /// The same with corners.
    mutating func plate(_ points: [Point], _ ink: Ink, line: Double = 1, in frame: Frame) { round(points.map { frame($0) }, ink, line: line) }
    mutating func oval(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ ink: Ink, line: Double = 1, in frame: Frame, detail: Int = 16) {
        round(ellipse(Point(x, y), rx, ry, detail: detail).map { frame($0) }, ink, line: line)
    }
    mutating func line(_ points: [Point], _ ink: Ink = .key, _ weight: Double = 0.8, in frame: Frame) {
        stroke((points.count > 2 ? smooth(points) : points).map { frame($0) }, ink, weight)
    }

    /// A dark eye with a glint. Shut, it is a curved line.
    mutating func eye(_ x: Double, _ y: Double, _ size: Double, open: Double, look: Point = .zero, _ ink: Ink = .dark, in frame: Frame) {
        guard open > 0.2 else { return line([Point(x - size, y - 1), Point(x, y + size * 0.45), Point(x + size, y - 1)], .key, 0.9, in: frame) }
        oval(x, y, size * 0.86, size * open, ink, line: 0, in: frame, detail: 14)
        oval(x + size * (0.3 + 0.12 * look.x), y - size * (0.36 - 0.16 * look.y) * open, size * 0.3, size * 0.3 * open, .white, line: 0, in: frame, detail: 8)
    }
}
