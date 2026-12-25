import Foundation

/// Keeps one saved game and the one before it, so an interrupted write never loses the mountain.
public struct SaveStore: Sendable {
    private struct Envelope: Codable { var version: Int; var game: Game }
    public static let version = 2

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
        let envelope = try JSONDecoder().decode(Envelope.self, from: Data(contentsOf: url))
        guard envelope.version == Self.version else { throw CocoaError(.coderReadCorrupt) }
        return envelope.game
    }
}
