/// What flies when a kind of ground is dug, as listed in Assets/World/digging.json.
public struct Debris: Decodable, Sendable, Equatable {
    /// The kinds of piece and of dust, and of cracks if this ground has its own.
    public let bits, powder: String, split: String?
    /// How fast the pieces fall, how high they jump, and how many there are.
    public let fall, jump: Float, count: Int
    /// From 0 to 1.
    public let sparkle: Float

    public static let plain = Debris(bits: "stone", powder: "stone", split: nil, fall: 18, jump: 1, count: 7, sparkle: 0)
}
