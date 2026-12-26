import Foundation
import Synchronization

/// A point in drawing units: x right, y down. `Puppet.unitsPerTile` of them make one tile.
typealias Point = SIMD2<Double>

let degrees = Double.pi / 180

func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
func lerp(_ a: Point, _ b: Point, _ t: Double) -> Point { a + (b - a) * t }
func clamp(_ x: Double, _ low: Double = 0, _ high: Double = 1) -> Double { min(max(x, low), high) }
func length(_ p: Point) -> Double { (p.x * p.x + p.y * p.y).squareRoot() }

/// 0 below `low`, 1 above `high`, and a smooth rise between.
func ramp(_ low: Double, _ high: Double, _ x: Double) -> Double {
    let t = clamp((x - low) / (high - low))
    return t * t * (3 - 2 * t)
}

/// Turns a point about the origin. Positive angles go clockwise on screen.
func turned(_ p: Point, _ angle: Double) -> Point { Turn(angle)(p) }

/// The same for many points.
struct Turn {
    private let c: Double, s: Double
    init(_ angle: Double) { (c, s) = (cos(angle), sin(angle)) }
    func callAsFunction(_ p: Point) -> Point { Point(p.x * c - p.y * s, p.x * s + p.y * c) }
}

/// How far a value moves toward its goal in `dt`, the same at any frame rate.
func share(_ rate: Double, _ dt: Double) -> Double { 1 - exp(-rate * dt) }

/// A damped spring. `damping` 1 settles without overshoot; less swings.
struct Spring {
    let speed: Double
    let damping: Double
    var value = 0.0
    var velocity = 0.0

    init(hertz: Double, damping: Double) {
        speed = 2 * .pi * hertz
        self.damping = damping
    }

    mutating func step(toward goal: Double = 0, _ dt: Double) {
        velocity += (speed * speed * (goal - value) - 2 * damping * speed * velocity) * dt
        value += velocity * dt
    }
}

/// A point that follows a goal with some weight, and settles without overshoot.
struct Follower {
    private(set) var place = Point.zero
    private var speed = Point.zero
    private var isSet = false

    mutating func step(toward goal: Point, hertz: Double = 3.6, _ dt: Double) {
        guard isSet else { (place, isSet) = (goal, true); return }
        let rate = 2 * .pi * hertz
        speed += ((goal - place) * (rate * rate) - speed * (2 * rate)) * dt
        place += speed * dt
    }
}

/// Reads an SVG path of absolute M, C, L and Z commands into points.
func outline(_ path: String, origin: Point = .zero, scale: Double = 1, detail: Int = 7) -> [Point] {
    var points: [Point] = []
    var numbers: [Double] = []
    var command: Character = "M"
    var text = ""

    func endNumber() {
        guard !text.isEmpty else { return }
        guard let number = Double(text) else { preconditionFailure("Bad number \(text) in a drawing") }
        numbers.append(number)
        text = ""
        let needed = command == "C" ? 6 : 2
        guard numbers.count == needed else { return }
        let p = stride(from: 0, to: needed, by: 2).map { (Point(numbers[$0], numbers[$0 + 1]) - origin) * scale }
        numbers = []
        guard command == "C", let start = points.last else { return points.append(p[0]) }
        for i in 1...detail {
            let t = Double(i) / Double(detail), u = 1 - t
            points.append(start * (u * u * u) + p[0] * (3 * u * u * t) + p[1] * (3 * u * t * t) + p[2] * (t * t * t))
        }
    }
    for character in path {
        switch character {
        case "M", "C", "L", "Z": endNumber(); command = character
        case ",", " ": endNumber()
        case "-": endNumber(); text = "-"
        default: text.append(character)
        }
    }
    endNumber()
    // A closed path that returns to its start would leave a corner with no direction.
    if points.count > 2, let first = points.first, let last = points.last, length(first - last) < 0.01 { points.removeLast() }
    return points
}

func ellipse(_ center: Point, _ rx: Double, _ ry: Double, detail: Int = 18) -> [Point] {
    let size = Point(rx, ry)
    return (detail < circles.count ? circles[detail] : circle(detail)).map { center + size * $0 }
}
private func circle(_ detail: Int) -> [Point] {
    (0..<detail).map { i in
        let a = 2 * .pi * Double(i) / Double(detail)
        return Point(cos(a), sin(a))
    }
}
/// Points round a circle for each number of them, because eyes, buttons and dots ask for the same few in every frame.
private let circles = (0..<48).map(circle)

/// A width along a ribbon that is the same in every frame, worked out once for each number of steps.
struct Profile: Sendable {
    private let steps: [[Double]]

    init(_ width: (Double) -> Double) {
        steps = (0..<48).map { count in (0...count).map { width(Double($0) / Double(max(count, 1))) } }
    }

    /// The widths for as many steps as `ribbon` takes along this part of a line.
    func widths(_ line: [Point], from: Double = 0, to: Double = 1) -> (Double) -> Double {
        let last = Double(line.count - 1), count = Int(to * last) - Int(from * last), widths = steps[count]
        return { widths[Int(($0 * Double(count)).rounded())] }
    }
}

/// A smooth curve through all the points.
func smooth(_ points: [Point], detail: Int = 3) -> [Point] {
    var out: [Point] = []
    out.reserveCapacity(points.count * detail)
    let last = points.count - 1
    for i in 0..<last {
        let a = points[max(i - 1, 0)], b = points[i], c = points[i + 1], d = points[min(i + 2, last)]
        for j in 0..<detail {
            let t = Double(j) / Double(detail)
            let linear = (c - a) * t
            let square = (a * 2 - b * 5 + c * 4 - d) * (t * t)
            let cube = (b * 3 - a - c * 3 + d) * (t * t * t)
            out.append((b * 2 + linear + square + cube) * 0.5)
        }
    }
    out.append(points[last])
    return out
}

/// A soft bend from `a` to `b` past a joint, so that cloth creases without folding over itself.
func bend(_ a: Point, _ joint: Point, _ b: Point, fullness: Double, detail: Int = 14) -> [Point] {
    let control = joint + (joint - (a + b) * 0.5) * fullness
    return (0...detail).map { i in
        let t = Double(i) / Double(detail)
        return lerp(lerp(a, control, t), lerp(control, b, t), t)
    }
}

/// The two edges of a band along a line: down one side, then back up the other.
/// `width` and `shift` are read at 0 to 1 along the band. `from` and `to` cut out part of the line.
func ribbon(
    _ line: [Point], from: Double = 0, to: Double = 1,
    width: (Double) -> Double, shift: (Double) -> Double = { _ in 0 }
) -> [Point] {
    let last = line.count - 1
    let first = Int(from * Double(last)), end = Int(to * Double(last))
    let count = 2 * (end - first + 1)
    // Written into its place from both ends. Most of what is drawn passes through here, many times a frame.
    return [Point](unsafeUninitializedCapacity: count) { edges, filled in
        for i in first...end {
            let along = line[min(i + 1, last)] - line[max(i - 1, 0)]
            let normal = Point(-along.y, along.x) / (length(along) + 1e-6)
            let half = width(Double(i - first) / Double(max(end - first, 1))) / 2
            let middle = line[i] + normal * shift(Double(i) / Double(last))
            edges.initializeElement(at: i - first, to: middle + normal * half)
            edges.initializeElement(at: count - 1 - (i - first), to: middle - normal * half)
        }
        filled = count
    }
}

/// Bends a two-part limb so that its end reaches for `goal`. Returns the joint and the end.
func reach(from a: Point, to goal: Point, _ upper: Double, _ lower: Double, bend side: Double) -> (joint: Point, end: Point) {
    let gap = goal - a
    let distance = clamp(length(gap), abs(upper - lower) + 1, (upper + lower) * 0.998)
    let direction = gap / (length(gap) + 1e-6)
    let cosine = (upper * upper + distance * distance - lower * lower) / (2 * upper * distance)
    let angle = atan2(direction.y, direction.x) + side * acos(clamp(cosine, -1, 1))
    return (a + Point(cos(angle), sin(angle)) * upper, a + direction * distance)
}

/// Cuts a simple outline into triangles by clipping ears.
func triangulate(_ points: [Point]) -> [Int] {
    func cross(_ a: Point, _ b: Point, _ c: Point) -> Double { (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) }
    var left = Array(points.indices)
    let area = points.indices.reduce(0.0) { sum, i in
        let a = points[i], b = points[(i + 1) % points.count]
        return sum + a.x * b.y - b.x * a.y
    }
    if area < 0 { left.reverse() }
    var out: [Int] = []
    var start = 0
    while left.count > 3 {
        let n = left.count
        let ear = (0..<n).map { ($0 + start) % n }.first { i in
            let (a, b, c) = (points[left[(i + n - 1) % n]], points[left[i]], points[left[(i + 1) % n]])
            guard cross(a, b, c) > 1e-9 else { return false }
            return !left.contains { k in
                let p = points[k]
                guard p != a, p != b, p != c else { return false }
                return cross(a, b, p) >= 0 && cross(b, c, p) >= 0 && cross(c, a, p) >= 0
            }
        } ?? start % n
        out += [left[(ear + n - 1) % n], left[ear], left[(ear + 1) % n]]
        left.remove(at: ear)
        start = ear
    }
    return out + left
}

/// A drawing cut into triangles once. Moving its points keeps the same triangles.
struct Shape: Sendable {
    let points: [Point]
    let triangles: [Int]
    init(_ points: [Point]) {
        self.points = points
        triangles = triangulate(points)
    }
    init(_ path: String, origin: Point = .zero, scale: Double = 1) {
        self.init(outline(path, origin: origin, scale: scale))
    }

    private static let shapes = Mutex<[UnsafePointer<UInt8>: Shape]>([:])

    /// For a drawing written down where it is used. It is read and cut the first time only, because doing that in every frame is slow.
    static func kept(_ path: StaticString) -> Shape {
        shapes.withLock { shapes in
            if let shape = shapes[path.utf8Start] { return shape }
            let shape = Shape(path.description)
            shapes[path.utf8Start] = shape
            return shape
        }
    }
}

/// Down one edge and back up the other, in one list.
func joined(_ left: [Point], _ right: [Point]) -> [Point] {
    var out: [Point] = []
    out.reserveCapacity(left.count + right.count)
    out += left
    out += right.reversed()
    return out
}
