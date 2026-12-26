import GameCore

/// What the parts of the long street sound like, on top of the village's own air and music.
/// It names files and says how loud they are, and the app plays them.
public enum TownSounds: CaseIterable, Sendable {
    case harbour, market, crafts, temple

    /// From where to where it reaches along the street, in tiles. The centre, between market and craftspeople, belongs to nobody.
    var reach: ClosedRange<Double> {
        switch self {
        case .harbour: -40 ... -17
        case .market: -17...4
        case .crafts: 22...52
        case .temple: 52...80
        }
    }

    /// Its people come back with these.
    var repairs: Set<Repair> {
        switch self {
        case .harbour: [.windmill, .boathouse, .fishMarket]
        case .market: [.storehouse, .assayOffice, .stampOffice, .teahouse]
        case .crafts: [.forge, .carpenter, .toolmaker, .pottery, .glassworks, .herbGarden]
        case .temple: [.bathhouse, .observatory, .festivalHall, .pagoda]
        }
    }

    /// How much of it can be heard while nobody lives there: the sea and the pines go on without people.
    private var wild: Float { self == .harbour || self == .temple ? 0.5 : 0 }

    /// Tiles over which one part gives way to the next.
    static let fade = 6.0

    /// 1 inside, 0.5 on its border and 0 a little way beyond.
    func nearness(_ x: Double) -> Float {
        // Nothing lies beyond the two ends of the street, so there is nothing to fade to.
        let left = reach.lowerBound <= -40 ? 1 : (x - reach.lowerBound) / Self.fade + 0.5
        let right = reach.upperBound >= 80 ? 1 : (reach.upperBound - x) / Self.fade + 0.5
        return Float(min(max(min(left, right), 0), 1))
    }

    public var ambience: String { "ambient_town_\(self)" }
    public var music: String { "music_town_\(self)" }
    public static let empty = "ambient_town_empty"

    /// Volumes by file name for somebody at `x` in the street. What is silent is left out.
    /// The music is a part for any of the village's pieces, and must not play without one.
    public static func volumes(at x: Double, repairs: Set<Repair>, isDark: Bool = false) -> [String: Float] {
        var volumes: [String: Float] = [:]
        for part in allCases {
            let near = part.nearness(x)
            guard near > 0 else { continue }
            let life = Float(part.repairs.intersection(repairs).count) / Float(part.repairs.count)
            // Shops and workshops grow quiet after dark. The sea doesn't.
            let awake = isDark && part.wild == 0 ? life * 0.35 : life
            volumes[part.ambience] = near * (part.wild + (1 - part.wild) * awake)
            volumes[empty, default: 0] += near * (1 - life)
            // The first neighbour to come home brings an instrument along.
            volumes[part.music] = life > 0 ? near * (0.4 + 0.6 * life) : 0
        }
        return volumes.filter { $0.value > 0 }
    }
}
