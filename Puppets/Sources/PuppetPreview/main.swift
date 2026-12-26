// Plays short scenes with the real game rules and writes the triangles of every frame,
// so that Tools/preview.py can turn them into pictures on a computer without Metal.
// Usage: PuppetPreview OUT_FOLDER [FRAMES_PER_SECOND [SCENE...]]
import Foundation
import GameCore
import Puppets

struct Moment {
    var time: Double
    var move = Vec2.zero
    var jump = false
    var tool = false
}

struct Scene {
    var name: String
    /// One character for each tile: s soil, c clay, t stone, h hard rock, B boulder, # bedrock, v seal, ~ water, anything else is air.
    /// The miner drops in at the middle.
    var rows: [String]
    var seconds: Double
    var abilities: [Ability] = []
    var hasRocket = false
    /// Row of her feet at the start, for scenes with a roof.
    var floor = 0
    /// Everybody sits on the edge of a bath.
    var sits = false
    var script: [Moment]
    var elara: Vec2?
    var finn: Vec2?
    /// Where the companion stands at each moment, in tiles across.
    var companion: ((Double) -> Double)?
    var events: [(time: Double, event: Event)] = []
    /// Finn rides on her back, and this is what he points at.
    var carriesFinn = false
    var points: ((Double) -> Vec2?)?
    /// Changes the player that the puppet sees, for moments the rules reach only in a long game.
    var adjust: ((inout Player, Double) -> Void)?
}

func makeWorld(_ rows: [String]) -> World {
    var world = World(width: rows[0].count, height: rows.count)
    let kinds: [Character: Material] = ["s": .soil, "c": .clay, "t": .stone, "h": .hardRock, "B": .boulder, "#": .bedrock, "v": .seal]
    for (y, row) in rows.enumerated() {
        for (x, character) in row.enumerated() { if let kind = kinds[character] { world[x, y] = Tile(kind) } }
    }
    return world
}

struct Writer {
    var data = Data()
    mutating func put<T>(_ value: T) { withUnsafeBytes(of: value) { data.append(contentsOf: $0) } }
    mutating func put(_ mesh: Mesh) {
        put(Int32(mesh.vertices.count))
        put(Int32(mesh.indices.count))
        for v in mesh.vertices { put(v.position); put(v.offset); put(v.ink) }
        mesh.forTools.order.withUnsafeBytes { data.append(contentsOf: $0) }
    }
}

/// Only the rules may fill a pool or give a tool, so this changes the saved game instead.
func makeGame(_ scene: Scene) throws -> Game {
    var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Game(world: makeWorld(scene.rows)))) as! [String: Any]
    var world = saved["world"] as! [String: Any], progress = saved["progress"] as! [String: Any]
    world["water"] = Data(scene.rows.joined().map { $0 == "~" ? UInt8(World.fullWater) : 0 }).base64EncodedString()
    progress["finds"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode(scene.abilities.map(Find.ability)))
    progress["hasRocket"] = scene.hasRocket
    var player = saved["player"] as! [String: Any]
    player["position"] = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Vec2(Double(scene.rows[0].count) / 2, Double(scene.floor))))
    (saved["world"], saved["progress"], saved["player"]) = (world, progress, player)
    return try JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: saved))
}

let hall = ["#..................#", "#..................#", "#..................#", "#..................#", "#cccccccccccccccccc#", "#cccccccccccccccccc#", "#cccccccccccccccccc#", "####################"]
let nursery = ["#..................#", "#..................#", "#..................#", "#..................#", "#cccccccccccccccccc#", "####################"]
let pit = ["#..................#", "#..................#", "#..................#", "#.............BB...#", "#.............BB...#", "#.............BB...#", "#.............BB...#", "####################"]
let hard = ["#..................#", "#..................#", "#..........hhh.....#", "#..........hhh.....#", "#cccccccccccccccccc#", "####################"]
let cave = ["#cccccccccccccccccc#"] + Array(repeating: "#..................#", count: 5) + ["#cccccccccccccccccc#", "####################"]
let pool = Array(repeating: "#..................#", count: 3) + Array(repeating: "#~~~~~~~~~~~~~~~~~~#", count: 6) + ["#cccccccccccccccccc#", "####################"]
let tall = Array(repeating: "#..................#", count: 13) + ["#cccccccccccccccccc#", "####################"]
let vault = ["#..................#", "#..................#", "#............vvvv..#", "#............vccv..#", "#cccccccccccccccccc#", "####################"]
let right = Vec2(1, 0), left = Vec2(-1, 0), down = Vec2(0, 1), up = Vec2(0, -1)
let swim: [Moment] = [.init(time: 0), .init(time: 2.4, jump: true), .init(time: 2.5), .init(time: 3.2, move: right, jump: true), .init(time: 3.3, move: right),
    .init(time: 4, move: right, jump: true), .init(time: 4.1, move: right), .init(time: 4.8, move: left, jump: true), .init(time: 4.9, move: left),
    .init(time: 5.5, move: left, jump: true), .init(time: 5.6), .init(time: 7.2, move: Vec2(0.4, 0)), .init(time: 8.4),
    .init(time: 9, jump: true), .init(time: 9.1), .init(time: 9.5, jump: true), .init(time: 9.6), .init(time: 10, jump: true), .init(time: 10.1), .init(time: 10.5, jump: true)]

let scenes = [
    Scene(name: "stand", rows: hall, seconds: 18, script: [.init(time: 0)]),
    Scene(name: "walk", rows: hall, seconds: 4, script: [.init(time: 0), .init(time: 1, move: Vec2(0.22, 0)), .init(time: 3)]),
    Scene(name: "run", rows: hall, seconds: 4, script: [
        .init(time: 0), .init(time: 1, move: right), .init(time: 1.8, move: left), .init(time: 2.6, move: left, jump: true), .init(time: 2.9, move: left), .init(time: 3.3)]),
    Scene(name: "dig", rows: hall, seconds: 5, script: [
        .init(time: 0), .init(time: 1, move: down), .init(time: 1.8), .init(time: 2.2, move: right), .init(time: 3.6), .init(time: 4)]),
    Scene(name: "wall", rows: pit, seconds: 3.4, script: [
        .init(time: 0), .init(time: 1, move: right), .init(time: 1.55, move: right, jump: true), .init(time: 1.95, move: right),
        .init(time: 2.35, move: right, jump: true), .init(time: 2.45, move: left, jump: true), .init(time: 2.8)]),
    Scene(name: "toohard", rows: hard, seconds: 2.6, script: [.init(time: 0), .init(time: 1, move: right), .init(time: 2)]),
    Scene(name: "digup", rows: ["#..................#", "#cccccccc...ccccccc#", "#..................#", "#cccccccccccccccccc#", "####################"], seconds: 2.6,
          script: [.init(time: 0), .init(time: 0.6, move: right), .init(time: 1.12), .init(time: 1.4, move: up), .init(time: 2.1)]),
    Scene(name: "hurt", rows: hall, seconds: 2.4, script: [.init(time: 0)], events: [(1.2, .hurt)],
          adjust: { player, t in if t >= 1.2 { player.invulnerable = max(0, 2.4 - t) } }),
    Scene(name: "wake", rows: hall, seconds: 4, script: [.init(time: 0)], events: [(1, .fainted)]),
    Scene(name: "steam", rows: hall, seconds: 3, script: [.init(time: 0)], events: [(1, .steamLift)],
          adjust: { player, t in
              guard t >= 1, t < 1.95 else { return }
              let s = t - 1, rising = min(s, 0.35), after = max(0, s - 0.35)
              player.velocity.y = -13 + 32 * after
              player.position.y = 4 - 13 * rising - 13 * after + 16 * after * after
              player.grounded = false
          }),
    Scene(name: "elara", rows: hall, seconds: 7, script: [.init(time: 0), .init(time: 1.6, move: Vec2(0.22, 0)), .init(time: 2.2), .init(time: 5.2, move: Vec2(0.22, 0)), .init(time: 6.5)],
          elara: Vec2(11.45, 4), events: [(2.7, .found(.elara(.cedarRoots)))]),
    Scene(name: "finn", rows: nursery, seconds: 17, script: [
        .init(time: 0), .init(time: 2.6, move: Vec2(0.5, 0)), .init(time: 4.24), .init(time: 8, move: Vec2(-0.5, 0)), .init(time: 8.9),
        .init(time: 13.4, move: left), .init(time: 14)],
          finn: Vec2(15.2, 4)),
    // She walks past him, and waits on one knee until he gets there.
    Scene(name: "hug", rows: nursery, seconds: 13, script: [.init(time: 0), .init(time: 2.6, move: Vec2(0.5, 0)), .init(time: 4.78)], finn: Vec2(15.2, 4)),
    Scene(name: "back", rows: hall, seconds: 48, script: [
        .init(time: 0), .init(time: 1.5, move: Vec2(0.3, 0)), .init(time: 3), .init(time: 6.5, move: Vec2(-1, 0)), .init(time: 7.6), .init(time: 8.5, move: down), .init(time: 10.5),
        .init(time: 46, move: Vec2(0.25, 0))],
          events: [(12.5, .hurt)], carriesFinn: true, points: { t in (3.4..<6).contains(t) ? Vec2(15, 3.2) : (13...14.8).contains(t) || t > 47 ? Vec2(4, 1) : nil }),
    Scene(name: "family", rows: hall, seconds: 14, script: [.init(time: 0), .init(time: 9.5, move: Vec2(0.22, 0)), .init(time: 12.5)],
          companion: { t in
              func ease(_ a: Double, _ b: Double) -> Double { let s = min(max((t - a) / (b - a), 0), 1); return s * s * (3 - 2 * s) }
              return 15.2 - 4.05 * ease(0.8, 4.6) + 3.6 * ease(9.3, 12.8)
          }),
    Scene(name: "bath", rows: ["#..................#", "#..................#", "#..................#", "#..................#", "#cccccccc~~ccccccc.#", "#cccccccc~~ccccccc.#", "####################"], seconds: 8, sits: true,
          script: [.init(time: 0)], companion: { _ in 10.95 },
          events: [], adjust: { player, _ in player.position = Vec2(9.05, 4); player.facing = 1; player.grounded = true }),
    Scene(name: "stamp", rows: hall, seconds: 3, script: [.init(time: 0)], events: [(1, .found(.stamp(.iceland)))]),
    Scene(name: "full", rows: hall, seconds: 2.4, script: [.init(time: 0)], events: [(1, .packFull(Cell(0, 0)))]),
    Scene(name: "line", rows: cave, seconds: 8.5, abilities: [.grapple], floor: 6, script: [
        .init(time: 0), .init(time: 1.5, move: up, tool: true), .init(time: 1.65, tool: true), .init(time: 3.6),
        .init(time: 4.6, move: Vec2(0.62, -0.78), tool: true), .init(time: 5.2, tool: true), .init(time: 6.4, move: left, tool: true), .init(time: 6.8, move: left, jump: true, tool: true), .init(time: 7, move: left), .init(time: 7.3)]),
    Scene(name: "miss", rows: hall, seconds: 3, abilities: [.grapple], script: [.init(time: 0), .init(time: 1, tool: true), .init(time: 1.8)]),
    Scene(name: "umbrella", rows: tall, seconds: 5, abilities: [.umbrella], floor: 2, script: [
        .init(time: 0), .init(time: 0.6, move: right, jump: true), .init(time: 2.4, move: left, jump: true), .init(time: 3.4)]),
    Scene(name: "rocket", rows: tall, seconds: 5, hasRocket: true, floor: 13, script: [
        .init(time: 0), .init(time: 0.6, jump: true), .init(time: 0.75), .init(time: 0.8, jump: true), .init(time: 1.6, move: right, jump: true), .init(time: 3)]),
    Scene(name: "swim", rows: pool, seconds: 11.5, script: swim),
    Scene(name: "dive", rows: pool, seconds: 11.5, abilities: [.divingBell], script: swim),
    Scene(name: "mirror", rows: vault, seconds: 4.5, abilities: [.mirrorLamp], script: [.init(time: 0), .init(time: 0.5, move: left), .init(time: 0.65), .init(time: 1.2, move: Vec2(0.22, 0)), .init(time: 1.3)]),
    Scene(name: "dark", rows: hall, seconds: 4, script: [.init(time: 0)], events: [(1.5, .lampOut)],
          adjust: { player, t in player.lampLeft = max(0, 1.5 - t) }),
]

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
let rate = CommandLine.arguments.count > 2 ? Double(CommandLine.arguments[2])! : 60

let wanted = CommandLine.arguments.dropFirst(3)

for scene in scenes where wanted.isEmpty || wanted.contains(scene.name) {
    var game = try makeGame(scene)
    var miner = Miner(), elara = scene.elara.map(Elara.init(sleepingAt:)), finn = scene.finn.map { Finn(at: $0) }
    var companion = scene.companion.map { _ in Companion(facing: -1) }, waved = false
    var minerMesh = Mesh(), elaraMesh = Mesh()
    var out = Writer()
    var metFinn = false, spent = Duration.zero, steps = 0, broken: [Cell] = [], sent = 0
    miner.sits = scene.sits
    miner.carriesFinn = scene.carriesFinn
    for frame in 0..<Int(scene.seconds * rate) {
        let now = Double(frame) / rate
        let moment = scene.script.last { $0.time <= now }!
        let input = Input(move: moment.move, jump: moment.jump, tool: moment.tool)
        var events: [Event] = []
        while Double(steps) * Game.step <= now {
            events += game.advance(input)
            steps += 1
        }
        while sent < scene.events.count, scene.events[sent].time <= now {
            events.append(scene.events[sent].event)
            sent += 1
        }
        for case .broke(let cell, _) in events { broken.append(cell) }
        var player = game.player
        scene.adjust?(&player, now)
        if case .found(.elara) = events.last { elara?.found() }
        if let place = scene.finn, !metFinn, abs(player.position.x - place.x) < 0.8 {
            events.append(.found(.finn))
            finn?.found()
            metFinn = true
        }
        let start = ContinuousClock.now
        miner.finnPointsAt = scene.points?(now)
        miner.update(1 / rate, position: player.position, player: player, input: input, pack: [.copper: min(frame / 20, 7), .gold: 2], digging: game.digTarget(input), friend: finn?.position ?? scene.elara,
                     water: game.world.waterLine(at: Vec2(player.position.x, player.position.y - 0.78)), hasBell: scene.abilities.contains(.divingBell), mirrorHeat: game.mirrorHeat, gear: game.gear, events: events)
        elaraMesh = Mesh()
        if elara != nil {
            elara!.update(1 / rate, miner: player.position, basket: miner.basketRim)
            if elara!.isInBasket { elara = nil; miner.carriesElara = true } else { elara!.draw(into: &elaraMesh) }
        }
        if finn != nil {
            finn!.update(1 / rate, miner: player.position)
            if miner.take(finn!) { finn = nil }
        }
        miner.draw(into: &minerMesh, with: finn)
        if let path = scene.companion {
            if now > 6.6, !waved { companion!.wave(); miner.cheer(); waved = true }
            miner.carriesElara = true
            companion!.sits = scene.sits
            companion!.update(1 / rate, position: Vec2(path(now), player.position.y), friend: now < 9 ? player.position : nil)
            companion!.draw(into: &elaraMesh)
        }
        spent += ContinuousClock.now - start
        out.put(SIMD8<Float>(Float(now), Float(player.position.x), Float(player.position.y), Float(miner.lamp.x), Float(miner.lamp.y), Float(miner.lampBrightness), Float(miner.fade), Float(broken.count)))
        for cell in broken { out.put(SIMD2<Int32>(Int32(cell.x), Int32(cell.y))) }
        out.put(elaraMesh)
        out.put(minerMesh)
    }
    try out.data.write(to: folder.appendingPathComponent(scene.name + ".bin"))
    try scene.rows.joined(separator: "\n").write(to: folder.appendingPathComponent(scene.name + ".txt"), atomically: true, encoding: .utf8)
    print(scene.name, "vertices", minerMesh.vertices.count, "indices", minerMesh.indices.count, "time for each frame", spent / Int(scene.seconds * rate))
}
let inks = Ink.allCases.map { "\($0.rawValue) \(String($0.hex, radix: 16))" }.joined(separator: "\n")
try inks.write(to: folder.appendingPathComponent("inks.txt"), atomically: true, encoding: .utf8)
