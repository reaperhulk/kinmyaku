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

/// Flat shapes for things that have no artwork yet, in tiles, farthest first. `Scenery` draws the rest.
enum SceneBuilder {
    private enum Depth {
        static let ore: Float = 0.5
        static let find: Float = 0.4
    }

    static func shapes(for game: Game, columns: ClosedRange<Int>, rows: ClosedRange<Int>) -> [Shape] {
        var shapes: [Shape] = []
        for y in rows { for x in columns {
            guard let ore = game.world[x, y].ore, ore == .opal || ore == .pearl else { continue }
            shapes.append(Shape(.round, center: SIMD2(Float(x) + 0.5, Float(y) + 0.5), half: SIMD2(repeating: 0.24),
                                colour: Palette.ore(ore), depth: Depth.ore))
        } }
        addFinds(game, to: &shapes)
        shapes.sort { $0.depth > $1.depth }
        return shapes
    }

    private static func addFinds(_ game: Game, to shapes: inout [Shape]) {
        for hidden in game.world.hidden {
            // Elara and Finn are drawn by `Cast`.
            switch hidden.find {
            case .elara, .finn: continue
            case .stamp, .ability: break
            }
            let feet = SIMD2(Float(hidden.cell.x) + 0.5, Float(hidden.cell.y + 1))
            let (colour, half): (SIMD3<Float>, SIMD2<Float>) = switch hidden.find {
            case .stamp: (Palette.stamp, SIMD2(0.18, 0.22))
            case .ability, .elara, .finn: (Palette.lamp, SIMD2(0.3, 0.2))
            }
            shapes.append(Shape(.round, center: feet - SIMD2(0, half.y), half: half,
                                colour: colour, depth: Depth.find))
        }
    }
}
