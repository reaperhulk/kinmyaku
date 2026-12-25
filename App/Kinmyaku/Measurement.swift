#if DEBUG || MEASURE
import Foundation
import GameCore
import Metal
import Puppets
import QuartzCore
import Scenery
import Story
import simd

/// Times the heaviest pictures the game can draw, prints the result and quits. Start the app with `-measure 1`.
/// The graphics time is only real on a phone; the simulator reports a far smaller one than the wait shows.
/// App/README.md says how to run it on a phone at full speed.
@MainActor
enum Measurement {
    private static let frames = 90
    /// Seconds into the ending when the village comes alight.
    private static let night = 12.3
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
        for line in village(renderer, layer.device!) { print(line) }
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
        var partCount = 0, lampCount = 0
        var cast = Cast()
        var scenery = Scenery(game.world, sheets: Dictionary(uniqueKeysWithValues: SceneName.allCases.map { ($0, PartPages.sheet($0)) }), digging: PartPages.digging())
        renderer.prepare(scenery.sets(near: 210))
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
            let frame = Frame(
                uniforms: FrameUniforms(
                    play: SIMD4(0, 0, points.x, points.y), size: points, camera: camera, scale: 3, tile: Float(ScreenLayout.tileSize)),
                map: GroundMap(game.world, cuts: FreshCuts(), at: time, rows: rows), lamps: lamps,
                scenery: picture, figures: cast.figures, time: time)
            let built = CACurrentMediaTime() - start
            let drawn = renderer.measure(frame, into: texture)
            let waited = CACurrentMediaTime() - start - built

            // The first few frames load things.
            if index >= 10 { building.append(built); drawing.append(drawn); waiting.append(waited) }
            (partCount, lampCount) = (picture.instances.count, lamps.count)
            if isPaced {
                next = max(next + 1 / 120, CACurrentMediaTime())
                Thread.sleep(forTimeInterval: next - CACurrentMediaTime())
            }
        }
        return "\(name): \(lampCount) lamps, \(partCount) parts, building \(summary(building)), graphics \(summary(drawing)), "
            + "from sending to finished \(summary(waiting))"
    }

    /// The mended village as it is played, at the festival in the snow, which is the most it can hold, the night of fireworks at the end of the story, and how long a skip holds up the picture.
    private static func village(_ renderer: Renderer, _ device: any MTLDevice) -> [String] {
        let sheets = Dictionary(uniqueKeysWithValues: SceneName.allCases.map { ($0, PartPages.sheet($0)) })
        var game = Game(world: World(seed: 7))
        // Everything mended, in the words of a saved game.
        let data = try! JSONEncoder().encode(game)
        var text = try! JSONSerialization.jsonObject(with: data) as! [String: Any]
        var progress = text["progress"] as! [String: Any]
        progress["repairs"] = Repair.allCases.map(\.rawValue)
        text["progress"] = progress
        game = try! JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: text))
        var lines: [String] = []

        for screen in screens {
            let points = SIMD2(Float(screen.pixels.x), Float(screen.pixels.y)) / 3
            let descriptor = MTLTextureDescriptor.texture2DDescriptor(
                pixelFormat: .bgra8Unorm, width: screen.pixels.x, height: screen.pixels.y, mipmapped: false)
            descriptor.usage = .renderTarget
            descriptor.storageMode = .private
            let texture = device.makeTexture(descriptor: descriptor)!

            let feet = SIMD2<Float>(20, 0), reach = points / Float(ScreenLayout.tileSize) / 2, camera = SIMD2(feet.x, feet.y - 0.44)
            var cast = Cast(), scenery = Scenery(game.world, sheets: sheets, digging: PartPages.digging(), skies: PartPages.skies()), building: [Double] = [], waiting: [Double] = []
            scenery.show(SkyState(.snow), atOnce: true)
            renderer.prepare(scenery.sets(near: camera.y, repairs: game.progress.repairs))
            for index in 0..<frames + 10 {
                let time = Double(index) / 120, start = CACurrentMediaTime()
                cast.update(1 / 120, game, position: Vec2(20, 0), input: Input(), events: [], reach: Vec2(Double(reach.x), Double(reach.y)))
                scenery.update(game.world, player: feet, speed: 0, elapsed: 1 / 120)
                let picture = scenery.picture(game, View(camera: camera, reach: reach), time: time, blend: 1)
                let lamps = Lamps.list(for: game, feet: feet, lantern: SIMD2<Float>(cast.miner.lamp), brightness: 1, time: time, reach: reach, glows: picture.glows)
                let rows = Int((camera.y - reach.y).rounded(.down)) ... Int((camera.y + reach.y).rounded(.down))
                let frame = Frame(uniforms: FrameUniforms(play: SIMD4(0, 0, points.x, points.y), size: points, camera: camera, scale: 3, tile: Float(ScreenLayout.tileSize)),
                                  map: GroundMap(game.world, cuts: FreshCuts(), at: time, rows: rows), lamps: lamps, scenery: picture, figures: cast.figures, time: time)
                let built = CACurrentMediaTime() - start
                _ = renderer.measure(frame, into: texture)
                if index >= 10 { building.append(built); waiting.append(CACurrentMediaTime() - start - built) }
            }
            lines.append("\(screen.name), festival in the snow: building \(summary(building)), from sending to finished \(summary(waiting))")

            var player = StoryPlayer(.ending, game, scenery, sheets: sheets)
            renderer.prepare(player.sets)
            while player.time < night { _ = player.update(1 / 60) }
            (building, waiting) = ([], [])
            // To the end of the unrolling, with the most in the sky.
            while player.time < night + 6 {
                let start = CACurrentMediaTime()
                _ = player.update(1 / 60)
                let story = player.frame(points)
                let frame = Frame(uniforms: FrameUniforms(play: SIMD4(0, 0, points.x, points.y), size: points, camera: story.view.camera, scale: 3, tile: story.tile),
                                  map: story.map, lamps: story.lamps, scenery: story.scenery, figures: story.figures, time: story.time)
                let built = CACurrentMediaTime() - start
                _ = renderer.measure(frame, into: texture)
                building.append(built)
                waiting.append(CACurrentMediaTime() - start - built)
            }
            lines.append("\(screen.name), night of the ending: building \(summary(building)), from sending to finished \(summary(waiting))")
        }

        for scene in [StoryScene.opening, .ending] {
            var player = StoryPlayer(scene, game, Scenery(game.world, sheets: sheets), sheets: sheets), longest = 0.0
            _ = player.skip()
            for _ in 0..<60 {
                let start = CACurrentMediaTime()
                _ = player.update(1 / 60)
                longest = max(longest, CACurrentMediaTime() - start)
            }
            lines.append(String(format: "skipping the \(scene): %.0f in one frame", longest * 1000))
        }
        return lines
    }

    private static func summary(_ seconds: [Double]) -> String {
        let sorted = seconds.sorted()
        return String(format: "%.2f / %.2f", sorted[sorted.count / 2] * 1000, sorted[sorted.count * 95 / 100] * 1000)
    }
}
#endif
