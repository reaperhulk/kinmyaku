import CoreGraphics
import GameCore
import simd

/// One flat shape in the world pass. Must match `Shape` in Shaders.metal.
struct Shape: Equatable {
    enum Outline: UInt32 { case box, round }

    var center: SIMD2<Float>
    var half: SIMD2<Float>
    var colour: SIMD4<Float>
    /// 0 is nearest the eye, 1 is farthest.
    var depth: Float
    var surface: UInt32
    var outline: UInt32
    var spare: Float = 0

    init(_ outline: Outline = .box, center: SIMD2<Float>, half: SIMD2<Float>,
         colour: SIMD3<Float>, depth: Float, surface: Surface) {
        self.center = center
        self.half = half
        self.colour = SIMD4(colour, 1)
        self.depth = depth
        self.surface = surface.rawValue
        self.outline = outline.rawValue
    }
}

/// Turns the game into shapes, in tiles, for whatever part of the world is on screen.
enum SceneBuilder {
    private enum Depth {
        static let cave: Float = 0.9, building: Float = 0.8, tile: Float = 0.6, ore: Float = 0.5
        static let find: Float = 0.4, steam: Float = 0.35, player: Float = 0.3, detail: Float = 0.2
    }

    /// `blend` is how far the frame is between the last two steps, 0 to 1.
    static func shapes(for game: Game, player: SIMD2<Float>, blend: Double = 1, columns: ClosedRange<Int>,
                       rows: ClosedRange<Int>) -> [Shape] {
        var shapes: [Shape] = []
        shapes.reserveCapacity(columns.count * rows.count + 64)
        // A shaking boulder is still a tile, so draw it once, from the falling list.
        let shaking = Set(game.falling.filter { $0.shake > 0 }.map { Cell($0.x, Int($0.y)) })
        addTiles(game.world, columns, rows, skipping: shaking, to: &shapes)
        addBoulders(game, blend, to: &shapes)
        addVillage(game, to: &shapes)
        addVentsAndFinds(game, to: &shapes)
        addPlayer(game.player, at: player, to: &shapes)
        return shapes
    }

    private static func addTiles(_ world: World, _ columns: ClosedRange<Int>, _ rows: ClosedRange<Int>,
                                 skipping shaking: Set<Cell>, to shapes: inout [Shape]) {
        let seamTop = Layer.rows * Layer.allCases.count
        let half = SIMD2<Float>(repeating: 0.5)
        for y in rows {
            for x in columns {
                let tile = world[x, y]
                let center = SIMD2(Float(x) + 0.5, Float(y) + 0.5)
                if tile.material == .air || shaking.contains(Cell(x, y)) {
                    guard y >= 0 else { continue }
                    let wall = y >= seamTop ? Palette.seamWall : Palette.cave(Layer.at(depth: y))
                    shapes.append(Shape(center: center, half: half, colour: wall,
                                        depth: Depth.cave, surface: .cave))
                    continue
                }
                let wear = Float(tile.damage / (tile.material.toughness ?? 1))
                // A small steady change from tile to tile, so the grid can be read.
                let shade = 0.94 + 0.12 * Float((x &* 7 &+ y &* 13) & 3) / 3
                shapes.append(Shape(
                    tile.material == .boulder ? .round : .box, center: center, half: half,
                    colour: Palette.ground(tile.material) * shade * (1 - 0.5 * wear),
                    depth: Depth.tile, surface: Surface(tile.material)))
                if tile.material == .boulder {
                    shapes.append(Shape(center: center, half: half, colour: Palette.cave(Layer.at(depth: y)),
                                        depth: Depth.cave, surface: .cave))
                }
                if let ore = tile.ore {
                    shapes.append(Shape(.round, center: center, half: SIMD2(repeating: 0.24),
                                        colour: Palette.ore(ore), depth: Depth.ore, surface: Surface(ore)))
                }
            }
        }
    }

    private static func addBoulders(_ game: Game, _ blend: Double, to shapes: inout [Shape]) {
        for boulder in game.falling {
            let y = boulder.shake > 0 ? boulder.y : boulder.y - boulder.speed * Game.step * (1 - blend)
            let shake = boulder.shake > 0 ? Float(sin(game.time * 70)) * 0.05 : 0
            shapes.append(Shape(
                .round, center: SIMD2(Float(boulder.x) + 0.5 + shake, Float(y) + 0.5),
                half: SIMD2(repeating: 0.5), colour: Palette.ground(.boulder),
                depth: Depth.tile, surface: .boulder))
        }
    }

    private static func addVillage(_ game: Game, to shapes: inout [Shape]) {
        let middle = Float(game.world.width) / 2
        for (index, repair) in Repair.allCases.enumerated() {
            let mended = game.progress.repairs.contains(repair)
            let height: Float = mended ? 1.3 : 0.9
            shapes.append(Shape(
                center: SIMD2(middle + (Float(index) - 1.5) * 4, -height), half: SIMD2(1.2, height),
                colour: mended ? Palette.hutMended : Palette.hutBroken,
                depth: Depth.building, surface: .building))
        }
    }

    private static func addVentsAndFinds(_ game: Game, to shapes: inout [Shape]) {
        for vent in game.world.vents where game.world.isSolid(vent.cell.x, vent.cell.y + 1) {
            let x = Float(vent.cell.x) + 0.5, floor = Float(vent.cell.y + 1)
            shapes.append(Shape(center: SIMD2(x, floor + 0.06), half: SIMD2(0.3, 0.08),
                                colour: Palette.ventCrack, depth: Depth.ore, surface: .vent))
            guard vent.isBlowing(at: game.time) else { continue }
            let rise = Float((game.time * 5).truncatingRemainder(dividingBy: 0.8))
            for puff in 0..<5 {
                let up = Float(puff) * 0.8 + rise
                shapes.append(Shape(
                    .round, center: SIMD2(x + sin(up * 3) * 0.12, floor - up), half: SIMD2(repeating: 0.16 + up * 0.05),
                    colour: Palette.steam, depth: Depth.steam, surface: .steam))
            }
        }
        for hidden in game.world.hidden {
            let feet = SIMD2(Float(hidden.cell.x) + 0.5, Float(hidden.cell.y + 1))
            let (colour, half): (SIMD3<Float>, SIMD2<Float>) = switch hidden.find {
            case .elara: (Palette.elara, SIMD2(0.32, 0.2))
            case .stamp: (Palette.stamp, SIMD2(0.18, 0.22))
            case .finn: (Palette.finn, SIMD2(0.2, 0.3))
            }
            shapes.append(Shape(.round, center: feet - SIMD2(0, half.y), half: half,
                                colour: colour, depth: Depth.find, surface: .find))
        }
    }

    private static func addPlayer(_ player: Player, at feet: SIMD2<Float>, to shapes: inout [Shape]) {
        // Blink for a moment after being hurt.
        if player.invulnerable > 0, Int(player.invulnerable * 12) % 2 == 1 { return }
        let facing = Float(player.facing)
        func add(_ outline: Shape.Outline, _ x: Float, _ up: Float, _ half: SIMD2<Float>,
                 _ colour: SIMD3<Float>, _ depth: Float, _ surface: Surface = .player) {
            shapes.append(Shape(outline, center: feet + SIMD2(x * facing, -up), half: half,
                                colour: colour, depth: depth, surface: surface))
        }
        add(.box, 0, 0.25, SIMD2(0.24, 0.25), Palette.coat, Depth.player)
        add(.box, -0.12, 0.5, SIMD2(0.18, 0.3), Palette.hair, Depth.player - 0.01)
        add(.box, -0.18, 0.46, SIMD2(0.04, 0.24), Palette.hairStreak, Depth.detail)
        add(.round, 0.05, 0.66, SIMD2(0.21, 0.21), Palette.skin, Depth.player - 0.02)
        add(.round, 0.3, 0.36, SIMD2(0.09, 0.09), Palette.lamp, Depth.detail, .lamp)
    }
}
