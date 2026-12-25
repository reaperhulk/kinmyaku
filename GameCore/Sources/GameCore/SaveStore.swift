import Foundation

/// Keeps one saved game and the one before it, so an interrupted write never loses the mountain.
public struct SaveStore: Sendable {
    private struct Envelope: Codable { var version: Int; var game: Game }
    public static let version = 2

    /// Turns the game in a save of each older version into the next version, as plain JSON.
    /// Once a version has been on her phone it needs a step here and a file in Tests/GameCoreTests/Saves.
    private static let upgrades: [Int: @Sendable (inout [String: Any]) -> Void] = [:]

    private let current: URL
    private let previous: URL

    public init(directory: URL) {
        current = directory.appending(path: "kinmyaku.save")
        previous = directory.appending(path: "kinmyaku.previous.save")
    }

    public func save(_ game: Game) throws {
        let data = try JSONEncoder().encode(Envelope(version: Self.version, game: game))
        if (try? read(current)) != nil {
            try? FileManager.default.removeItem(at: previous)
            try FileManager.default.copyItem(at: current, to: previous)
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
        return try JSONDecoder().decode(Envelope.self, from: data).game
    }
}
