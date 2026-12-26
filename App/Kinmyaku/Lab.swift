#if DEBUG || MEASURE
import Foundation
import GameCore
import Metal
import QuartzCore
import Scenery
import Story
import UIKit
import simd

/// Two ways to work on the shaders. `-lab 1` draws the same frames again and again without any rest, so that the graphics chip runs
/// at full speed, first whole and then without one layer at a time. What a frame then takes less is what the layer costs.
/// `-stills 1` keeps pictures of many places, scenes and skies, for App/compare.swift to hold against those of another version.
extension Measurement {
    static let isLab = UserDefaults.standard.bool(forKey: "lab"), keepsStills = UserDefaults.standard.bool(forKey: "stills")

    static func runLab() async {
        try? await Task.sleep(for: .seconds(2))
        let device = MTLCreateSystemDefaultDevice()!, renderer = Renderer(layer: CAMetalLayer())
        let sheets = Dictionary(uniqueKeysWithValues: SceneName.allCases.map { ($0, PartPages.sheet($0)) })
        if keepsStills { await stills(renderer, device, sheets) }
        if isLab { await layers(renderer, device, sheets) }
        Meters.say("lab finished")
        // The screen stays on, so that the next version can be installed and opened without unlocking the phone again.
        if !UserDefaults.standard.bool(forKey: "stay") { exit(0) }
        let cover = UIView(frame: CGRect(x: 0, y: 0, width: 3000, height: 3000)), label = UILabel(frame: CGRect(x: 40, y: 120, width: 300, height: 80))
        cover.backgroundColor = .black
        (label.text, label.textColor, label.numberOfLines) = ("Kinmyaku is being measured.\nSwipe up to stop.", .darkGray, 0)
        cover.addSubview(label)
        UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first?.addSubview(cover)
    }

    // MARK: Cost of the layers

    private static let steps: [(name: String, off: Renderer.Layers)] = [
        ("all", []), ("lamplight", .light), ("rock", .mountain), ("parts", .parts), ("figures", .figures), ("water", .water), ("wear", .wear),
    ]

    private static func layers(_ renderer: Renderer, _ device: any MTLDevice, _ sheets: [SceneName: PartSheet]) async {
        Meters.say("milliseconds a frame without rest, and what is saved without: \(steps.dropFirst().map(\.name).joined(separator: ", "))")
        for screen in screens.prefix(2) {
            let texture = target(screen.pixels, device)
            for (name, make) in scenes(screen.pixels, sheets, isShort: true) {
                let (frame, sets) = make()
                await load(sets, renderer)
                var times: [Double] = [], passes = ""
                for step in steps {
                    renderer.off = step.off
                    // Long enough for the graphics chip to come up to speed. The best of three, as the system may do something else in between.
                    let first = renderer.repeated(frame, into: texture, count: 20), count = Int(0.15 / first) + 1
                    if step.off.isEmpty { _ = renderer.repeated(frame, into: texture, count: 2 * count) }
                    times.append((0..<3).map { _ in renderer.repeated(frame, into: texture, count: count) }.min()! * 1000)
                    if step.off.isEmpty { passes = renderer.passTimes(frame, into: texture, after: count) }
                }
                renderer.off = []
                // As in the game: 120 a second, with rests.
                var paced: [Double] = [], next = CACurrentMediaTime()
                for _ in 0..<60 {
                    paced.append(renderer.measure(frame, into: texture).graphics)
                    next = max(next + 1 / 120, CACurrentMediaTime())
                    pause(next - CACurrentMediaTime())
                }
                let saved = times.dropFirst().map { String(format: "%.2f", times[0] - $0) }.joined(separator: " | ")
                Meters.say(String(format: "\(screen.name) | \(name) | %.2f | ", times[0]) + saved
                    + String(format: " | at 120 a second %.2f | ", paced.sorted()[paced.count / 2] * 1000) + passes)
            }
        }
        // What each flourish costs, where it shows.
        for flourish in Flourish.allCases {
            let texture = target(screens[0].pixels, device)
            var best = (name: "", cost: 0.0, whole: 0.0)
            for (index, one) in places().enumerated() {
                let sky: [SkyName] = index == 0 ? [.night, .dusk, .dawn] : [.day]
                for name in sky {
                    let place = index == 0 ? Place(name: "village \(name)", game: one.game, sky: SkyState(name)) : one
                    let points = SIMD2(Float(screens[0].pixels.x), Float(screens[0].pixels.y)) / 3
                    var times: [Double] = []
                    for isOn in [true, false] {
                        var show = Show(place, points, sheets)
                        if !isOn { show.scenery.flourishes.remove(flourish) }
                        var frame = show.frame { _ in }
                        for _ in 0..<40 { frame = show.frame { _ in } }
                        await load(show.scenery.sets(near: show.row, repairs: place.game.progress.repairs), renderer)
                        let count = Int(0.12 / renderer.repeated(frame, into: texture, count: 20)) + 1
                        times.append((0..<4).map { _ in renderer.repeated(frame, into: texture, count: count) }.min()! * 1000)
                    }
                    if times[0] - times[1] > best.cost { best = (place.name, times[0] - times[1], times[0]) }
                }
            }
            Meters.say(String(format: "flourish | \(flourish) | \(best.name) | %.2f of %.2f", best.cost, best.whole))
        }
        Meters.say("heat \(ProcessInfo.processInfo.thermalState.rawValue)")
    }

    // MARK: Pictures

    private static func stills(_ renderer: Renderer, _ device: any MTLDevice, _ sheets: [SceneName: PartSheet]) async {
        let folder = URL.cachesDirectory.appending(path: "stills")
        try? FileManager.default.removeItem(at: folder)
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for screen in screens.prefix(2) {
            let texture = target(screen.pixels, device), length = screen.pixels.x * screen.pixels.y * 4
            let copy = device.makeBuffer(length: length, options: .storageModeShared)!
            for (name, make) in scenes(screen.pixels, sheets, isShort: screen.name != "Pro Max") {
                let (frame, sets) = make()
                await load(sets, renderer)
                renderer.copy(frame, texture, to: copy)
                let file = "\(name) \(screen.pixels.x)x\(screen.pixels.y).bgra".replacingOccurrences(of: " ", with: "_")
                try! Data(bytesNoCopy: copy.contents(), count: length, deallocator: .none).write(to: folder.appending(path: file))
            }
        }
        Meters.say("stills are in \(folder.path)")
    }

    /// Frames that are the same every time. The short list has the heaviest places, and the long one a bit of everything.
    private static func scenes(_ pixels: SIMD2<Int>, _ sheets: [SceneName: PartSheet], isShort: Bool) -> [(String, () -> (Frame, Set<SceneName>))] {
        let points = SIMD2(Float(pixels.x), Float(pixels.y)) / 3
        func place(_ place: Place) -> (String, () -> (Frame, Set<SceneName>)) {
            (place.name, {
                var show = Show(place, points, sheets), frame = show.frame { _ in }
                for _ in 0..<40 { frame = show.frame { _ in } }
                return (frame, show.scenery.sets(near: show.row, repairs: place.game.progress.repairs))
            })
        }
        func story(_ scene: StoryScene, _ time: Double) -> (String, () -> (Frame, Set<SceneName>)) {
            ("\(scene) \(time)", {
                let game = game(World(seed: 7), at: Vec2(20, 0)), scenery = Scenery(game.world, sheets: sheets, skies: PartPages.skies(), seed: 7)
                var player = StoryPlayer(scene, game, scenery, sheets: sheets)
                while player.time < time, !player.isWaiting { _ = player.update(1 / 60) }
                let story = player.frame(points)
                return (Frame(uniforms: FrameUniforms(play: SIMD4(0, 0, points.x, points.y), size: points, camera: story.view.camera, scale: 3, tile: story.tile),
                              map: story.map, lamps: story.lamps, scenery: story.scenery, figures: story.figures, time: story.time),
                        player.sets.union(scenery.sets(near: story.view.camera.y)))
            })
        }
        var list = places().map(place) + [story(.ending, 14), story(.credits, 30)]
        if isShort { return list }
        let world = World(seed: 7)
        for sky in SkyName.allCases { list.append(place(Place(name: "village \(sky)", game: game(world, at: Vec2(12, 0)), sky: SkyState(sky)))) }
        for layer in Layer.allCases {
            for (index, spot) in [(9.5, 9), (30.5, 26), (20.5, 44)].enumerated() {
                var world = world
                let cell = Cell(Int(spot.0), layer.rawValue * Layer.rows + spot.1)
                // A small room, with rock around it that has been hit.
                for y in cell.y - 2 ..< cell.y { for x in cell.x - 2 ... cell.x + 2 { world[x, y] = Tile(.air) } }
                for x in cell.x - 3 ... cell.x + 3 { for y in [cell.y - 3, cell.y] { world[x, y].damage = (world[x, y].material.toughness ?? 0) * Double((x + y) % 5) / 5 } }
                list.append(place(Place(name: "\(layer) \(index)", game: game(world, at: Vec2(spot.0, Double(cell.y))))))
            }
        }
        for (scene, times) in [(StoryScene.opening, [3.0, 7, 9.4, 10.3, 11.1, 11.9, 12.6, 15, 18]), (.ending, [1, 5, 9, 17]), (.credits, [12, 45, 60, 75, 100]), (.family, [2, 8])] {
            list += times.map { story(scene, $0) }
        }
        return list
    }
}
#endif
