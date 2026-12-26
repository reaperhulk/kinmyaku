import Foundation

/// An arm or a leg: two straight bones with a real joint between them. Every character is drawn with it.
/// Places along a limb are numbers: 0 is the shoulder or hip, 1 the elbow or knee, and 2 the wrist or ankle.
/// Make it from points that are already where they belong on screen, so that widths are true.
struct Limb {
    let root: Point, joint: Point, end: Point
    private let upper: Point, lower: Point
    private let long: (upper: Double, lower: Double)
    /// How far the joint is bent, in radians: 0 for a straight limb. The sign says to which side.
    let bent: Double

    init(root: Point, joint: Point, end: Point) {
        (self.root, self.joint, self.end) = (root, joint, end)
        long = (length(joint - root), length(end - joint))
        upper = (joint - root) / (long.upper + 1e-6)
        lower = (end - joint) / (long.lower + 1e-6)
        bent = atan2(upper.x * lower.y - upper.y * lower.x, upper.x * lower.x + upper.y * lower.y)
    }

    /// The direction of the forearm or the shin, for the hand or the foot at its end.
    var angle: Double { atan2(lower.y, lower.x) }
    /// The same as a point one unit long.
    var way: Point { lower }

    /// The middle of the limb.
    func at(_ place: Double) -> Point {
        place < 1 ? lerp(root, joint, place) : lerp(joint, end, place - 1)
    }

    /// How wide a limb is along its length: fullest just below the hip, narrower at the knee, a calf, then a thin ankle.
    static func width(_ root: Double, _ joint: Double, _ end: Double, swell: Double = 0.08) -> (Double) -> Double {
        { place in
            if place < 1 { return lerp(root, joint, ramp(0, 1.05, place)) + swell * root * sin(.pi * clamp(place * 1.15)) }
            let t = place - 1
            return lerp(joint, end, ramp(0.05, 1, t)) + swell * 1.3 * joint * sin(.pi * clamp(t * 1.25))
        }
    }

    private static let cap = [80.0, 52, 24], arc = 6

    /// The two edges of a part of the limb, or of the cloth round it.
    /// The outside of the joint is round. The inside is one corner, and the edges never cross, even when the joint is closed.
    /// The same places always give the same number of points.
    /// - Parameters:
    ///   - cap: ends the part in a dome round its first point, for a shoulder or a hip.
    ///   - point: how much the elbow or knee stands out when it is bent.
    func cloth(from first: Double = 0, to last: Double = 2, cap: Bool = false, point: Double = 0.10, width: (Double) -> Double) -> Cloth {
        var out = Cloth()
        let turn = abs(bent), side = bent < 0 ? -1.0 : 1, sharp = tan((.pi - turn) / 2)
        // The inner edges meet this far from the joint.
        let half = width(1) / 2
        let corner = min(half * tan(min(turn, 3.1) / 2), min(long.upper, long.lower) * 0.92)
        let depth = min(corner * sharp, half * 3)
        func normal(_ way: Point) -> Point { Point(-way.y, way.x) }
        let inward = normal(turned(upper, bent / 2)) * side
        let inner = joint + inward * (turn < 1e-3 ? half : (corner * corner + depth * depth).squareRoot())

        func add(_ middle: Point, _ way: Point, _ half: Double, fromJoint: Double, _ place: Double) {
            let across = normal(way) * side
            // Slides out of the corner, because a thin wrist lies nearer to the bone than the corner does.
            let inside = lerp(inner, middle + across * min(half, max(fromJoint * sharp, 0)), ramp(corner, corner * 1.12 + 3, fromJoint))
            let outside = middle - across * half
            out.add(side > 0 ? outside : inside, side > 0 ? inside : outside, place)
        }
        if cap {
            let half = width(first) / 2, way = first < 1 ? upper : lower, middle = at(first)
            for angle in Self.cap {
                let back = sin(angle * degrees) * half
                out.add(middle - way * back - normal(way) * (cos(angle * degrees) * half), middle - way * back + normal(way) * (cos(angle * degrees) * half), first)
            }
        }
        let bends = first < 1 && last > 1
        if first < 1 {
            let stop = min(last, 1), count = max(2, Int(((stop - first) * 7).rounded()))
            for i in 0..<(bends ? count : count + 1) {
                let place = lerp(first, stop, Double(i) / Double(count))
                add(at(place), upper, width(place) / 2, fromJoint: (1 - place) * long.upper, place)
            }
        }
        if bends {
            for i in 0...Self.arc {
                let t = Double(i) / Double(Self.arc), way = turned(upper, bent * t)
                let outside = joint - normal(way) * side * (half * (1 + point * sin(.pi * t) * ramp(0.3, 1.6, turn)))
                out.add(side > 0 ? outside : inner, side > 0 ? inner : outside, 1 + (t - 0.5) * 0.02)
            }
        }
        if last > 1 {
            let start = max(first, 1), count = max(2, Int(((last - start) * 7).rounded()))
            for i in (bends ? 1 : 0)...count {
                let place = lerp(start, last, Double(i) / Double(count))
                add(at(place), lower, width(place) / 2, fromJoint: (place - 1) * long.lower, place)
            }
        }
        // Creases run from the inner corner into the cloth, longer the more it is bent.
        let into = -inward, reach = half * ramp(0.5, 1.8, turn)
        out.creases = [(-0.62, 0.9), (0.5, 1.2)].map { angle, long in
            [0, 0.5, 1].map { inner + turned(into, angle * (1 - 0.35 * $0)) * (reach * long * $0) }
        }
        out.fold = ramp(0.5, 1.1, turn)
        return out
    }

    /// Cloth or skin between two edges. `u` runs across it from -1 to 1 and `v` along it from 0 to 1.
    struct Cloth {
        private(set) var left: [Point] = [], right: [Point] = []
        private var places: [Double] = []
        fileprivate(set) var creases: [[Point]] = []
        fileprivate(set) var fold = 0.0

        /// Room for the longest limb, or three lists would grow point by point.
        fileprivate init() {
            left.reserveCapacity(28)
            right.reserveCapacity(28)
            places.reserveCapacity(28)
        }

        fileprivate mutating func add(_ left: Point, _ right: Point, _ place: Double) {
            self.left.append(left)
            self.right.append(right)
            places.append(place)
        }

        /// Down one side and back up the other, for `Mesh.band`.
        var edges: [Point] { joined(left, right) }

        func at(_ u: Double, _ v: Double) -> Point {
            let place = lerp(places[0], places[places.count - 1], v)
            let i = min(max((places.lastIndex { $0 <= place } ?? 0), 0), places.count - 2)
            let t = clamp((place - places[i]) / max(places[i + 1] - places[i], 1e-9))
            return lerp(lerp(left[i], left[i + 1], t), lerp(right[i], right[i + 1], t), (u + 1) / 2)
        }
    }
}

extension Mesh {
    /// Fills a part of a limb and draws its key line, and its creases if it is cloth.
    mutating func limb(_ cloth: Limb.Cloth, _ ink: Ink, line: Double = 1, creased: Bool = false) {
        band(cloth.edges, ink, line: line)
        if creased { creases(cloth) }
    }

    mutating func creases(_ cloth: Limb.Cloth) {
        for crease in cloth.creases { stroke(crease, .key, 0.7 * cloth.fold) }
    }
}
