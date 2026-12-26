#if DEBUG || MEASURE
import Foundation
import GameCore
import Metal
import Puppets
import QuartzCore
import Scenery
import Story
import UIKit
import simd

/// Times the game in the places that ask the most of it, prints the results and quits. Start the app with `-measure 1`.
/// The graphics time is only real on a phone; the simulator reports a far smaller one than the wait shows.
/// App/PERFORMANCE.md holds earlier results, and App/README.md says how to run it on a phone at full speed.
@MainActor
enum Measurement {
    private static let frames = 180
    /// Seconds into the ending when the village comes alight.
    private static let night = 12.3
    static let screens: [(name: String, pixels: SIMD2<Int>)] = [
        ("Pro Max", SIMD2(1320, 2868)), ("Duo open", SIMD2(2007, 2853)), ("Duo open, on its side", SIMD2(2853, 2007)),
    ]

    struct Place {
        let name: String
        let game: Game
        var sky = SkyState()
        /// Digging all the time, so the air is full of splashes and puffs, with the widest light there is.
        var isBusy = false
    }

    static let isAsked = UserDefaults.standard.bool(forKey: "measure") || isLab || keepsStills
    /// With `-soak` too, the play begins when this is over.
    private(set) static var isRunning = isAsked

    static func runIfAsked() async {
        guard isAsked, isRunning else { return }
        UIApplication.shared.isIdleTimerDisabled = true
        if isLab || keepsStills { return await runLab() }
        try? await Task.sleep(for: .seconds(2))
        let layer = CAMetalLayer(), device = MTLCreateSystemDefaultDevice()!
        Meters.say(String(format: "title after %.2f s, footprint %.0f MB, at most %.0f MB, graphics %.0f MB",
                     Meters.titleAge ?? .nan, Meters.footprint.now, Meters.footprint.peak, Double(device.currentAllocatedSize) / 1_048_576))
        let renderer = Renderer(layer: layer)
        let sheets = Dictionary(uniqueKeysWithValues: SceneName.allCases.map { ($0, PartPages.sheet($0)) })

        Meters.say("milliseconds a frame, median / slowest 5%, and allocations a frame")
        for screen in screens {
            for place in places() { await run(place, renderer, device, screen, sheets) }
            await ending(renderer, device, screen, sheets)
        }
        skips(sheets)
        Meters.say("measurement finished")
        if Soak.minutes > 0 { isRunning = false } else { exit(0) }
    }

    // MARK: Places

    static func places() -> [Place] {
        let world = World(seed: 7)
        var places = [
            Place(name: "festival in the snow", game: game(world, at: Vec2(20, 0)), sky: SkyState(.snow)),
            Place(name: "honeycomb", game: game(heavyWorld(), at: Vec2(20.5, 210)), isBusy: true),
        ]
        places += Layer.allCases.map { layer in Place(name: "cave in \(layer)", game: game(world, at: cave(in: layer, of: world))) }
        places.append(Place(name: "the Seam", game: game(world, at: Vec2(20, Double(LiftStop.seam.floor)))))
        return places
    }

    /// Everything mended, with her standing at `spot`, in the words of a saved game. Maybe with the best tools too.
    static func game(_ world: World, at spot: Vec2, hasTools: Bool = false, isParty: Bool = false) -> Game {
        var world = world
        if isParty { world.openNursery() }
        let data = try! JSONEncoder().encode(Game(world: world))
        var text = try! JSONSerialization.jsonObject(with: data) as! [String: Any]
        var progress = text["progress"] as! [String: Any], player = text["player"] as! [String: Any]
        progress["repairs"] = Repair.allCases.map(\.rawValue)
        if hasTools { progress["levels"] = Tool.allCases.flatMap { [$0.rawValue, $0.prices.count] as [Any] } }
        if isParty {
            progress["crackers"] = 10_000
            progress["finds"] = try! JSONSerialization.jsonObject(with: JSONEncoder().encode([Find.finn]))
        }
        progress["reached"] = LiftStop.allCases.map(\.rawValue)
        player["position"] = ["x": spot.x, "y": spot.y]
        (text["progress"], text["player"]) = (progress, player)
        return try! JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: text))
    }

    /// The middle of the widest dry floor in the hand-made rooms of a layer.
    private static func cave(in layer: Layer, of world: World) -> Vec2 {
        var best = (width: 0, spot: Vec2(20, Double(layer.rawValue * Layer.rows + 30)))
        for room in world.rooms where Layer.at(depth: room.corner.y) == layer {
            for y in room.corner.y + 1..<room.corner.y + room.height {
                var width = 0
                for x in room.corner.x..<room.corner.x + room.width {
                    let isFloor = world.isSolid(x, y) && !world.isSolid(x, y - 1) && world.water(x, y - 1) == 0
                    width = isFloor ? width + 1 : 0
                    if width > best.width { best = (width, Vec2(Double(x) + 1 - Double(width) / 2, Double(y))) }
                }
            }
        }
        return best.spot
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

    // MARK: Runs

    /// The parts of a frame, in the order they are done.
    struct Times {
        var step: [Double] = [], cast: [Double] = [], scenery: [Double] = [], ground: [Double] = []
        var encoding: [Double] = [], graphics: [Double] = [], finished: [Double] = []
        var building: [Double] { step.indices.map { step[$0] + cast[$0] + scenery[$0] + ground[$0] + encoding[$0] } }
    }

    /// Everything that changes from frame to frame.
    struct Show {
        var game: Game, cast = Cast(), scenery: Scenery
        let place: Place, reach: SIMD2<Float>, points: SIMD2<Float>
        private var index = 0

        init(_ place: Place, _ points: SIMD2<Float>, _ sheets: [SceneName: PartSheet]) {
            (self.place, self.points, game) = (place, points, place.game)
            reach = points / Float(ScreenLayout.tileSize) / 2
            scenery = Scenery(place.game.world, sheets: sheets, digging: PartPages.digging(), skies: PartPages.skies(), seed: 7)
            scenery.show(place.sky, atOnce: true)
        }

        var row: Float { Float(game.player.position.y) }

        /// One frame as the game view makes it. `lap` hears about the end of each part.
        mutating func frame(_ lap: (WritableKeyPath<Times, [Double]>) -> Void) -> Frame {
            index += 1
            let time = Double(index) / 120
            // Up and down the floor, a second each way.
            let input = Input(move: Vec2(index / 120 % 2 == 0 ? 0.6 : -0.6, 0))
            let events = game.advance(input), position = game.player.position
            let feet = SIMD2(Float(position.x), Float(position.y)), camera = SIMD2(feet.x, View.row(feet: feet.y, reach: reach.y))
            lap(\.step)
            cast.update(1 / 120, game, position: position, input: input, events: events, reach: Vec2(Double(reach.x), Double(reach.y)),
                        seen: position.x - Double(reach.x) ... position.x + Double(reach.x))
            lap(\.cast)
            if place.isBusy, index % 6 == 0 { scenery.handle(.broke(Cell(Int(feet.x) + 1, Int(feet.y)), .clay), player: feet, time: time) }
            scenery.update(game.world, player: feet, speed: Float(game.player.velocity.x), elapsed: 1 / 120)
            let picture = scenery.picture(game, View(camera: camera, reach: reach), time: time, blend: 1)
            lap(\.scenery)
            var lamps = Lamps.list(for: game, feet: feet, lantern: SIMD2<Float>(cast.miner.lamp), brightness: 1, time: time, reach: reach, glows: picture.glows)
            if place.isBusy {
                lamps[0].radius = 11
                for index in lamps.indices.dropFirst() { lamps[index].radius = 3 }
            }
            let rows = Int((camera.y - reach.y).rounded(.down)) ... Int((camera.y + reach.y).rounded(.down))
            let frame = Frame(
                uniforms: FrameUniforms(play: SIMD4(0, 0, points.x, points.y), size: points, camera: camera, scale: 3, tile: Float(ScreenLayout.tileSize)),
                map: GroundMap(game.world, cuts: FreshCuts(), at: time, rows: rows), lamps: lamps, scenery: picture, figures: cast.figures, time: time)
            lap(\.ground)
            return frame
        }
    }

    private static func run(_ place: Place, _ renderer: Renderer, _ device: any MTLDevice, _ screen: (name: String, pixels: SIMD2<Int>),
                            _ sheets: [SceneName: PartSheet]) async {
        let texture = target(screen.pixels, device), points = SIMD2(Float(screen.pixels.x), Float(screen.pixels.y)) / 3
        var show = Show(place, points, sheets), times = Times(), parts = 0
        await load(show.scenery.sets(near: show.row, repairs: place.game.progress.repairs), renderer)
        var next = CACurrentMediaTime(), before = Meters.work
        for index in 0..<frames + 10 {
            if index == 10 { before = Meters.work }
            var last = CACurrentMediaTime()
            // The first few frames load things.
            func note(_ part: WritableKeyPath<Times, [Double]>, _ seconds: Double) { if index >= 10 { times[keyPath: part].append(seconds) } }
            let frame = show.frame { part in
                let now = CACurrentMediaTime()
                note(part, now - last)
                last = now
            }
            let drawn = renderer.measure(frame, into: texture)
            note(\.encoding, drawn.encoding)
            note(\.graphics, drawn.graphics)
            note(\.finished, CACurrentMediaTime() - last - drawn.encoding)
            parts = frame.scenery.instances.count
            next = max(next + 1 / 120, CACurrentMediaTime())
            pause(next - CACurrentMediaTime())
        }
        let after = Meters.work, millions = Double(frames) * 1_000_000
        // The same without any rest, so that the processor runs at full speed. Encoding is left out, as it waits for the graphics chip.
        let flatOut = (0..<200).map { _ in
            let start = CACurrentMediaTime()
            _ = show.frame { _ in }
            return CACurrentMediaTime() - start
        }
        // What stands around her is asked for five times a second, for its sounds.
        var sounds = SceneSounds()
        let hearing = (0..<100).map { _ in
            pause(0.004)
            let start = CACurrentMediaTime(), ear = SIMD2(Float(show.game.player.position.x), show.row - 0.5)
            _ = sounds.update(show.scenery.things(show.game, View(camera: ear, reach: SIMD2(9, 9))), listener: ear, isMoving: true,
                              gate: show.scenery.gate(at: ear), sky: show.scenery.skyState, elapsed: 0.2)
            return CACurrentMediaTime() - start
        }
        var made = (count: 0, bytes: 0)
        for _ in 0..<30 {
            autoreleasepool {
                let new = Meters.allocations { _ = renderer.measure(show.frame { _ in }, into: texture) }
                made = (made.count + new.count, made.bytes + new.bytes)
            }
        }
        Meters.say("\(screen.name), \(place.name): processor \(summary(times.building)) "
            + "(step \(summary(times.step)), cast \(summary(times.cast)), scenery \(summary(times.scenery)), ground \(summary(times.ground)), "
            + "encoding \(summary(times.encoding))), graphics \(summary(times.graphics)), from sending to finished \(summary(times.finished)), "
            + String(format: "%.1f million instructions, %.1f million cycles, ", (after.instructions - before.instructions) / millions, (after.cycles - before.cycles) / millions)
            + "without rest \(summary(flatOut)) before encoding, sounds \(summary(hearing)), \(parts) parts, \(made.count / 30) allocations of \(made.bytes / 30 / 1024) KB, " + memory(renderer))
    }

    /// The night of fireworks at the end of the story.
    private static func ending(_ renderer: Renderer, _ device: any MTLDevice, _ screen: (name: String, pixels: SIMD2<Int>),
                               _ sheets: [SceneName: PartSheet]) async {
        let texture = target(screen.pixels, device), points = SIMD2(Float(screen.pixels.x), Float(screen.pixels.y)) / 3
        let game = game(World(seed: 7), at: Vec2(20, 0))
        var player = StoryPlayer(.ending, game, Scenery(game.world, sheets: sheets, skies: PartPages.skies()), sheets: sheets)
        await load(player.sets, renderer)
        while player.time < night { _ = player.update(1 / 60) }
        var building: [Double] = [], finished: [Double] = []
        // To the end of the unrolling, with the most in the sky.
        while player.time < night + 6 {
            let start = CACurrentMediaTime()
            _ = player.update(1 / 60)
            let story = player.frame(points)
            let frame = Frame(uniforms: FrameUniforms(play: SIMD4(0, 0, points.x, points.y), size: points, camera: story.view.camera, scale: 3, tile: story.tile),
                              map: story.map, lamps: story.lamps, scenery: story.scenery, figures: story.figures, time: story.time)
            let built = CACurrentMediaTime() - start
            let drawn = renderer.measure(frame, into: texture)
            building.append(built + drawn.encoding)
            finished.append(CACurrentMediaTime() - start - built - drawn.encoding)
        }
        Meters.say("\(screen.name), night of the ending: processor \(summary(building)), from sending to finished \(summary(finished)), " + memory(renderer))
    }

    /// How long a skip holds up the picture.
    private static func skips(_ sheets: [SceneName: PartSheet]) {
        let game = game(World(seed: 7), at: Vec2(20, 0))
        for scene in [StoryScene.opening, .ending] {
            var player = StoryPlayer(scene, game, Scenery(game.world, sheets: sheets), sheets: sheets), longest = 0.0
            _ = player.skip()
            for _ in 0..<60 {
                let start = CACurrentMediaTime()
                _ = player.update(1 / 60)
                longest = max(longest, CACurrentMediaTime() - start)
            }
            Meters.say(String(format: "skipping the \(scene): %.0f in one frame", longest * 1000))
        }
    }

    /// Waits until everything is there. A picture that is missing is not drawn, and would make a place look cheap.
    static func load(_ sets: Set<SceneName>, _ renderer: Renderer) async {
        renderer.prepare(sets, GroundSet(), now: [], groundsWait: false)
        while !renderer.isReady(sets) { try? await Task.sleep(for: .milliseconds(20)) }
    }

    /// Really stops, as the game does between two frames, and lets nothing else run.
    static func pause(_ seconds: Double) { if seconds > 0 { Thread.sleep(forTimeInterval: seconds) } }

    static func target(_ pixels: SIMD2<Int>, _ device: any MTLDevice) -> any MTLTexture {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: pixels.x, height: pixels.y, mipmapped: false)
        descriptor.usage = .renderTarget
        descriptor.storageMode = .private
        return device.makeTexture(descriptor: descriptor)!
    }

    private static func memory(_ renderer: Renderer) -> String {
        let pictures = renderer.pictureMemory
        return String(format: "footprint %.0f MB, pictures %.0f MB, of them parts %.0f MB", Meters.footprint.now, pictures.all, pictures.parts)
    }

    private static func summary(_ seconds: [Double]) -> String {
        let sorted = seconds.sorted()
        return String(format: "%.2f / %.2f", sorted[sorted.count / 2] * 1000, sorted[sorted.count * 95 / 100] * 1000)
    }
}
#endif
