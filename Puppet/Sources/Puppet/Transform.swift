import Foundation

public struct Point: Sendable, Equatable {
    public var x, y: Double
    public init(_ x: Double, _ y: Double) { self.x = x; self.y = y }
}

/// Moves, turns and scales a point: x' = ax + cy + tx, y' = bx + dy + ty.
struct Transform: Sendable {
    var a, b, c, d, tx, ty: Double

    init(x: Double, y: Double, degrees: Double, scaleX: Double = 1, scaleY: Double = 1) {
        let r = degrees * .pi / 180
        (a, b) = (cos(r) * scaleX, sin(r) * scaleX)
        (c, d) = (-sin(r) * scaleY, cos(r) * scaleY)
        (tx, ty) = (x, y)
    }

    private init(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ tx: Double, _ ty: Double) {
        (self.a, self.b, self.c, self.d, self.tx, self.ty) = (a, b, c, d, tx, ty)
    }

    static func * (m: Transform, n: Transform) -> Transform {
        let t = m * Point(n.tx, n.ty)
        return Transform(
            m.a * n.a + m.c * n.b, m.b * n.a + m.d * n.b,
            m.a * n.c + m.c * n.d, m.b * n.c + m.d * n.d, t.x, t.y)
    }

    static func * (m: Transform, p: Point) -> Point {
        Point(m.a * p.x + m.c * p.y + m.tx, m.b * p.x + m.d * p.y + m.ty)
    }

    var inverse: Transform {
        let k = 1 / (a * d - b * c)
        return Transform(d * k, -b * k, -c * k, a * k, (c * ty - d * tx) * k, (b * tx - a * ty) * k)
    }

    /// Turns around its own origin without moving it.
    mutating func turn(by r: Double) {
        let (s, k) = (sin(r), cos(r))
        (a, b) = (a * k - b * s, a * s + b * k)
        (c, d) = (c * k - d * s, c * s + d * k)
    }
}
