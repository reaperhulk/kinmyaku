// Writes the villagers' triangles, frame by frame, for Tools/preview.py.
// Usage: VillagerPreview OUT_FOLDER [FRAMES_PER_SECOND [SCENE...]]       scenes: street, visit, or the name of a repair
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
    // The street stands still for a look at everybody. In the others the miner comes by, stops for a wave and goes on.
    let one = Repair(rawValue: name), seconds = one == nil ? 12.0 : 24
    let repairs = one.map { [$0] } ?? Set(Repair.allCases)
    var cast = VillagerCast(), out = Writer(), most = 0
    func path(_ t: Double) -> Double {
        guard let one else { return name == "visit" ? 12 + 1.9 * t : -9 }
        let home = Villager(one).position.x
        return t < 8 ? home - 5 : home - 5 + 3.8 * min((t - 8) / 2, 1) + (t > 15 ? (t - 15) * 1.2 : 0)
    }
    if one != nil { cast.update(0, repairs: [], position: Vec2(0, 0), reach: Vec2(40, 8)) { _ in true } }
    for frame in 0..<Int(seconds * rate) {
        let now = Double(frame) / rate, x = path(now)
        cast.update(1 / rate, repairs: repairs, position: Vec2(x, 0), reach: Vec2(40, 8)) { _ in true }
        let middle = one == nil ? x : (cast.villagers.first?.position.x ?? 0)
        out.put(SIMD8<Float>(Float(now), Float(middle), 0, -99, 0, 0, 1, 0))
        out.put(Int32(cast.figures.count))
        for figure in cast.figures { out.put(figure.mesh); most = max(most, figure.mesh.indices.count / 3) }
    }
    try out.data.write(to: folder.appendingPathComponent(name + ".bin"))
    print(name, "most triangles in one villager", most)
}
let inks = Ink.allCases.map { "\($0.rawValue) \(String($0.hex, radix: 16))" }.joined(separator: "\n")
try inks.write(to: folder.appendingPathComponent("inks.txt"), atomically: true, encoding: .utf8)
