/// The buildings the player mends with gold. Four open with each layer reached, and the shrine comes last.
public enum Repair: String, Codable, Sendable, CaseIterable, Hashable {
    case lanterns, workshop, lift, teahouse
    case bathhouse, forge, stampOffice, assayOffice
    case storehouse, carpenter, toolmaker, herbGarden
    case observatory, glassworks, pottery, windmill
    case fishMarket, boathouse, pagoda, festivalHall
    case shrine

    public var gold: Int {
        switch self {
        case .lanterns: 3
        // The lift comes early: nobody should climb the same shaft for long.
        case .lift: 4
        case .workshop: 6
        // Whoever makes better tools asks for the least in their layer, and so does the hall with the rocket, so that no level comes late.
        case .forge: 8
        case .bathhouse, .stampOffice: 9
        case .assayOffice, .toolmaker: 10
        case .storehouse, .carpenter: 11
        case .herbGarden, .glassworks: 12
        case .teahouse, .observatory, .pottery: 13
        case .windmill, .festivalHall: 14
        case .fishMarket, .boathouse: 15
        case .pagoda: 16
        case .shrine: 40
        }
    }

    /// The layer the player has to reach before this can be mended. The shrine has its own rule.
    public var layer: Layer? {
        self == .shrine ? nil : Layer(rawValue: Self.allCases.firstIndex(of: self)! / 4)
    }
}

/// What a travel stamp does when it is worn as a charm.
extension Place {
    public var layer: Layer {
        switch self {
        case .japan: .cedarRoots
        case .iceland, .antarctica: .fireAndIce
        case .jordan, .egypt, .morocco: .roseCity
        case .australia, .madagascar, .botswana, .tanzania: .redEarth
        case .ireland, .scotland, .rapaNui, .chile, .italy: .edgeOfTheSea
        }
    }

    public var charm: String {
        switch self {
        case .japan: "One more heart"
        case .iceland: "Steam throws you higher"
        case .antarctica: "The lamp burns longer"
        case .jordan: "Gems sell for more"
        case .egypt: "Hidden things call out when they are near"
        case .morocco: "Tools cost less"
        case .australia: "Higher jumps from walls"
        case .madagascar: "A stronger spring in mid-air"
        case .botswana: "Ore sometimes comes in twos"
        case .tanzania: "Run faster"
        case .ireland: "Lose nothing when you faint"
        case .scotland: "Dig faster"
        case .rapaNui: "Falling rocks never hurt"
        case .chile: "The lamp shines farther"
        case .italy: "More room in the pack"
        }
    }
}

/// Things found in the mountain that change how the player moves.
public enum Ability: String, Codable, Sendable, CaseIterable, Hashable {
    /// Paper and bamboo to drift down under, and to ride the steam with.
    case umbrella
    /// A second jump in mid-air.
    case springBoots
    /// A line that catches on rock and pulls the player to it.
    case grapple
    /// A beam that opens sealed vaults.
    case mirrorLamp
    /// Air to stay under water for as long as they like.
    case divingBell

    public var layer: Layer {
        switch self {
        case .umbrella: .cedarRoots
        case .springBoots: .fireAndIce
        case .grapple: .roseCity
        case .mirrorLamp: .redEarth
        case .divingBell: .edgeOfTheSea
        }
    }
}
