// Plays a short scene for each creature with the real game rules, and writes the triangles of every frame
// in the format of PuppetPreview, for Tools/preview.py.
// Usage: CreaturePreview OUT_FOLDER [FRAMES_PER_SECOND [KIND...]]
//        CreaturePreview film PARTS_FOLDER OUT_FOLDER SEED KIND SECONDS   in a real mountain, for Art/preview/preview.py
import Foundation
import GameCore
import Puppets

if CommandLine.arguments[1] == "film" {
    try film(Array(CommandLine.arguments.dropFirst(2)))
    exit(0)
}
let folder = URL(fileURLWithPath: CommandLine.arguments[1])
let rate = CommandLine.arguments.count > 2 ? Double(CommandLine.arguments[2])! : 60
let wanted = CommandLine.arguments.dropFirst(3)

let hall = ["ssssssssssssssssssssssss", "#......................#", "#......................#", "#......................#", "#......................#",
            "#cccccccccccccccccccccc#", "#cccccccccccccccccccccc#", "########################"]

var data = Data()
@MainActor func put<T>(_ value: T) { withUnsafeBytes(of: value) { data.append(contentsOf: $0) } }
@MainActor func put(_ mesh: Mesh) {
    put(Int32(mesh.vertices.count))
    put(Int32(mesh.indices.count))
    for v in mesh.vertices { put(v.position); put(v.offset); put(v.ink) }
    mesh.forTools.order.withUnsafeBytes { data.append(contentsOf: $0) }
}

for kind in CreatureKind.allCases where wanted.isEmpty || wanted.contains("\(kind)") {
    var game = Game.room(for: kind)
    // It lives for a while by itself, then the miner comes, waits, and goes away again.
    let isNearAt = 4.5
    var miner = Cast()
    data = Data()
    var steps = 0, mood = Creature.Mood.calm
    let near = kind == .fox || kind == .penguin || kind == .piglet ? 2.7 : 1.1
    for frame in 0..<Int(17 * rate) {
        let now = Double(frame) / rate
        let x = game.player.position.x, target = game.creatures.all[0].position.x - near
        let stick = now > isNearAt && now < 12 ? (target - x > 0.15 ? min(1, (target - x) * 0.8) : 0) : now >= 12 ? -0.8 : 0
        while Double(steps) * Game.step <= now { game.refresh(); _ = game.advance(Input(move: Vec2(abs(stick) > 0.2 ? stick : 0, 0))); steps += 1 }
        let feet = game.player.position, creature = game.creatures.all[0]
        miner.update(1 / rate, game, position: feet, input: Input(move: Vec2(abs(stick) > 0.2 ? stick : 0, 0)), events: [], reach: Vec2(12, 8))
        let head: [Float] = [Float(now), Float(creature.position.x), Float(kind.home == .floor ? creature.position.y : creature.middle.y + 0.5),
                             Float(miner.miner.lamp.x), Float(miner.miner.lamp.y), Float(miner.miner.lampBrightness), 1, 0]
        for value in head { put(value) }
        put(miner.figures.last!.mesh)
        put(miner.figures[0].mesh)
        if creature.mood != mood { mood = creature.mood; print("  \(String(format: "%.2f", now)) \(mood)") }
        if frame == Int(rate) { print("\(kind): \((miner.figures[0].mesh.indices.count) / 3) triangles") }
    }
    try data.write(to: folder.appending(path: "\(kind).bin"))
    try hall.joined(separator: "\n").write(to: folder.appending(path: "\(kind).txt"), atomically: true, encoding: .utf8)
}
try Ink.allCases.map { "\($0.rawValue) \(String($0.hex, radix: 16))" }.joined(separator: "\n")
    .write(to: folder.appending(path: "inks.txt"), atomically: true, encoding: .utf8)
