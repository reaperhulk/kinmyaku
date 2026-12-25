import Foundation

extension Mesh {
    /// Moves a finished drawing, for the hops and leaps of the story scenes.
    /// - Parameters:
    ///   - point: the place that the turn and the size are measured from, in tiles.
    ///   - shift: how far to carry it, in tiles.
    ///   - angle: in radians, clockwise.
    public mutating func move(about point: SIMD2<Float>, by shift: SIMD2<Float>, angle: Float = 0, size: Float = 1) {
        let (c, s) = (cos(angle), sin(angle))
        func turned(_ v: SIMD2<Float>) -> SIMD2<Float> { SIMD2(v.x * c - v.y * s, v.x * s + v.y * c) }
        for i in vertices.indices {
            vertices[i].position = point + shift + turned(vertices[i].position - point) * size
            vertices[i].offset = turned(vertices[i].offset)
        }
    }
}
