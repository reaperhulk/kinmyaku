#if DEBUG || MEASURE
import Foundation
import GameCore
import Metal
import Puppets
import QuartzCore
import Scenery
import simd

/// Times the heaviest pictures the game can draw, prints the result and quits. Start the app with `-measure 1`.
/// The graphics time is only real on a phone; the simulator reports a far smaller one than the wait shows.
/// App/README.md says how to run it on a phone at full speed.
@MainActor
enum Measurement {
    private static let frames = 90
    private static let screens: [(name: String, pixels: SIMD2<Int>)] = [
        ("Pro Max", SIMD2(1320, 2868)), ("Duo open", SIMD2(2007, 2853)), ("Duo open, on its side", SIMD2(2853, 2007)),
    ]

    static func runIfAsked() async {
        guard UserDefaults.standard.bool(forKey: "measure") else { return }
        try? await Task.sleep(for: .seconds(1))
        let layer = CAMetalLayer()
        let renderer = Renderer(layer: layer)
        let game = Game(world: heavyWorld())
        print("milliseconds a frame, median and slowest 5%")
        for screen in screens {
            for isPaced in [true, false] {
                let name = "\(screen.name), \(isPaced ? "120 a second" : "flat out")"
                print(run(game, renderer, layer.device!, name, screen.pixels, isPaced: isPaced))
            }
        }
        print("measurement finished")
        exit(0)
    }

    /// Red Earth with a honeycomb of small caves and ore in every wall: the most edges, foam, shadows and shapes.
    private static func heavyWorld() -> World {
        var world = World(seed: 7)
        for y in 185..<235 {
            for x in 0..<world.width {
                let isOpen = (x + y / 3 * 2) % 5 < 2 && y % 3 != 0
                let rock: GameCore.Material = [.clay, .stone, .denseRock][(x + y) % 3]
                world[x, y] = isOpen ? Tile(.air) : Tile(rock, ore: (x * 7 + y) % 3 == 0 ? .amethyst : .copper)
            }
        }
        return world
    }

    private static func run(_ game: Game, _ renderer: Renderer, _ device: any MTLDevice, _ name: String,
                            _ pixels: SIMD2<Int>, isPaced: Bool) -> String {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm, width: pixels.x, height: pixels.y, mipmapped: false)
        descriptor.usage = .renderTarget
        descriptor.storageMode = .private
        let texture = device.makeTexture(descriptor: descriptor)!
        let points = SIMD2(Float(pixels.x), Float(pixels.y)) / 3
        let reach = points / Float(ScreenLayout.tileSize) / 2

        var building: [Double] = [], drawing: [Double] = [], waiting: [Double] = []
        var shapeCount = 0, lampCount = 0
        var cast = Cast()
        var scenery = Scenery(game.world, sheets: Dictionary(uniqueKeysWithValues: SceneName.allCases.map { ($0, PartPages.sheet($0)) }))
        renderer.prepare(Scenery.sets(near: 210))
        var next = CACurrentMediaTime()
        for index in 0..<frames + 10 {
            let time = Double(index) / 120
            let feet = SIMD2(20 + Float(sin(time)), 210 + Float(time))
            let camera = SIMD2(feet.x, feet.y - 0.44)

            let start = CACurrentMediaTime()
            cast.update(1 / 120, game, position: Vec2(Double(feet.x), Double(feet.y)), input: Input(move: Vec2(1, 0)), events: [],
                        reach: Vec2(Double(reach.x), Double(reach.y)))
            // Digging all the time, so the air is full of splashes and puffs.
            if index % 6 == 0 { scenery.handle(.broke(Cell(Int(feet.x) + 1, Int(feet.y)), .clay), player: feet, time: time) }
            scenery.update(game.world, player: feet, speed: 5, elapsed: 1 / 120)
            let picture = scenery.picture(game, View(camera: camera, reach: reach), time: time, blend: 1)
            var lamps = Lamps.list(for: game, feet: feet, lantern: SIMD2<Float>(cast.miner.lamp), brightness: 1, time: time, reach: reach, glows: picture.glows)
            lamps[0].radius = 11      // the best lamp with the charm that widens it
            for index in lamps.indices.dropFirst() { lamps[index].radius = 3 }
            let rows = Int((camera.y - reach.y).rounded(.down)) ... Int((camera.y + reach.y).rounded(.down))
            let shapes = SceneBuilder.shapes(
                for: game,
                columns: Int((camera.x - reach.x).rounded(.down)) ... Int((camera.x + reach.x).rounded(.down)),
                rows: rows)
            let frame = Frame(
                uniforms: FrameUniforms(
                    play: SIMD4(0, 0, points.x, points.y), stick: SIMD4(90, points.y - 120, 110, points.y - 120),
                    jump: SIMD4(points.x - 70, points.y - 100, Float(ScreenLayout.jumpRadius), 1),
                    size: points, camera: camera, scale: 3, tile: Float(ScreenLayout.tileSize), stickVisible: 1),
                map: GroundMap(game.world, cuts: FreshCuts(), at: time, rows: rows), lamps: lamps,
                scenery: picture, shapes: shapes, figures: cast.figures, time: time)
            let built = CACurrentMediaTime() - start
            let drawn = renderer.measure(frame, into: texture)
            let waited = CACurrentMediaTime() - start - built

            // The first few frames load things.
            if index >= 10 { building.append(built); drawing.append(drawn); waiting.append(waited) }
            (shapeCount, lampCount) = (shapes.count + picture.instances.count, lamps.count)
            if isPaced {
                next = max(next + 1 / 120, CACurrentMediaTime())
                Thread.sleep(forTimeInterval: next - CACurrentMediaTime())
            }
        }
        return "\(name): \(lampCount) lamps, \(shapeCount) parts, building \(summary(building)), graphics \(summary(drawing)), "
            + "from sending to finished \(summary(waiting))"
    }

    private static func summary(_ seconds: [Double]) -> String {
        let sorted = seconds.sorted()
        return String(format: "%.2f / %.2f", sorted[sorted.count / 2] * 1000, sorted[sorted.count * 95 / 100] * 1000)
    }
}
#endif
