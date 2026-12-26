import Foundation

/// Keeps one saved game and the one before it, so an interrupted write never loses the mountain.
public struct SaveStore: Sendable {
    private struct Envelope: Codable { var version: Int; var game: Game }
    public static let version = 7

    /// Turns the game in a save of each older version into the next version, as plain JSON.
    /// Once a version has been on her phone it needs a step here and a file in Tests/GameCoreTests/Saves.
    private static let upgrades: [Int: @Sendable (inout [String: Any]) -> Void] = [
        // Water, loose sand and three more abilities.
        2: { game in
            var world = game["world"] as? [String: Any] ?? [:], player = game["player"] as? [String: Any] ?? [:]
            let tiles = (world["tiles"] as? String).flatMap { Data(base64Encoded: $0) }?.count ?? 0
            world["water"] = Data(count: tiles).base64EncodedString()
            world["restless"] = [Any]()
            player["breath"] = Feel.breath
            player["isSwimming"] = false
            game["world"] = world
            game["player"] = player
            game["toolWasHeld"] = false
            game["mirrorHeat"] = 0
            game["flowClock"] = 0
        },
        // Hand-made rooms.
        3: { game in
            var world = game["world"] as? [String: Any] ?? [:]
            world["rooms"] = [Any]()
            game["world"] = world
        },
        // The passage into the Seam, which only new mountains have. The world itself adds things to break open where they fit.
        4: { game in
            var world = game["world"] as? [String: Any] ?? [:]
            world["plan"] = (world["rooms"] as? [Any] ?? []).isEmpty ? 1 : 2
            game["world"] = world
        },
        // Ropes, and lift stops halfway down each layer. The stops above the deepest one she knows are open.
        5: { game in
            var progress = game["progress"] as? [String: Any] ?? [:]
            progress["ropes"] = 0
            let reached = Set((progress["reached"] as? [Any] ?? []).compactMap { ($0 as? NSNumber)?.intValue })
            progress["reached"] = (reached.union(reached.filter { (1...5).contains($0) }.map { $0 + 5 })).sorted()
            game["progress"] = progress
            // Achievements. `decode` then works out what has been done already.
            game["deeds"] = ["earned": [Any](), "animalsMet": [Any](), "tilesDug": 0, "steamRides": 0, "vaultsOpened": 0] as [String: Any]
        },
        // Crackers and the rocket. The world itself hides the umbrella and the treasures.
        6: { game in
            var progress = game["progress"] as? [String: Any] ?? [:]
            progress["crackers"] = 0
            progress["hasRocket"] = false
            game["progress"] = progress
            game["gear"] = ["crackers": [Any](), "fuel": Gear.flight, "isFlying": false, "isDrifting": false, "unhurt": 0,
                            "hasRisen": false, "hasUsedKnot": false] as [String: Any]
        },
    ]

    private let current: URL
    private let previous: URL
    /// A save that this game cannot read, from a version too old or too new. It is never lost, and the first one stays.
    private let unreadable: URL

    public init(directory: URL) {
        current = directory.appending(path: "kinmyaku.save")
        previous = directory.appending(path: "kinmyaku.previous.save")
        unreadable = directory.appending(path: "kinmyaku.unreadable.save")
    }

    public func save(_ game: Game) throws {
        let data = try JSONEncoder().encode(Envelope(version: Self.version, game: game))
        if (try? read(current)) != nil {
            try? FileManager.default.removeItem(at: previous)
            try FileManager.default.copyItem(at: current, to: previous)
        } else {
            // Does nothing when there is no save yet, or when one was put aside before.
            try? FileManager.default.copyItem(at: current, to: unreadable)
        }
        try data.write(to: current, options: .atomic)
    }

    /// The newest save that can be read, or nil when there is none.
    public func load() -> Game? { (try? read(current)) ?? (try? read(previous)) }

    private func read(_ url: URL) throws -> Game {
        try Self.decode(Data(contentsOf: url))
    }

    static func decode(_ data: Data) throws -> Game {
        struct Header: Decodable { var version: Int }
        let version = try JSONDecoder().decode(Header.self, from: data).version
        var data = data
        if version != Self.version {
            guard version < Self.version,
                  var envelope = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  var game = envelope["game"] as? [String: Any]
            else { throw CocoaError(.coderReadCorrupt) }
            for old in version..<Self.version {
                guard let upgrade = upgrades[old] else { throw CocoaError(.coderReadCorrupt) }
                upgrade(&game)
            }
            envelope["version"] = Self.version
            envelope["game"] = game
            data = try JSONSerialization.data(withJSONObject: envelope)
        }
        var game = try JSONDecoder().decode(Envelope.self, from: data).game
        game.world.hideNewAbilities(notIn: game.progress.finds)
        // Before the new landings are cut, or they would count as dug.
        if version < 6 { game.recallDeeds() }
        game.world.addHalfwayLandings()
        game.mendStreet()
        game.world.hideTreasures(notIn: game.progress.finds)
        game.settlePlaces()
        // Without a word, because it was earned before today.
        game.earnAchievements()
        return game
    }
}
