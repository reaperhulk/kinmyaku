import Foundation
import Testing
@testable import GameCore

/// Leaving at any moment loses nothing.
@Suite struct KeepingTests {
    private func inFolder(_ body: (URL) throws -> Void) throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try body(folder)
    }

    /// Everything in a save, one value a line. A set is written in any order, so lists are sorted.
    private func words(_ game: Game) throws -> [String: String] {
        func text(_ value: Any) -> String {
            switch value {
            case let box as [String: Any]: "{" + box.map { "\($0.key):\(text($0.value))" }.sorted().joined(separator: ",") + "}"
            case let list as [Any]: "[" + list.map(text).sorted().joined(separator: ",") + "]"
            default: "\(value)"
            }
        }
        var all = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(game)) as? [String: Any])
        for (key, value) in try #require(all["world"] as? [String: Any]) { all["world.\(key)"] = value }
        all["world"] = nil
        return all.mapValues(text)
    }

    /// Wherever she is, in the air, on the line, under water or half through a rock, the save brings back the very same game.
    @Test(arguments: 1...40) func anyMomentComesBackAsItWas(seed: Int) throws {
        try inFolder { folder in
            let store = SaveStore(directory: folder)
            var random = SplitMix64(seed: UInt64(seed) &* 131)
            var game = Game(world: World(seed: UInt64(seed)))
            game.progress.gold = 60
            for repair in Repair.allCases { game.progress.make(repair) }
            game.progress.finds = Set(Ability.allCases.map(Find.ability))
            let ledges = Layer.allCases.flatMap { game.world.ledges(in: $0) }
            var input = Input()
            for step in 0..<(30 * 120) {
                if step % 1200 == 0, let ledge = ledges.randomElement(using: &random) {
                    game.player.position = Vec2(Double(ledge.x) + 0.5, Double(ledge.y + 1))
                }
                if step % 24 == 0 {
                    let ways = [Vec2(1, 0), Vec2(-1, 0), Vec2(0, 1), Vec2(0, 1), Vec2(0, -1), Vec2(0.7, -0.7)]
                    input = Input(move: ways.randomElement(using: &random)!, jump: Bool.random(using: &random), tool: Bool.random(using: &random))
                }
                _ = game.advance(input)
                guard step % 251 == 0 else { continue }
                try store.save(game)
                let loaded = try #require(store.load())
                #expect(loaded.player == game.player)
                let (before, after) = (try words(game), try words(loaded))
                let changed = before.keys.filter { before[$0] != after[$0] }.sorted()
                #expect(changed.isEmpty, "seed \(seed), step \(step)")
            }
        }
    }

    @Test func onlyTheNewestCounts() throws {
        try inFolder { folder in
            let store = SaveStore(directory: folder), keeper = SaveKeeper(store)
            var game = Game(world: World(seed: 3))
            for coins in 1...50 {
                game.progress.coins = coins
                keeper.keep(game)
            }
            keeper.finish()
            #expect(store.load()?.progress.coins == 50 && keeper.error == nil)
        }
    }

    /// The power goes in the middle of a save, at each of its steps.
    @Test func aBrokenSaveLeavesTheOneBefore() throws {
        try inFolder { folder in
            let store = SaveStore(directory: folder)
            let current = folder.appending(path: "kinmyaku.save"), next = folder.appending(path: "kinmyaku.next.save")
            var game = Game(world: World(seed: 3))
            for coins in 1...2 {
                game.progress.coins = coins
                try store.save(game)
            }
            let whole = try Data(contentsOf: current)
            // Half written.
            try whole.prefix(whole.count / 2).write(to: next)
            #expect(store.load()?.progress.coins == 2)
            // The old one has moved aside, and the new one is not there yet.
            try FileManager.default.removeItem(at: current)
            #expect(store.load()?.progress.coins == 1)
            // And play goes on from there.
            game.progress.coins = 3
            try store.save(game)
            #expect(store.load()?.progress.coins == 3)
        }
    }

    /// Nothing can be written, so what was there stays, and the game can say so.
    @Test func aFailedSaveIsKnownAndHarmsNothing() throws {
        try inFolder { folder in
            let store = SaveStore(directory: folder), keeper = SaveKeeper(store)
            var game = Game(world: World(seed: 3))
            game.progress.coins = 1
            keeper.keep(game)
            keeper.finish()
            // A full folder where the new save should go stands for a full phone.
            let next = folder.appending(path: "kinmyaku.next.save")
            let away = folder.appendingPathExtension("away")
            try FileManager.default.moveItem(at: folder, to: away)
            keeper.keep(game)
            keeper.finish()
            #expect(keeper.error != nil)
            try FileManager.default.moveItem(at: away, to: folder)
            #expect(store.load()?.progress.coins == 1 && !FileManager.default.fileExists(atPath: next.path))
            game.progress.coins = 2
            keeper.keep(game)
            keeper.finish()
            #expect(keeper.error == nil && store.load()?.progress.coins == 2)
        }
    }

    /// How long one save takes. It happens beside the game, so this is about the battery.
    @Test func aSaveIsQuick() throws {
        try inFolder { folder in
            let store = SaveStore(directory: folder), game = Game(world: World(seed: 3))
            try store.save(game)
            let time = try ContinuousClock().measure { for _ in 0..<20 { try store.save(game, trusting: true) } }
            let size = try Data(contentsOf: folder.appending(path: "kinmyaku.save")).count
            print("a save takes \(time / 20) and \(size) bytes")
            #expect(size < 200_000)
        }
    }
}
