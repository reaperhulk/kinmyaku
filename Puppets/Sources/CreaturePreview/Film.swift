import Foundation
import GameCore
import Puppets
import Scenery

/// Writes 30 frames a second of a creature in its own cave, each as the app would draw it. The miner walks up to it and back.
@MainActor func film(_ words: [String]) throws {
    guard words.count == 5, let seed = UInt64(words[2]), let seconds = Double(words[4]),
          let kind = CreatureKind.allCases.first(where: { "\($0)" == words[3] }) else { fatalError("see the top of main.swift") }
    var sheets: [SceneName: PartSheet] = [:]
    for set in SceneName.allCases { sheets[set] = try PartSheet(contentsOf: URL(filePath: words[0]).appending(path: "\(set.rawValue)/parts.json")) }
    var game = Game(world: World(seed: seed))
    var scenery = Scenery(game.world, sheets: sheets), cast = Cast()
    guard let (index, side) = game.visit(kind) else { fatalError("none in this mountain") }
    // A little time first, so that hair and grass have settled. The creature is asleep to the world till then.
    let across: Float = 5.6, reach = SIMD2<Float>(across / 2, across * 0.375), start = game.player.position
    var steps = 0, events: [Event] = []
    let homely = game.creatures.all[index].home
    for frame in -45..<Int(seconds * 30) {
        let now = Double(max(frame, 0)) / 30, x = game.player.position.x, creature = game.creatures.all[index]
        let walks = now > 1.2 && now < 2.8 && abs(creature.position.x - x) > 1.1, leaves = now > seconds - 1.8 && abs(x - start.x) > 0.2
        let input = Input(move: Vec2(frame < 0 ? 0 : walks ? -0.75 * side : leaves ? 0.7 * side : 0, 0))
        for step in 0..<4 {
            // Two small steps of the picture for each frame of the film.
            game.refresh()
            let now = game.advance(input)
            events += now
            for event in now { scenery.handle(event, player: SIMD2(Float(game.player.position.x), Float(game.player.position.y)), time: Double(steps) / 120) }
            steps += 1
            guard step % 2 == 1 else { continue }
            cast.update(1 / 60, game, position: game.player.position, input: input, events: events, reach: Vec2(5, 4))
            events = []
        }
        let feet = SIMD2(Float(game.player.position.x), Float(game.player.position.y)), time = Double(steps) / 120
        scenery.update(game.world, player: feet, speed: Float(game.player.velocity.x), elapsed: 1 / 30)
        guard frame >= 0 else { continue }
        let middle = SIMD2(Float(homely.x + start.x) / 2, Float(kind.home == .floor ? homely.y : start.y) - 0.95)
        let view = View(camera: middle, reach: reach), picture = scenery.picture(game, view, time: time, blend: 1)
        let map = GroundMap(game.world, cuts: FreshCuts(), at: time, rows: Int(middle.y - reach.y) - 1 ... Int(middle.y + reach.y) + 1)
        let lamps = Lamps.list(for: game, feet: feet, lantern: SIMD2<Float>(cast.miner.lamp), brightness: Float(cast.miner.lampBrightness), time: time, reach: reach, glows: picture.glows)
        var data = Data()
        func put<T>(_ values: [T]) { values.withUnsafeBytes { data.append(contentsOf: $0) } }
        put([Int32(map.width), Int32(map.height), Int32(lamps.count), Int32(picture.instances.count), Int32(picture.batches.count)])
        put([middle.x, middle.y, feet.x, feet.y, Float(time), across])
        put(map.texels)
        for lamp in lamps { put([lamp.position.x, lamp.position.y, lamp.radius, lamp.strength, lamp.violet, 0]) }
        put(picture.instances)
        for batch in picture.batches { put([Int32(SceneName.allCases.firstIndex(of: batch.set)!), Int32(batch.range.lowerBound), Int32(batch.range.count), batch.inFront ? 1 : 0]) }
        put((0..<128).map { raw -> SIMD4<Float> in
            guard let hex = Ink(rawValue: UInt32(raw))?.hex else { return .zero }
            return SIMD4(Float(hex >> 16 & 255), Float(hex >> 8 & 255), Float(hex & 255), 255) / 255
        })
        put([Int32(cast.figures.count)])
        for figure in cast.figures {
            put([Int32(figure.mesh.vertices.count), Int32(figure.mesh.indices.count)])
            put([figure.opacity])
            put(figure.mesh.forTools.corners)
            put(figure.mesh.forTools.order)
        }
        try data.write(to: URL(filePath: words[1]).appending(path: String(format: "\(kind)-%04d.bin", frame)))
    }
}
