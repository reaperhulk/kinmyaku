import Foundation
import Testing
@testable import GameCore

@Suite struct CreatureTests {
    /// A long room with a firm floor on row 4, and the player at x.
    private func room(player x: Double, _ kind: CreatureKind, at place: Double) -> Game {
        var world = World(width: 24, height: 7)
        for x in 0..<24 { for y in 4..<7 { world[x, y] = Tile(.clay) } }
        for y in 0..<4 { world[0, y] = Tile(.bedrock); world[23, y] = Tile(.bedrock) }
        for x in 0..<24 { world[x, 0] = Tile(.bedrock) }
        if kind.home == .water { for x in 1..<23 { for y in 1..<4 { world.setWater(x, y, World.fullWater) } } }
        var game = Game(world: world)
        game.player.position = Vec2(x, 4)
        let y = switch kind.home { case .floor: 4.0; case .ceiling: 1.0; case .water: 2.5 }
        game.creatures.all = [Creature(kind, at: Vec2(place, y), roll: 0.7)]
        return game
    }

    /// Plays without touching the controls and returns every mood the creature went through.
    private func watch(_ game: inout Game, seconds: Double) -> (moods: [Creature.Mood], events: [Event]) {
        var moods = [game.creatures.all[0].mood], events: [Event] = []
        for _ in 0..<Int(seconds / Game.step) {
            events += game.advance(Input())
            if game.creatures.all[0].mood != moods.last { moods.append(game.creatures.all[0].mood) }
        }
        return (moods, events)
    }

    @Test(arguments: CreatureKind.allCases) func eachReactsAndCalmsDown(kind: CreatureKind) {
        // The seal plays, and the fox pounces, without being startled first.
        var game = room(player: 12, kind, at: 13.6)
        game.player.health = 1000
        let moods = watch(&game, seconds: 16).moods
        #expect(moods.contains(.act), "\(moods)")
        #expect(moods.contains(.settle), "\(moods)")
        #expect(!game.creatures.all[0].isGone)
        #expect(!game.world.isSolid(Int(game.creatures.all[0].middle.x), Int(game.creatures.all[0].middle.y)))
    }

    @Test(arguments: CreatureKind.allCases) func onlySomeHurtAndAlwaysWithAWarning(kind: CreatureKind) {
        var game = room(player: 12, kind, at: 13.2)
        var warned = 0.0, wasHurt = false
        for _ in 0..<(120 * 12) {
            let health = game.player.health
            game.player.breath = Feel.breath
            _ = game.advance(Input())
            let creature = game.creatures.all[0]
            if creature.mood == .notice { warned = max(warned, creature.moodTime) }
            if game.player.health < health {
                wasHurt = true
                #expect(health - game.player.health == 1)
                #expect(warned > 0.5, "no warning")
            }
        }
        if !kind.canHurt { #expect(!wasHurt) }
    }

    @Test func pigletChargesAtThePlayerAndHurtsOnce() {
        var game = room(player: 10, .piglet, at: 12.6)
        let health = game.player.health
        let events = watch(&game, seconds: 3).events
        #expect(game.player.health == health - 1)
        #expect(events.contains { if case .creature(.piglet, .bump, _) = $0 { true } else { false } })
    }

    @Test func pigletCanBeJumpedOver() {
        var game = room(player: 10, .piglet, at: 12.6)
        let health = game.player.health
        for _ in 0..<(120 * 4) {
            let piglet = game.creatures.all[0]
            let isClose = piglet.mood == .act && piglet.position.x - game.player.position.x < 1.4
            _ = game.advance(Input(move: Vec2(isClose ? 1 : 0, 0), jump: isClose))
        }
        #expect(game.player.health == health)
    }

    @Test func penguinShovesWithoutHurting() {
        var game = room(player: 10, .penguin, at: 12.6)
        let health = game.player.health
        _ = watch(&game, seconds: 3)
        #expect(game.player.health == health)
        #expect(game.player.position.x < 9.8)
    }

    @Test func swimmersStayInTheWater() {
        for kind in [CreatureKind.puffer, .seal] {
            var game = room(player: 12, kind, at: 13)
            for _ in 0..<(120 * 20) {
                _ = game.advance(Input())
                let place = game.creatures.all[0].position
                #expect(game.world.waterLine(at: place) != nil)
            }
        }
    }

    @Test func walkersStopAtADrop() {
        var game = room(player: 3, .piglet, at: 14)
        for x in 1..<23 where !(12...16).contains(x) { game.world[x, 4] = Tile(.air) }
        game.player.position = Vec2(14, 1)
        game.creatures.all[0].rest = 100
        for _ in 0..<(120 * 30) { _ = game.advance(Input()) }
        #expect(game.creatures.all[0].position.y == 4)
    }

    /// Creatures that hurt keep away from hidden things, and none stand where the lift lands.
    @Test(arguments: 1...60) func homesAreSafe(seed: Int) {
        let world = World(seed: UInt64(seed))
        var creatures = Creatures()
        creatures.place(in: world)
        for creature in creatures.all {
            #expect(creature.kind.layer == Layer.at(depth: Int(creature.middle.y)))
            #expect(!world.isSolid(Int(creature.middle.x), Int(creature.middle.y)))
            #expect(Int(creature.home.y) % Layer.rows >= 6)
            if creature.kind.canHurt {
                #expect(world.hidden.allSatisfy { abs(Double($0.cell.x) + 0.5 - creature.home.x) > 2 || abs(Double($0.cell.y) + 1 - creature.home.y) > 1 })
            }
        }
        for layer in Layer.allCases { #expect(creatures.all.filter { $0.kind.layer == layer }.count >= 4, "\(layer) is empty") }
        let walkers = creatures.all.filter { $0.kind.home == .floor }
        for (i, one) in walkers.enumerated() {
            #expect(walkers[..<i].allSatisfy { abs($0.home.x - one.home.x) >= 1 || abs($0.home.y - one.home.y) >= 1 })
        }
    }

    /// Two that meet may pass, but they do not stay on one spot.
    @Test(arguments: [(CreatureKind.scorpion, CreatureKind.scarab), (.piglet, .tanuki), (.echidna, .meerkat), (.newt, .fox)])
    func walkersDoNotRestOnEachOther(pair: (CreatureKind, CreatureKind)) {
        // The player stands in the middle, because whatever is further than `Creatures.reach` stands still.
        var game = room(player: 12, pair.0, at: 14)
        game.creatures.all.append(Creature(pair.1, at: Vec2(14.2, 4), roll: 0.3))
        var together = 0.0, longest = 0.0
        for _ in 0..<Int(180 / Game.step) {
            for index in 0...1 { game.creatures.all[index].rest = 100 }
            _ = game.advance(Input())
            let gap = abs(game.creatures.all[0].position.x - game.creatures.all[1].position.x)
            together = gap < (pair.0.size.x + pair.1.size.x) * 0.8 ? together + Game.step : 0
            longest = max(longest, together)
        }
        #expect(longest < 3, "\(pair) stood on each other for \(longest) s")
    }

    /// Between a wall and a neighbour there is little room. They wait there, and do not turn to and fro.
    @Test func walkersDoNotTremble() {
        var quick = 0, longest = 0.0
        for seed in 1...8 {
            let world = World(seed: UInt64(seed)), player = Game(world: world).player
            var creatures = Creatures()
            creatures.place(in: world)
            for index in creatures.all.indices where creatures.all[index].kind.home == .floor { creatures.all[index].rest = 1000 }
            var turns = creatures.all.map { _ in [Double]() }, together = creatures.all.map { _ in 0.0 }
            for step in 0..<Int(120 / Game.step) {
                let time = Double(step) * Game.step
                for index in creatures.all.indices where creatures.all[index].kind.home == .floor {
                    let facing = creatures.all[index].facing, other = creatures.meeting(index)
                    creatures.all[index].meet(other)
                    _ = creatures.all[index].step(Game.step, world, player: player, lampIsLit: true)
                    together[index] = other == nil ? 0 : together[index] + Game.step
                    longest = max(longest, together[index])
                    guard creatures.all[index].facing != facing else { continue }
                    turns[index] = turns[index].filter { time - $0 < 1 } + [time]
                    if turns[index].count > 3 { quick += 1 }
                }
            }
        }
        #expect(quick == 0, "\(quick) times more than three turns in a second")
        #expect(longest < 15, "Two were in each other's way for \(longest) s")
    }

    @Test func everyKindHasRoomToLive() {
        var lives: [CreatureKind: Int] = [:]
        for seed in 1...30 { var creatures = Creatures(); creatures.place(in: World(seed: UInt64(seed))); for one in creatures.all { lives[one.kind, default: 0] += 1 } }
        for kind in CreatureKind.allCases { #expect(lives[kind, default: 0] >= kind.count * 30 * 3 / 4, "\(kind): \(lives[kind, default: 0]) in 30 mountains") }
    }

    @Test func theyAreNeverSaved() throws {
        var game = Game(world: World(seed: 3))
        _ = game.advance(Input())
        #expect(!game.creatures.all.isEmpty)
        let data = try JSONEncoder().encode(game)
        #expect(!String(decoding: data, as: UTF8.self).contains("creatures"))
        var loaded = try JSONDecoder().decode(Game.self, from: data)
        #expect(loaded.creatures.all.isEmpty)
        _ = loaded.advance(Input())
        #expect(loaded.creatures.all.count == game.creatures.all.count)
    }
}
