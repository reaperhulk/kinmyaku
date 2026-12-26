// Writes what the app would draw at one place and moment, for Art/preview/preview.py.
// Usage: SceneDump PARTS_FOLDER OUT.bin SEED X Y WIDTH HEIGHT TIME [dig|mendedN|pool|sand|vault|nursery|finaleSECONDS|room=NAME|found=TREASURE|flySECONDS|cracker|jarsN|waySECONDS]
// way9 walks up to the last door in the hall of the great bowl and through whatever opens, for that many seconds.
// jars0 stands beside the first of the jars that only Finn notices, jars9 beside the last.
// LIT=3 lights that many stone lanterns in the place beside the mountain where the picture is, or opens that much of its spring.
// PLAYED=PROOF.json:200 plays that many moves of a recorded way through the place where the picture is, and shows where they end.
// Sizes in tiles, X and Y at the feet
// SKY=snow, or any of the nine names, shows that sky.
// MOMENT=bolt0.1, farBolt, star or rainbow with an age in seconds, shows that moment of the sky.
// PLAIN=1 leaves out all flourishes. FIREWORKS=8 shows those of the festival at that second.
// Under the ground, a negative X looks for the most open place within ten rows of Y.
import Foundation
import GameCore
import Puppets
import Scenery

let words = CommandLine.arguments
let numbers = words.dropFirst(3).compactMap(Double.init)
guard numbers.count >= 6 else { fatalError("see the top of main.swift") }
var feet = SIMD2(Float(numbers[1]), Float(numbers[2]))
let reach = SIMD2(Float(numbers[3]), Float(numbers[4])) / 2, time = numbers[5]

var sheets: [SceneName: PartSheet] = [:]
for set in SceneName.allCases {
    sheets[set] = try PartSheet(contentsOf: URL(filePath: words[1]).appending(path: "\(set.rawValue)/parts.json"))
}

var game = Game(world: World(seed: UInt64(numbers[0])))
var scenery = Scenery(game.world, sheets: sheets, digging: try JSONDecoder().decode([String: Debris].self, from: Data(contentsOf: URL(filePath: words[1]).appending(path: "../digging.json"))),
                      skies: try JSONDecoder().decode(Skies.self, from: Data(contentsOf: URL(filePath: words[1]).appending(path: "../skies.json"))))
if let name = ProcessInfo.processInfo.environment["SKY"].flatMap(SkyName.init) { scenery.show(SkyState(name), atOnce: true) }
if let word = ProcessInfo.processInfo.environment["MOMENT"], let digit = word.firstIndex(where: \.isNumber) {
    scenery.showMoment(String(word[..<digit]), age: Float(word[digit...]) ?? 0, near: feet.x)
}
if ProcessInfo.processInfo.environment["PLAIN"] != nil { scenery.flourishes = [] }
if let time = ProcessInfo.processInfo.environment["FIREWORKS"].flatMap(Float.init) { scenery.showFireworks(at: time) }
var cuts = FreshCuts()
if let kind = ["pool", "sand", "vault"].first(where: { words.last == $0 }) {
    // The nearest place of this kind that can be stood in or beside.
    search: for y in Int(feet.y)..<game.world.height { for x in 5..<35 {
        let isThere = switch kind {
        case "pool": game.world.water(x, y) > 0 && game.world.water(x, y - 1) == 0 && !game.world.isSolid(x, y - 1) && game.world.water(x + 1, y + 1) > 0
        case "sand": game.world[x, y].material == .sand && game.world[x + 1, y].material == .sand
        default: game.world[x, y].material == .seal
        }
        if isThere { feet = SIMD2(Float(x) + 0.5, Float(y + 1)); break search }
    } }
} else if let name = words.last, name.hasPrefix("room="), let placed = game.world.rooms.first(where: { "room=" + $0.name == name }) {
    // On the floor of a hand-made room, X tiles from its left edge, or beside its landmark.
    let landmark = Room.named(placed.name)?.scenery.first { $0.set.hasPrefix("Marks") && $0.tag != nil }
    let x = placed.corner.x + (feet.x > 0 ? Int(feet.x) : Int(landmark?.x ?? 3) - 3)
    var y = placed.corner.y + (feet.y > 0 ? Int(feet.y) : Int(landmark?.y ?? 3) - 1)
    while !game.world.isSolid(x, y + 1), y < placed.corner.y + placed.height { y += 1 }
    feet = SIMD2(Float(x) + 0.5, Float(y + 1))
} else if feet.x < 0, feet.y > 0 {
    var best = 0
    let middle = Int(feet.y)
    for y in max(middle - 10, 2)...(middle + 10) { for x in 3..<37 where !game.world.isSolid(x, y) && game.world.isSolid(x, y + 1) {
        var open = 0
        for dy in -4...2 { for dx in -4...4 where !game.world.isSolid(x + dx, y + dy) { open += 1 } }
        if open > best { (best, feet) = (open, SIMD2(Float(x) + 0.5, Float(y + 1))) }
    } }
}
if let word = words.last, let count = word.hasPrefix("mended") ? Int(word.dropFirst(6)) : nil {
    // Only the rules may make a repair, so change the saved game instead.
    var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(game)) as! [String: Any]
    var progress = saved["progress"] as! [String: Any]
    progress["repairs"] = Repair.allCases.prefix(count).map(\.rawValue)
    saved["progress"] = progress
    // Doors open for her, so the rules have to know where she is.
    var player = saved["player"] as! [String: Any]
    player["position"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Vec2(Double(feet.x), Double(feet.y))))
    saved["player"] = player
    game = try JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: saved))
}
if let count = ProcessInfo.processInfo.environment["LIT"].flatMap(Int.init), let place = SidePlace.at(row: Int(feet.y) - 1) {
    // Walk up to them one after another, without the way between.
    func stand(_ x: Int, _ floor: Int) throws {
        var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(game)) as! [String: Any]
        var player = saved["player"] as! [String: Any]
        player["position"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Vec2(Double(x) + 0.5, Double(floor))))
        saved["player"] = player
        game = try JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: saved))
    }
    for lantern in place.lanterns.prefix(count) {
        try stand(lantern.x, lantern.y + 1)
        _ = game.advance(Input())
    }
    // The same for the clay that holds back a spring, and then the water takes a minute.
    for plug in place.plugs.prefix(count) {
        try stand(plug.x - 1, plug.y + 1)
        for _ in 0..<(5 * 120) where game.world.isSolid(plug.x, plug.y) { _ = game.advance(Input(move: Vec2(1, 0))) }
    }
    // TIDE is how full the cave is, from 0 to 1.
    if let tide = place.tide, let part = ProcessInfo.processInfo.environment["TIDE"].flatMap(Double.init) {
        try stand(place.doorways[0].x, place.doorways[0].y + 1)
        for _ in 0..<(100 * 120) where abs(tide.fullness(at: game.time) - part) > 0.01 || game.time < 1 { _ = game.advance(Input()) }
    }
    if !place.plugs.isEmpty {
        try stand(place.doorways[0].x, place.doorways[0].y + 1)
        for _ in 0..<(70 * 120) { _ = game.advance(Input()) }
    }
}
if let word = ProcessInfo.processInfo.environment["PLAYED"], let place = SidePlace.at(row: Int(feet.y) - 1) {
    let parts = word.split(separator: ":"), door = place.isKiln ? place.doorways.last! : place.doorways[0]
    var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(game)) as! [String: Any]
    var player = saved["player"] as! [String: Any]
    player["position"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Vec2(Double(door.x) + 0.5, Double(door.y + 1))))
    saved["player"] = player
    game = try JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: saved))
    // One letter for each way of holding the controls, as in the tests, for a twelfth of a second.
    for letter in try JSONDecoder().decode(String.self, from: Data(contentsOf: URL(filePath: String(parts[0])))).prefix(Int(parts[1])!) {
        let number = Int(letter.asciiValue!) - 48, x = Double(number % 3 - 1), y = Double(number / 3 % 3 - 1), size = x != 0 && y != 0 ? 0.7071 : 1
        let input = Input(move: Vec2(x * size, y * size), jump: number / 9 % 2 == 1, tool: number / 18 % 2 == 1, swing: number / 36 == 1)
        for _ in 0..<10 {
            for event in game.advance(input) { scenery.handle(event, player: SIMD2(Float(game.player.position.x), Float(game.player.position.y)), time: time) }
            scenery.update(game.world, player: SIMD2(Float(game.player.position.x), Float(game.player.position.y)), speed: Float(game.player.velocity.x), elapsed: 1 / 120)
        }
    }
    feet = SIMD2(Float(game.player.position.x), Float(game.player.position.y))
}
if words.last == "stash" || words.last == "smash", let stash = game.world.stashes.first(where: { $0.cell.y >= Int(feet.y) }) {
    // Beside the next thing to break open, or a moment after it broke.
    feet = SIMD2(Float(stash.cell.x) - 0.6, Float(stash.cell.y + 1))
    if words.last == "smash" {
        var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(game)) as! [String: Any]
        var player = saved["player"] as! [String: Any]
        player["position"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Vec2(Double(stash.cell.x) + 0.5, Double(stash.cell.y + 1))))
        saved["player"] = player
        game = try JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: saved))
        for event in game.advance(Input()) { scenery.handle(event, player: feet, time: time) }
        for _ in 0..<16 { scenery.update(game.world, player: feet, speed: 0, elapsed: 1 / 60) }
    }
}
if words.last == "nursery" {
    // Finn's room, as it is when every Elara has been found.
    var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(game)) as! [String: Any]
    var world = saved["world"] as! [String: Any]
    var tiles = Data(base64Encoded: world["tiles"] as! String)!
    for y in 21...24 { for x in 3..<10 { tiles[y * game.world.width + x] = 0 } }
    for x in 3..<10 { tiles[25 * game.world.width + x] = GameCore.Material.clay.rawValue }
    world["tiles"] = tiles.base64EncodedString()
    world["nursery"] = ["x": 6, "y": 24]
    saved["world"] = world
    game = try JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: saved))
    feet = SIMD2(4.4, 25)
    scenery.update(game.world, player: feet, speed: 0, elapsed: 0.01)
}
if let name = words.last, name.hasPrefix("found="), let item = game.world.hidden.first(where: { "found=" + ($0.find.treasure?.rawValue ?? "") == name }) {
    feet = SIMD2(Float(item.cell.x) + 1.6, Float(item.cell.y + 1))
}
if let word = words.last, let index = word.hasPrefix("jars") ? Int(word.dropFirst(4)) : nil, let start = Warp.finnsJars.game() {
    game = start
    if index > 0 {
        let jar = game.world.stashes.filter(\.isFinns)[index].cell
        let side = !game.world.isSolid(jar.x + 2, jar.y) ? 1 : -1
        feet = SIMD2(Float(jar.x + 2 * side) + 0.5, Float(jar.y + 1))
    } else {
        feet = SIMD2(Float(game.player.position.x), Float(game.player.position.y))
    }
}
if let word = words.last, let seconds = word.hasPrefix("way") ? Double(word.dropFirst(3)) : nil, let start = Warp.place(.finnsDoors).game() {
    game = start
    for _ in 0..<Int(seconds * 120) {
        _ = game.advance(Input(move: Vec2(game.sidePlace == nil && abs(game.player.position.x - SidePlace.finnsDoors.door) < 0.4 ? 0 : 1, 0)))
        if case .into = game.doorway, !game.isAtSurface { game.enter() }
    }
    feet = SIMD2(Float(game.player.position.x), Float(game.player.position.y))
}
var held = Input()
if let word = words.last, let seconds = word.hasPrefix("fly") ? Double(word.dropFirst(3)) : nil, let start = Warp.beforeTheShrine.game() {
    // Up from the village on the festival rocket, and down again under the umbrella.
    game = start
    for step in 0..<Int(seconds * 120) {
        held = Input(move: Vec2(step > 60 ? 0.5 : 0, 0), jump: step < 12 || step > 40)
        let events = game.advance(held)
        feet = SIMD2(Float(game.player.position.x), Float(game.player.position.y))
        for event in events { scenery.handle(event, player: feet, time: time - seconds + Double(step) / 120) }
        scenery.update(game.world, player: feet, speed: Float(game.player.velocity.x), elapsed: 1 / 120)
    }
}
if words.last == "cracker", let start = Warp.stop(.redEarth).game() {
    game = start
    for _ in 0..<60 { _ = game.advance(Input(move: Vec2(1, 0))) }
    game.lightCracker()
    // BLAST=0.1 shows it that long after it went off.
    let blast = ProcessInfo.processInfo.environment["BLAST"].flatMap(Double.init)
    for _ in 0..<(blast.map { 144 + Int($0 * 120) } ?? 100) {
        let events = game.advance(Input(move: Vec2(-1, 0)))
        for event in events { scenery.handle(event, player: SIMD2(Float(game.player.position.x), Float(game.player.position.y)), time: time) }
        scenery.update(game.world, player: feet, speed: 0, elapsed: 1 / 120)
    }
    feet = SIMD2(Float(game.player.position.x), Float(game.player.position.y))
    if blast != nil { feet.x += 4.5 }
}
if words.last == "dig" {
    // Dig down and to the side from the village, then show the moment as it is.
    for step in 0..<(120 * 7) {
        let input = Input(move: step % 360 < 240 ? Vec2(0, 1) : Vec2(1, 0))
        let place = SIMD2(Float(game.player.position.x), Float(game.player.position.y))
        for event in game.advance(input) {
            scenery.handle(event, player: place, time: time)
            if case .broke(let cell, _) = event { cuts.add(cell, at: time) }
        }
        scenery.update(game.world, player: place, speed: Float(game.player.velocity.x), elapsed: 1 / 120)
    }
}
if let word = words.last, let age = word.hasPrefix("finale") ? Float(word.dropFirst(6)) : nil {
    // The ending, as it is seen `age` seconds after it began.
    scenery.startFinale()
    for _ in 0..<Int(age * 60) { scenery.update(game.world, player: Finale.watcher, speed: 0, elapsed: 1 / 60) }
    feet = Finale.watcher
}
let place = words.last == "dig" ? SIMD2(Float(game.player.position.x), Float(game.player.position.y)) : feet
let shot = scenery.finale.map(Finale.camera)
let view = View(camera: shot?.middle ?? place - SIMD2(0, 0.44), reach: shot.map { reach * ($0.across / 2 / reach.x) } ?? reach)
// ACROSS=13 shows that many tiles from side to side, for a phone that is held sideways. HEIGHT in preview.py has to fit.
let across = ProcessInfo.processInfo.environment["ACROSS"].flatMap(Float.init)
let clock = ContinuousClock.now
let picture = scenery.picture(game, view, time: time, blend: 1)
let map = GroundMap(game.world, cuts: cuts, at: time,
                    rows: Int(view.camera.y - reach.y) - 1 ... Int(view.camera.y + reach.y) + 1)
var cast = Cast(seat: shot == nil ? Cast.porch : Vec2(Double(Finale.cat.x), Double(Finale.cat.y)))
let input = words.last == "dig" ? Input(move: Vec2(0, 1)) : held
// Finn points at the jar beside her.
let jar = words.last?.hasPrefix("jars") == true ? game.world.stashes.first { $0.isFinns && Float($0.cell.y + 1) == place.y && abs(Float($0.cell.x) - place.x) < 5 } : nil
for _ in 0..<90 {
    cast.update(1 / 60, game, position: Vec2(Double(place.x), Double(place.y)), input: input, events: [], reach: Vec2(Double(reach.x), Double(reach.y)),
                points: (jar?.cell ?? game.finnsWord.door).map { Vec2(Double($0.x) + 0.5, Double($0.y) + 0.5) })
}
let lamps = Lamps.list(for: game, feet: place, lantern: SIMD2<Float>(cast.miner.lamp), brightness: Float(cast.miner.lampBrightness),
                       time: time, reach: reach, glows: picture.glows)
print("\(picture.instances.count) parts, \(picture.batches.count) batches, \(lamps.count) lamps, built in \(ContinuousClock.now - clock)")

var data = Data()
@MainActor func put<T>(_ values: [T]) { values.withUnsafeBytes { data.append(contentsOf: $0) } }
put([Int32(map.width), Int32(map.height), Int32(lamps.count), Int32(picture.instances.count), Int32(picture.batches.count)])
put([view.camera.x, view.camera.y, place.x, place.y, Float(time), shot?.across ?? across ?? 1320 / 168])
put(map.texels)
for lamp in lamps { put([lamp.position.x, lamp.position.y, lamp.radius, lamp.strength, lamp.violet, 0]) }
put(picture.instances)
for batch in picture.batches {
    put([Int32(SceneName.allCases.firstIndex(of: batch.set)!), Int32(batch.range.lowerBound), Int32(batch.range.count), batch.inFront ? 1 : 0])
}
let inks = (0..<128).map { raw in Ink(rawValue: UInt32(raw)).map { SIMD4<Float>(inkHex: $0.hex) } ?? .zero }
put(inks)
put([Int32(cast.figures.count)])
for figure in cast.figures {
    put([Int32(figure.mesh.vertices.count), Int32(figure.mesh.indices.count)])
    put([figure.opacity])
    put(figure.mesh.forTools.corners)
    put(figure.mesh.forTools.order)
}
put(picture.sky.values)
try data.write(to: URL(filePath: words[2]))

private extension Find {
    var treasure: Treasure? { if case .treasure(let treasure) = self { treasure } else { nil } }
}

extension SIMD4<Float> {
    init(inkHex value: UInt32) { self = SIMD4(Float(value >> 16 & 255), Float(value >> 8 & 255), Float(value & 255), 255) / 255 }
}
