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
        static let find: Float = 0.4, steam: Float = 0.35, player: Float = 0.3, detail: Float = 0.2
    }

    static func shapes(for game: Game, player: SIMD2<Float>, columns: ClosedRange<Int>, rows: ClosedRange<Int>) -> [Shape] {
        var shapes: [Shape] = []
        for y in rows { for x in columns {
            guard let ore = game.world[x, y].ore, ore == .opal || ore == .pearl else { continue }
            shapes.append(Shape(.round, center: SIMD2(Float(x) + 0.5, Float(y) + 0.5), half: SIMD2(repeating: 0.24),
                                colour: Palette.ore(ore), depth: Depth.ore))
        } }
        addVentsAndFinds(game, to: &shapes)
        addPlayer(game.player, at: player, to: &shapes)
        shapes.sort { $0.depth > $1.depth }
        return shapes
    }

    private static func addVentsAndFinds(_ game: Game, to shapes: inout [Shape]) {
        for vent in game.world.vents where game.world.isSolid(vent.cell.x, vent.cell.y + 1) {
            let x = Float(vent.cell.x) + 0.5, floor = Float(vent.cell.y + 1)
            shapes.append(Shape(center: SIMD2(x, floor + 0.06), half: SIMD2(0.3, 0.08),
                                colour: Palette.ventCrack, depth: Depth.ore))
            guard vent.isBlowing(at: game.time) else { continue }
            let rise = Float((game.time * 5).truncatingRemainder(dividingBy: 0.8))
            for puff in 0..<5 {
                let up = Float(puff) * 0.8 + rise
                shapes.append(Shape(
                    .round, center: SIMD2(x + sin(up * 3) * 0.12, floor - up), half: SIMD2(repeating: 0.16 + up * 0.05),
                    colour: Palette.steam, depth: Depth.steam))
            }
        }
        for hidden in game.world.hidden {
            let feet = SIMD2(Float(hidden.cell.x) + 0.5, Float(hidden.cell.y + 1))
            let (colour, half): (SIMD3<Float>, SIMD2<Float>) = switch hidden.find {
            case .elara: (Palette.elara, SIMD2(0.32, 0.2))
            case .stamp: (Palette.stamp, SIMD2(0.18, 0.22))
            case .finn: (Palette.finn, SIMD2(0.2, 0.3))
            case .ability: (Palette.lamp, SIMD2(0.3, 0.2))
            }
            shapes.append(Shape(.round, center: feet - SIMD2(0, half.y), half: half,
                                colour: colour, depth: Depth.find))
        }
    }

    private static func addPlayer(_ player: Player, at feet: SIMD2<Float>, to shapes: inout [Shape]) {
        // Blink for a moment after being hurt.
        if player.invulnerable > 0, Int(player.invulnerable * 12) % 2 == 1 { return }
        let facing = Float(player.facing)
        func add(_ outline: Shape.Outline, _ x: Float, _ up: Float, _ half: SIMD2<Float>,
                 _ colour: SIMD3<Float>, _ depth: Float, tint: Float = 0.6) {
            shapes.append(Shape(outline, center: feet + SIMD2(x * facing, -up), half: half,
                                colour: colour, depth: depth, tint: tint, wear: 0.25))
        }
        add(.box, 0, 0.25, SIMD2(0.24, 0.25), Palette.coat, Depth.player)
        add(.box, -0.12, 0.5, SIMD2(0.18, 0.3), Palette.hair, Depth.player - 0.01)
        add(.box, -0.18, 0.46, SIMD2(0.04, 0.24), Palette.hairStreak, Depth.detail)
        add(.round, 0.05, 0.66, SIMD2(0.21, 0.21), Palette.skin, Depth.player - 0.02)
        add(.round, 0.3, 0.36, SIMD2(0.09, 0.09), Palette.lamp, Depth.detail, tint: 0)
    }
}
