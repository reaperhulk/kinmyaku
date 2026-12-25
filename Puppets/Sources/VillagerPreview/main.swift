// Writes the villagers' triangles, frame by frame, for Tools/preview.py.
// Usage: VillagerPreview OUT_FOLDER [FRAMES_PER_SECOND [SCENE...]]
// Scenes: street, visit (a walk to the right), back (a walk to the left), or the name of a repair.
import Foundation
import GameCore
import Puppets

struct Writer {
    var data = Data()
    mutating func put<T>(_ value: T) { withUnsafeBytes(of: value) { data.append(contentsOf: $0) } }
    mutating func put(_ mesh: Mesh) {
        put(Int32(mesh.vertices.count)); put(Int32(mesh.indices.count))
        for v in mesh.vertices { put(v.position); put(v.offset); put(v.ink) }
        mesh.indices.withUnsafeBytes { data.append(contentsOf: $0) }
    }
}

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
let rate = CommandLine.arguments.count > 2 ? Double(CommandLine.arguments[2])! : 60
let asked = Array(CommandLine.arguments.dropFirst(3))
let names = asked.isEmpty ? ["street"] : asked

for name in names {
    // Everybody at work, or the miner's walk past all of them, or one villager who is thanked, visited and left alone.
    let one = Repair(rawValue: name), walks = name == "visit" || name == "back"
    let seconds = one != nil ? 24.0 : walks ? 25 : 12
    let repairs = one.map { [$0] } ?? Set(Repair.allCases)
    var cast = VillagerCast(), out = Writer(), most = 0
    var world = World(width: 40, height: 6, fill: .clay)
    for x in 0..<40 { world[x, 5] = Tile(.bedrock) }
    var game = Game(world: world), miner = Miner(), mesh = Mesh(), steps = 0, middle = game.player.position.x
    // Walks to the right and rests beside somebody now and then.
    func move(_ t: Double) -> Double { t < 1 || t.truncatingRemainder(dividingBy: 9.5) < 5 ? 0 : name == "back" ? -0.35 : 0.35 }
    func path(_ t: Double) -> Double {
        guard let one else { return -9 }
        let home = Villager(one).position.x
        return t < 8 ? home - 5 : home - 5 + 3.8 * min((t - 8) / 2, 1) + (t > 15 ? (t - 15) * 1.2 : 0)
    }
    if one != nil { cast.update(0, repairs: [], position: Vec2(0, 0), reach: Vec2(40, 8)) { _ in true } }
    for frame in 0..<Int(seconds * rate) {
        let now = Double(frame) / rate, input = Input(move: Vec2(walks ? move(now) : 0, 0))
        var events: [Event] = []
        while Double(steps) * Game.step <= now { events += game.advance(input); steps += 1 }
        let player = game.player.position, place = walks ? player : Vec2(path(now), 0)
        cast.update(1 / rate, repairs: repairs, position: place, reach: Vec2(walks ? 1.2 : 40, 8)) { _ in true }
        middle = walks ? middle + (player.x + (name == "back" ? -0.4 : 0.4) - middle) * (1 - exp(-3 / rate)) : one == nil ? 20 : (cast.villagers.first?.position.x ?? 0)
        out.put(SIMD8<Float>(Float(now), Float(middle), 0, -99, 0, 0, 1, 0))
        out.put(Int32(cast.figures.count + (walks ? 1 : 0)))
        for figure in cast.figures { out.put(figure.mesh); most = max(most, figure.mesh.indices.count / 3) }
        if walks {
            miner.update(1 / rate, position: player, player: game.player, input: input, pack: [:], capacity: 10, digging: nil, friend: nil, events: events)
            miner.draw(into: &mesh)
            out.put(mesh)
        }
    }
    try out.data.write(to: folder.appendingPathComponent(name + ".bin"))
    print(name, "most triangles in one villager", most)
}
let inks = Ink.allCases.map { "\($0.rawValue) \(String($0.hex, radix: 16))" }.joined(separator: "\n")
try inks.write(to: folder.appendingPathComponent("inks.txt"), atomically: true, encoding: .utf8)
