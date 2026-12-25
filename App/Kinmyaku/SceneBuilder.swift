import CoreGraphics
import GameCore
import simd

/// One flat stand-in shape. Must match `Shape` in Shaders.metal.
struct Shape: Equatable {
    enum Outline: UInt32 { case box, round }

    var center: SIMD2<Float>
    var half: SIMD2<Float>
    var colour: SIMD4<Float>
    /// 0 is nearest the eye, 1 is farthest.
    var depth: Float
    var outline: UInt32
    /// 1 prints it as worn as the rock around it, 0 clean.
    var wear: Float
    var spare: Float = 0

    init(_ outline: Outline = .box, center: SIMD2<Float>, half: SIMD2<Float>,
         colour: SIMD3<Float>, depth: Float, tint: Float = 0.8, wear: Float = 1) {
        self.center = center
        self.half = half
        self.colour = SIMD4(colour, tint)
        self.depth = depth
        self.outline = outline.rawValue
        self.wear = wear
    }
}

/// Flat shapes for hidden things that have no artwork yet. `Scenery` and `Cast` draw the rest.
enum SceneBuilder {
    static func shapes(for game: Game) -> [Shape] {
        game.world.hidden.compactMap { hidden in
            let (colour, half): (SIMD3<Float>, SIMD2<Float>)
            switch hidden.find {
            case .stamp: (colour, half) = (Palette.stamp, SIMD2(0.18, 0.22))
            case .ability: (colour, half) = (Palette.lamp, SIMD2(0.3, 0.2))
            case .elara, .finn: return nil
            }
            let feet = SIMD2(Float(hidden.cell.x) + 0.5, Float(hidden.cell.y + 1))
            return Shape(.round, center: feet - SIMD2(0, half.y), half: half, colour: colour, depth: 0.4)
        }
    }
}
