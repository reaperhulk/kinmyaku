/// Every few minutes under the ground Finn hands her a pebble. One in ten is a gem, and he likes them all the same.
///
/// When the next one comes follows from the time she has played, so there is nothing to save.
public struct FinnsPockets: Codable, Sendable, Equatable {
    var given: Int?
}

extension KeyedDecodingContainer {
    func decode(_: FinnsPockets.Type, forKey key: Key) throws -> FinnsPockets { FinnsPockets() }
}
extension KeyedEncodingContainer {
    mutating func encode(_: FinnsPockets, forKey key: Key) throws {}
}

public enum Pebble {
    static let everySeconds = 160.0, gem = 6

    /// What the game says about each, over and over again.
    static let words = [
        "Finn hands you a pebble", "Finn hands you a pebble. It's still warm", "Finn hands you a pebble, and waits. You say thank you. He nods",
        "Finn hands you half a pebble", "Finn hands you a pebble. He'd like it back. No, he wouldn't", "Finn hands you a very small pebble",
        "Finn hands you a pebble. This one shines", "Finn hands you a pebble. It may be the one from before",
        "Finn hands you two pebbles. One is a crumb", "Finn hands you a pebble. He kissed it first",
    ]

    public static func words(for number: Int) -> String { words[number % words.count] }
}

extension Game {
    mutating func takePebble(_ events: inout [Event]) {
        let now = Int(time / Pebble.everySeconds)
        guard let given = finnsPockets.given, progress.finds.contains(.finn) else { finnsPockets.given = now; return }
        // Only when she has a moment for it.
        guard now > given, !isAtSurface, player.grounded, abs(player.velocity.x) < 0.5, finnsWord.door == nil, !isUnderWater else { return }
        finnsPockets.given = now
        events.append(.handedPebble(now))
        if now % Pebble.words.count == Pebble.gem {
            let p = player.position, gems: [Ore] = [.amethyst, .opal, .pearl]
            take(gems[now / Pebble.words.count % gems.count], from: Cell(Int(p.x), Int(p.y - 0.5)), &events)
        }
    }
}
