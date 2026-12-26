import Foundation
import Testing
@testable import GameCore

/// Promises that must hold on every mountain, however it is played. More seeds: `SEEDS=2000 swift test`.
private let seeds = Array(1...(ProcessInfo.processInfo.environment["SEEDS"].flatMap(Int.init) ?? 120))

/// Plays a whole mountain without steering: everything next to an open tile that the pickaxe can break is dug.
/// Boulders are never passed, so it reaches no more than a real player can.
private struct Surveyor {
    var world: World
    var progress = Progress()
    private var seen: [Bool]
    private var edge: [Cell]
    /// Tiles met so far that need a better pickaxe, by the level they need.
    private var waiting: [Int: [Cell]] = [:]
    /// Seals met before the mirror lamp was found.
    private var sealed: [Cell] = []
    /// Coins from everything dug so far.
    var earned = 0

    init(_ world: World) {
        self.world = world
        seen = Array(repeating: false, count: world.width * world.height)
        // The hatch is the only way in, because nobody digs in the street.
        edge = World.mouth.map { Cell($0, 0) }
    }

    mutating func explore() {
        while let cell = edge.popLast() {
            guard (0..<world.width).contains(cell.x), (0..<world.height).contains(cell.y),
                  !seen[cell.y * world.width + cell.x] else { continue }
            let tile = world[cell.x, cell.y]
            if tile.material == .seal {
                guard progress.has(.mirrorLamp) else { sealed.append(cell); continue }
            } else if tile.material != .air {
                guard world.canBeDug(cell) else { continue }
                let need = tile.material.requiredPickaxe
                guard need <= progress.level(.pickaxe) else { waiting[need, default: []].append(cell); continue }
            }
            seen[cell.y * world.width + cell.x] = true
            if tile.ore == .gold { progress.gold += 1 }
            if let ore = tile.ore { earned += ore.value; progress.coins += ore.value }
            for stop in LiftStop.allCases where cell.y >= stop.row { progress.reached.insert(stop) }
            edge += [Cell(cell.x + 1, cell.y), Cell(cell.x - 1, cell.y), Cell(cell.x, cell.y + 1), Cell(cell.x, cell.y - 1)]
        }
        for hidden in world.hidden where hidden.cell.y < 0 ? progress.hasRocket : seen[hidden.cell.y * world.width + hidden.cell.x] {
            progress.finds.insert(hidden.find)
        }
        if progress.has(.mirrorLamp), !sealed.isEmpty {
            (edge, sealed) = (sealed, [])
            explore()
        }
    }

    /// Spends as soon as it can, the way the village offers things. Returns false when nothing changed.
    mutating func spend() -> Bool {
        var changed = false
        for repair in Repair.allCases where progress.make(repair) { changed = true }
        if progress.buyRocket() { changed = true }
        while progress.buy(.pickaxe) {
            changed = true
            edge += waiting.removeValue(forKey: progress.level(.pickaxe)) ?? []
        }
        return changed
    }

    mutating func playToTheEnd() {
        repeat { explore() } while spend()
    }
}

@Suite struct InvariantTests {
    /// One mountain is enough for all three, because making it takes the most time.
    @Test(arguments: seeds) func everyMountainCanBePlayed(seed: Int) throws {
        let world = World(seed: UInt64(seed))
        canBeFinished(world)
        everyLayerOpensInTurn(world)
        try finnCanAlwaysBeReached(world)
    }

    private func canBeFinished(_ world: World) {
        var survey = Surveyor(world)
        survey.playToTheEnd()
        let progress = survey.progress
        #expect(progress.isFinished, "mended \(progress.repairs.count) of \(Repair.allCases.count)")
        for place in Place.allCases { #expect(progress.finds.contains(.stamp(place))) }
        for layer in Layer.allCases { #expect(progress.finds.contains(.elara(layer))) }
        for ability in Ability.allCases { #expect(progress.has(ability)) }
        for treasure in Treasure.allCases { #expect(progress.has(treasure), "\(treasure)") }
        // Every tool and the rocket can be bought while leaving a quarter of the ore in the ground.
        let everything = Tool.allCases.flatMap(\.prices).reduce(0, +) + Progress.rocketPrice
        #expect(survey.earned * 3 / 4 >= everything, "earned \(survey.earned) of \(everything)")
    }

    /// A layer is reached with no better pickaxe than the ones the layers above can pay for.
    private func everyLayerOpensInTurn(_ world: World) {
        var survey = Surveyor(world)
        survey.explore()
        #expect(survey.progress.reached.contains(.fireAndIce))
        #expect(survey.progress.coins >= Tool.pickaxe.prices[0])
    }

    /// The first pickaxe is enough to follow his voice from the way down to his wall, and he is safe behind it.
    private func finnCanAlwaysBeReached(_ mountain: World) throws {
        let voice = try #require(mountain.voice)
        let rows = (voice.y - 3)...voice.y, columns = (voice.x - 3)...(voice.x + 3)
        #expect(mountain.hidden.allSatisfy { !rows.contains($0.cell.y) || !columns.contains($0.cell.x) })
        var near = (0..<mountain.width).map { Cell($0, 1) }, seen = Set(near), isReached = false
        while let cell = near.popLast(), !isReached {
            for next in [Cell(cell.x - 1, cell.y), Cell(cell.x + 1, cell.y), Cell(cell.x, cell.y - 1), Cell(cell.x, cell.y + 1)] {
                guard (0..<mountain.width).contains(next.x), (1..<50).contains(next.y), !seen.contains(next) else { continue }
                let material = mountain[next.x, next.y].material
                guard material == .air || material.toughness != nil && material.requiredPickaxe == 0 else { continue }
                if mountain.hidesFinn(next) { isReached = true }
                seen.insert(next)
                near.append(next)
            }
        }
        #expect(isReached)
        var world = mountain
        world.openNursery()
        #expect(world.voice == nil && world.nursery == voice)
        for x in columns {
            #expect(rows.allSatisfy { !world.isSolid(x, $0) && world.water(x, $0) == 0 })
            #expect(world[x, voice.y + 1].material == .clay && ![.sand, .boulder].contains(world[x, voice.y - 4].material))
        }
        var survey = Surveyor(world)
        survey.playToTheEnd()
        #expect(survey.progress.isFamilyTogether)
    }

    /// Mashes the controls for a while, stopping often to check what must always be true.
    @Test(arguments: seeds.prefix(40)) func anyMomentOfPlayLeadsHome(seed: Int) throws {
        var random = SplitMix64(seed: UInt64(seed) &* 77)
        var game = Game(world: World(seed: UInt64(seed)))
        game.progress.gold = Int.random(in: 0...60, using: &random)
        for repair in Repair.allCases { game.progress.make(repair) }
        if seed % 4 < 2 { game.progress.finds = Set(Ability.allCases.map(Find.ability)) }
        let water = game.world.totalWater
        if seed % 2 == 0, let ledge = game.world.ledges(in: Layer.allCases.randomElement(using: &random)!).randomElement(using: &random) {
            game.player.position = Vec2(Double(ledge.x) + 0.5, Double(ledge.y + 1))
        }
        var input = Input()
        for step in 0..<(40 * 120) {
            if step % 24 == 0 {
                let ways = [Vec2(1, 0), Vec2(-1, 0), Vec2(0, 1), Vec2(0, 1), Vec2(0, -1), Vec2(0, 0)]
                input = Input(move: ways.randomElement(using: &random)!, jump: Bool.random(using: &random), tool: Bool.random(using: &random),
                              swing: Int.random(in: 0..<4, using: &random) == 0)
            }
            let gold = game.progress.gold + game.progress.pack[.gold, default: 0]
            _ = game.advance(input)
            #expect(game.progress.gold + game.progress.pack[.gold, default: 0] >= gold, "gold was lost")
            #expect((1...game.progress.maxHealth).contains(game.player.health))
            guard step % 600 == 0 else { continue }
            #expect(game.world.totalWater == water, "water was lost")
            guard !game.isAtSurface else { continue }

            var home = game
            home.giveUp()
            #expect(home.isAtSurface)
            for _ in 0..<120 { _ = home.advance(Input()) }
            #expect(home.isAtSurface && home.player.grounded, "fell from the village")
            #expect(home.progress.gold == game.progress.gold + game.progress.pack[.gold, default: 0])
        }
    }

    private func worth(_ game: Game) -> Int {
        var total = game.progress.coins + game.progress.pack.reduce(0) { $0 + $1.key.value * $1.value }
        total += game.world.stashes.flatMap(\.ores).reduce(0) { $0 + $1.value }
        for y in 0..<game.world.height { for x in 0..<game.world.width { total += game.world[x, y].ore?.value ?? 0 } }
        return total
    }

    /// Fainting, giving up and digging with a full pack move ore about, but the mountain never holds less in the end.
    @Test(arguments: seeds.prefix(20)) func oreIsNeverLost(seed: Int) {
        var random = SplitMix64(seed: UInt64(seed) &* 31)
        var game = Game(world: World(seed: UInt64(seed)))
        let start = worth(game)
        for trip in 0..<12 {
            var input = Input()
            for step in 0..<(8 * 120) {
                if step % 40 == 0 {
                    let ways = [Vec2(1, 0), Vec2(-1, 0), Vec2(0, 1), Vec2(0, 1)]
                    input = Input(move: ways.randomElement(using: &random)!, jump: false)
                }
                _ = game.advance(input)
            }
            // Every other trip starts with a pack that is nearly full.
            if trip % 2 == 0 { game.giveUp() } else { game.rideHomeForTests() }
            #expect(worth(game) == start)
            while !game.progress.isPackFull, let cell = game.world.takeOreForTests() { game.progress.pack[cell, default: 0] += 1 }
        }
    }

    /// With every tile that can be dug gone, there is still a village to stand in.
    @Test func villageGroundCannotAllBeDug() {
        var world = World(seed: 9)
        for y in 0..<world.height { for x in 0..<world.width where world[x, y].material.toughness != nil {
            world[x, y] = Tile(.air)
        } }
        var game = Game(world: world)
        game.player.position = Vec2(20.5, 100)
        game.giveUp()
        for _ in 0..<240 { _ = game.advance(Input()) }
        #expect(game.isAtSurface && game.player.grounded)
    }

    // MARK: Saved games

    private func savedFiles() throws -> [URL] {
        let folder = try #require(Bundle.module.url(forResource: "Saves", withExtension: nil))
        return try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }
    }

    @Test func everyOldSaveStillLoads() throws {
        let files = try savedFiles()
        #expect(!files.isEmpty)
        for file in files {
            let game = try SaveStore.decode(Data(contentsOf: file))
            #expect(game.progress.coins == 123 && game.progress.gold == 7, "\(file.lastPathComponent)")
            #expect(game.progress.repairs.contains(.lanterns) && game.progress.finds.contains(.stamp(.japan)))
            #expect(game.progress.level(.pickaxe) == 1 && game.world.width == 40)
        }
    }

    /// Fails when the shape of a save changes without a new version, because old saves would then stop loading.
    /// `WRITE_SAVE=folder swift test` writes the file for a new version.
    @Test func saveFormatChangesOnlyWithTheVersion() throws {
        var game = Game(world: World(seed: 4))
        game.progress.gold = 7 + Repair.lanterns.gold
        game.progress.make(.lanterns)
        game.progress.coins = 123 + Tool.pickaxe.prices[0]
        game.progress.buy(.pickaxe)
        game.progress.finds = [.stamp(.japan)]
        game.progress.toggle(.japan)
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try SaveStore(directory: folder).save(game)
        let data = try Data(contentsOf: folder.appending(path: "kinmyaku.save"))
        let name = "version-\(SaveStore.version).json"
        if let target = ProcessInfo.processInfo.environment["WRITE_SAVE"] {
            try data.write(to: URL(filePath: target).appending(path: name))
            return
        }
        let kept = try #require(try savedFiles().first { $0.lastPathComponent == name }, "keep a save for this version")
        #expect(try shape(data) == shape(Data(contentsOf: kept)))
    }

    /// The names and kinds of everything in a save, without the values.
    private func shape(_ data: Data) throws -> [String] {
        func walk(_ value: Any, _ path: String) -> [String] {
            switch value {
            case let box as [String: Any]: box.flatMap { walk($0.value, "\(path).\($0.key)") }
            case let list as [Any]: ["\(path)[]"] + (list.first.map { walk($0, "\(path)[]") } ?? [])
            case is String: ["\(path) text"]
            default: ["\(path) number"]
            }
        }
        return Set(walk(try JSONSerialization.jsonObject(with: data), "")).sorted()
    }
}

private extension Game {
    mutating func rideHomeForTests() {
        player.position = villageSpot
        rest()
    }
}

private extension World {
    /// Takes the first piece of ore out of the rock.
    mutating func takeOreForTests() -> Ore? {
        for y in 0..<height { for x in 0..<width {
            if let ore = self[x, y].ore, ore != .gold { self[x, y].ore = nil; return ore }
        } }
        return nil
    }
}
