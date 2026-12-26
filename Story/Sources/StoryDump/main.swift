// Writes the frames of a scene, for Art/story/film.py.
// Usage: StoryDump PARTS_FOLDER OUT.bin opening|ending|family|nursery|credits|arrival|meeting WIDTH HEIGHT FRAMES_PER_SECOND FROM TO [STEP]
// WIDTH and HEIGHT are the play area in points. FROM and TO are seconds. STEP seconds between frames makes stills instead.
import Foundation
import GameCore
import Puppets
import Scenery
import Story

let words = CommandLine.arguments
let numbers = words.dropFirst(4).compactMap(Double.init)
guard numbers.count >= 5 else { fatalError("see the top of main.swift") }
let screen = SIMD2(Float(numbers[0]), Float(numbers[1])), rate = numbers[2], (from, to) = (numbers[3], numbers[4])
let gap = numbers.count > 5 ? numbers[5] : 1 / rate

var sheets: [SceneName: PartSheet] = [:]
for set in SceneName.allCases { sheets[set] = try PartSheet(contentsOf: URL(filePath: words[1]).appending(path: "\(set.rawValue)/parts.json")) }

let scene: StoryScene = switch words[3] { case "ending": .ending; case "family": .family; case "nursery": .nursery; case "credits": .credits; default: .opening }
var game = Game(world: World(seed: 7))
if scene != .opening {
    // Only the rules may mend and find, so change the saved game instead.
    var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(game)) as! [String: Any]
    var progress = saved["progress"] as! [String: Any]
    progress["repairs"] = Repair.allCases.map(\.rawValue)
    progress["finds"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Layer.allCases.map(Find.elara) + Place.allCases.map(Find.stamp) + [.finn]))
    saved["progress"] = progress
    game = try JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: saved))
}
if scene == .nursery {
    // She stands before the wall that Finn calls from, and breaks it.
    let voice = game.world.voice!, side = voice.x < 20 ? 1 : -1, column = voice.x + 4 * side
    var dug = game.world
    for x in [column, column + side] { for y in (voice.y - 1)...voice.y { dug[x, y] = Tile(.air) }; dug[x, voice.y + 1] = Tile(.clay) }
    var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(game)) as! [String: Any]
    saved["world"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode(dug))
    var player = saved["player"] as! [String: Any]
    player["position"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Vec2(Double(column) + 0.5, Double(voice.y + 1))))
    saved["player"] = player
    game = try JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: saved))
    for _ in 0..<(20 * 120) where game.world.voice != nil { game.advance(Input(move: Vec2(Double(-side), 0))) }
}

if scene == .credits {
    // A way down as somebody might have dug it.
    var dug = game.world, x = 20
    for y in 0..<300 {
        let next = min(max(x + [0, 0, 1, -1, 2, -2, 0][(y * 7 + y / 5 * 3) % 7] + (y / 40 % 2 == 0 ? 1 : -1) * (y % 4 == 0 ? 1 : 0), 6), 33)
        for x in min(x, next)...max(x, next) + 1 where dug[x, y].material.toughness != nil { dug[x, y] = Tile(.air) }
        x = next
    }
    var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(game)) as! [String: Any]
    saved["world"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode(dug))
    game = try JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: saved))
}

/// A moment over the game, in a small cave dug for it.
@MainActor struct Still {
    var moment: StoryMoment, scenery: Scenery, miner = Miner(), elara: Elara
    let game: Game, feet = Vec2(20.5, 64)

    init(_ kind: String, _ from: Game) throws {
        var world = from.world
        for y in 57...63 { for x in 16...25 where y > 60 || x == 20 { world[x, y] = Tile(.air) } }
        var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(from)) as! [String: Any]
        saved["world"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode(world))
        game = try JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: saved))
        moment = StoryMoment(kind == "arrival" ? .arrival(.fireAndIce) : .meeting(at: SIMD2(19.1, 64)))
        scenery = Scenery(world, sheets: sheets)
        elara = Elara(sleepingAt: Vec2(19.1, 64))
        elara.found()
    }

    mutating func update(_ dt: Double) {
        moment.update(dt)
        var player = game.player
        (player.position, player.grounded, player.facing) = (feet, true, -1)
        miner.update(dt, position: feet, player: player, input: Input(), pack: [:], digging: nil, friend: moment.kind == .arrival(.fireAndIce) ? nil : Vec2(19.1, 64), events: [])
        elara.update(dt, miner: feet, basket: miner.basketRim)
    }

    func frame(_ screen: SIMD2<Float>) -> StoryFrame {
        let (view, tile) = moment.camera(feet: feet, screen)
        var picture = scenery.picture(game, view, time: moment.age, blend: 1)
        moment.add(to: &picture, view, tile: tile, sheets: sheets)
        let rows = Int((view.camera.y - view.reach.y).rounded(.down)) ... Int((view.camera.y + view.reach.y).rounded(.down))
        var figures: [Cast.Figure] = []
        if case .meeting = moment.kind { figures.append(Cast.Figure()); elara.draw(into: &figures[0].mesh) }
        figures.append(Cast.Figure())
        miner.draw(into: &figures[figures.count - 1].mesh)
        let lamps = [moment.lamp(feet: feet)].compactMap(\.self) + [Lamp(position: SIMD2<Float>(miner.lamp), radius: 5.4, strength: Float(miner.lampBrightness))]
        return StoryFrame(view: view, tile: tile, map: GroundMap(game.world, cuts: FreshCuts(), at: moment.age, rows: rows), lamps: lamps, scenery: picture, figures: figures, time: moment.age)
    }
}
var still = ["arrival", "meeting"].contains(words[3]) ? try Still(words[3], game) : nil
var player = StoryPlayer(scene, game, Scenery(game.world, sheets: sheets), sheets: sheets)

var data = Data()
@MainActor func put<T>(_ values: [T]) { values.withUnsafeBytes { data.append(contentsOf: $0) } }
let sets = SceneName.allCases.enumerated().filter { (scene == .credits ? Set(SceneName.allCases) : still == nil ? player.sets : [.common, .extras, .village, .cedarRoots, .fireAndIce, .story, .backCedarRoots, .backFireAndIce]).contains($0.element) }.map { Int32($0.offset) }
put([Int32(sets.count)] + sets)
put((0..<128).map { raw -> SIMD4<Float> in
    guard let ink = Ink(rawValue: UInt32(raw)) else { return .zero }
    return SIMD4(Float(ink.hex >> 16 & 255), Float(ink.hex >> 8 & 255), Float(ink.hex & 255), 255) / 255
})
FileManager.default.createFile(atPath: words[2], contents: nil)
let file = try FileHandle(forWritingTo: URL(filePath: words[2]))
var next = from, frames = 0
while next <= to + 1e-6 {
    if still != nil { for _ in 0..<max(1, Int((gap * 60).rounded())) { still!.update(1.0 / 60) } }
    while still == nil, player.time < next - 1e-6 {
        for cue in player.update(min(1 / 60, next - player.time)) { print(String(format: "%6.2f", player.time), cue) }
        if player.isFinished { break }
    }
    let frame = still?.frame(screen) ?? player.frame(screen)
    put([Int32(frame.map.width), Int32(frame.map.height), Int32(frame.lamps.count), Int32(frame.scenery.instances.count), Int32(frame.scenery.batches.count), Int32(frame.figures.count)])
    put([frame.view.camera.x, frame.view.camera.y, frame.tile, Float(frame.time), frame.veil])
    put(frame.scenery.sky.values)
    put(frame.map.texels)
    for lamp in frame.lamps { put([lamp.position.x, lamp.position.y, lamp.radius, lamp.strength, lamp.violet, 0]) }
    put(frame.scenery.instances)
    for batch in frame.scenery.batches { put([Int32(SceneName.allCases.firstIndex(of: batch.set)!), Int32(batch.range.lowerBound), Int32(batch.range.count), batch.inFront ? 1 : 0]) }
    for figure in frame.figures {
        put([Int32(figure.mesh.vertices.count), Int32(figure.mesh.indices.count)])
        put([figure.opacity])
        put(figure.mesh.forTools.corners)
        put(figure.mesh.forTools.order)
    }
    try file.write(contentsOf: data)
    data.removeAll(keepingCapacity: true)
    frames += 1
    next += gap
}
print(frames, "frames")
