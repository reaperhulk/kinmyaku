import Foundation

/// A lock of hair or a strip of cloth. Its first point is held and the rest follow.
struct Chain {
    private let lengths: [Double]
    /// Where each link points when nothing moves, facing right.
    private let rest: [Double]
    private let stiffness: (root: Double, tip: Double)
    private let wind: Double
    private let seed: Double
    private(set) var points: [Point] = []
    private var before: [Point] = []

    /// Angles in degrees: 90 hangs straight down and 180 points backward.
    init(length: Double, links: Int, from: Double, to: Double, stiffness: (root: Double, tip: Double), wind: Double, seed: Double) {
        lengths = Array(repeating: length / Double(links), count: links)
        rest = (0..<links).map { lerp(from, to, pow(Double($0) / Double(links - 1), 0.7)) * degrees }
        self.stiffness = stiffness
        self.wind = wind
        self.seed = seed
    }

    /// Which way the link wants to go from the point before it, as long as the link.
    private func way(_ i: Int, tilt: Double, facing: Double, lift: Double = 0) -> Point {
        let angle = rest[i] + lift * (0.4 + 0.6 * Double(i) / Double(lengths.count)) + tilt * (1 - Double(i) / Double(lengths.count) * 0.8)
        return Point(cos(angle) * facing, sin(angle)) * lengths[i]
    }

    /// - Parameters:
    ///   - tilt: how far the part it grows from has turned.
    ///   - facing: 1 for right, -1 for left, and between while turning round.
    ///   - air: the wind it feels.
    ///   - stretch: lengthens it, for curls that bounce.
    ///   - water: 0 in air and 1 in water, where it floats up and drifts.
    mutating func step(root: Point, tilt: Double, facing: Double, air: Point, stretch: Double = 1, water: Double = 0, time: Double, _ dt: Double) {
        let n = lengths.count
        guard !points.isEmpty else {
            points = [root]
            for i in 0..<n { points.append(points[i] + way(i, tilt: tilt, facing: facing)) }
            before = points
            return
        }
        // Most of the body's own motion carries over, so that running streams the hair but does not tear it away.
        // A lift ride or waking in the village moves it whole.
        let moved = root - points[0]
        let carried = moved * (length(moved) > Puppet.unitsPerTile / 2 ? 1 : 0.9)
        points[0] = root
        before[0] = root
        for i in 1...n {
            let f = Double(i) / Double(n), link = Double(i)
            let gust = sin(time * 1.9 - link * 0.55 + seed) * 0.6 + sin(time * 3.1 - link * 0.8 + seed * 2.3) * 0.4
            let speed = (points[i] - before[i]) * lerp(0.965, 0.93, water)
            let force = Point(
                air.x * wind + gust * 260 * f * (1 + abs(air.x) / 900),
                1500 * (1 - water) + air.y * wind + gust * 40)
            before[i] = points[i] + carried
            points[i] += carried + speed + force * (dt * dt)
        }
        let lift = water * (1.15 + 0.3 * sin(time * 1.1 + seed))
        // Worked out once: only the points move from one round to the next.
        withUnsafeTemporaryAllocation(of: (way: Point, hold: Double, length: Double).self, capacity: n) { links in
            for i in 0..<n {
                links.initializeElement(at: i, to: (
                    way(i, tilt: tilt, facing: facing, lift: lift), lerp(stiffness.root, stiffness.tip, Double(i) / Double(n - 1)) * 0.4, lengths[i] * stretch))
            }
            points.withUnsafeMutableBufferPointer { points in
                for _ in 0..<5 {
                    var from = points[0]
                    for i in 0..<n {
                        let link = lerp(points[i + 1], from + links[i].way, links[i].hold) - from
                        from += link * (links[i].length / (length(link) + 1e-6))
                        points[i + 1] = from
                    }
                }
            }
        }
    }
}
