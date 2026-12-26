import Foundation
import GameCore
import Scenery

/// 0 before the start and 1 after the end, with a soft start and stop.
func ease(_ t: Double, _ start: Double, _ end: Double) -> Float {
    let part = min(max((t - start) / (end - start), 0), 1)
    return Float(part * part * (3 - 2 * part))
}

func mix(_ a: Float, _ b: Float, _ t: Float) -> Float { a + (b - a) * t }
func mix(_ a: SIMD2<Float>, _ b: SIMD2<Float>, _ t: Float) -> SIMD2<Float> { a + (b - a) * t }

/// 1 in the middle of a cut and 0 at both sides of it, for the paper that hides it.
func blink(_ t: Double, at cut: Double, _ half: Double) -> Float { Float(max(0, 1 - abs(t - cut) / half)) }

/// The same number from 0 to 1 every time, for small differences between things.
func roll(_ a: Int, _ b: Int = 0) -> Float {
    var h = UInt64(bitPattern: Int64(a &* 73_856_093 ^ b &* 19_349_663 &+ 83_492_791)) &* 0x9E37_79B9_7F4A_7C15
    h ^= h >> 29
    h &*= 0xBF58_476D_1CE4_E5B9
    h ^= h >> 32
    return Float(h & 0xFFFFFF) / 16_777_216
}

/// What the camera has to show. The screen's shape decides how much more is seen around it.
struct Shot: Sendable {
    var middle: SIMD2<Float>
    /// Tiles from side to side and from top to bottom that must be in the picture.
    var box: SIMD2<Float>
    /// Where the room goes that a tall screen has left over: 0 for as much above as below, and 1 for all of it above.
    var up: Float

    init(_ x: Float, _ y: Float, _ width: Float, _ height: Float, up: Float = 0) { (middle, box, self.up) = (SIMD2(x, y), SIMD2(width, height), up) }

    func to(_ other: Shot, _ t: Float) -> Shot {
        let middle = mix(middle, other.middle, t)
        // Sizes change by the same share each moment, which looks steady.
        let box = SIMD2(self.box.x * pow(other.box.x / self.box.x, t), self.box.y * pow(other.box.y / self.box.y, t))
        return Shot(middle.x, middle.y, box.x, box.y, up: mix(up, other.up, t))
    }

    /// The camera for a screen in points. It never looks past the sides of the mountain, or past the ends of the street above it.
    func camera(_ screen: SIMD2<Float>) -> (view: View, tile: Float) {
        let tile = min(screen.x / box.x, screen.y / box.y), reach = screen / tile / 2
        let sides: ClosedRange<Float> = middle.y < 0 ? -40...80 : 0...40, room = (sides.upperBound - sides.lowerBound) / 2 - reach.x
        let x = min(max(middle.x, 20 - max(0, room)), 20 + max(0, room))
        return (View(camera: SIMD2(x, middle.y - up * max(0, reach.y - box.y / 2)), reach: reach), tile)
    }

    /// How the game itself looks at a player. Must match `GameView.drawScene`.
    static func play(_ feet: Vec2, _ screen: SIMD2<Float>) -> Shot {
        let tile = playTile(screen), box = screen / tile
        return Shot(Float(feet.x), View.row(feet: Float(feet.y), reach: box.y / 2), box.x, box.y)
    }
}

/// The side of a tile in points while playing. A bigger screen mostly shows more of the world. Only a low one has smaller tiles,
/// or the ground and the ceiling would not fit, and an iPad, held further away, has somewhat bigger ones: about 13 across its
/// short side on the 11-inch and 14 on the 13-inch, where a phone has 8.
public func playTile(_ screen: SIMD2<Float>) -> Float {
    screen.y < 500 ? 48 : min(max((min(screen.x, screen.y) / 13).rounded(), 56), 72)
}
