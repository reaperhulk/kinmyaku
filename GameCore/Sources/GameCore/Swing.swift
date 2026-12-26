/// A swing of the pickaxe with its own button. It is over in a moment, so it is never saved.
public struct Swing: Codable, Sendable, Equatable {
    /// Seconds since the last one began.
    public internal(set) var age = 100.0
    public var isUnderway: Bool { age < Self.length }
    var wasHeld = false, hasStruck = false

    /// Seconds one takes, and the part of it in which it can meet an animal. Held down, the button swings again and again.
    public static let length = 0.32
    static let hits = 0.03...0.22
    /// Tiles from her middle that it reaches.
    static let reach = 1.3
}

// Leaves the swing out of saves, so that it never changes the format of one.
extension KeyedDecodingContainer {
    func decode(_: Swing.Type, forKey key: Key) throws -> Swing { Swing() }
}
extension KeyedEncodingContainer {
    mutating func encode(_: Swing, forKey key: Key) throws {}
}

extension Game {
    mutating func swingPickaxe(_ input: Input, _ dt: Double, _ events: inout [Event]) {
        swing.age += dt
        if input.swing, !swing.isUnderway {
            (swing.age, swing.hasStruck) = (0, false)
            events.append(.swung)
        } else if input.swing, !swing.wasHeld, swing.age > 0.2 {
            // Quick taps count, once the pickaxe has come far enough round.
            (swing.age, swing.hasStruck) = (0, false)
            events.append(.swung)
        }
        swing.wasHeld = input.swing
        if !swing.hasStruck, Swing.hits.contains(swing.age) { swing.hasStruck = strikeAnimal(input, &events) }
    }
}
