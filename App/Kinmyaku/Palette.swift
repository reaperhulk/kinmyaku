import GameCore
import simd

/// Every colour in the drawn world. Stand-ins until the art style is settled.
enum Palette {
    static let sky = SIMD3<Float>(0.72, 0.80, 0.84)
    static let darkness = SIMD3<Float>(0.03, 0.04, 0.08)
    static let panel = SIMD3<Float>(0.09, 0.10, 0.16)
    static let lampLight = SIMD3<Float>(1.0, 0.93, 0.78)

    static let hair = SIMD3<Float>(0.16, 0.10, 0.20)
    static let hairStreak = SIMD3<Float>(0.58, 0.28, 0.82)
    static let skin = SIMD3<Float>(0.93, 0.77, 0.65)
    static let coat = SIMD3<Float>(0.16, 0.30, 0.52)
    static let lamp = SIMD3<Float>(1.0, 0.85, 0.45)

    static let ventCrack = SIMD3<Float>(0.75, 0.42, 0.30)
    static let steam = SIMD3<Float>(0.90, 0.94, 0.96)
    static let elara = SIMD3<Float>(0.95, 0.90, 0.80)
    static let stamp = SIMD3<Float>(0.80, 0.22, 0.20)
    static let finn = SIMD3<Float>(0.98, 0.76, 0.42)
    static let seamWall = SIMD3<Float>(0.72, 0.55, 0.20)
    static let hutBroken = SIMD3<Float>(0.45, 0.42, 0.40)
    static let hutMended = SIMD3<Float>(0.72, 0.30, 0.22)

    static func ground(_ material: GameCore.Material) -> SIMD3<Float> {
        switch material {
        case .air: sky
        case .soil: SIMD3(0.46, 0.33, 0.24)
        case .clay: SIMD3(0.62, 0.40, 0.29)
        case .stone: SIMD3(0.44, 0.48, 0.53)
        case .hardRock: SIMD3(0.25, 0.28, 0.36)
        case .boulder: SIMD3(0.58, 0.56, 0.52)
        case .bedrock: SIMD3(0.12, 0.12, 0.16)
        }
    }

    static func ore(_ ore: Ore) -> SIMD3<Float> {
        switch ore {
        case .copper: SIMD3(0.86, 0.48, 0.28)
        case .silver: SIMD3(0.85, 0.88, 0.92)
        case .amethyst: SIMD3(0.66, 0.38, 0.88)
        case .gold: SIMD3(1.0, 0.80, 0.22)
        }
    }

    /// The far wall seen through open tiles below ground.
    static func cave(_ layer: Layer) -> SIMD3<Float> {
        switch layer {
        case .cedarRoots: SIMD3(0.22, 0.17, 0.15)
        case .fireAndIce: SIMD3(0.15, 0.20, 0.27)
        case .roseCity: SIMD3(0.29, 0.17, 0.18)
        }
    }
}

/// The material number written by the world pass, for the final step to style by.
enum Surface: UInt32 {
    case sky, soil, clay, stone, hardRock, boulder, bedrock
    case copper, silver, amethyst, gold
    case cave, building, vent, steam, find, player, lamp

    init(_ material: GameCore.Material) {
        self = switch material {
        case .air: .cave
        case .soil: .soil
        case .clay: .clay
        case .stone: .stone
        case .hardRock: .hardRock
        case .boulder: .boulder
        case .bedrock: .bedrock
        }
    }

    init(_ ore: Ore) {
        self = switch ore {
        case .copper: .copper
        case .silver: .silver
        case .amethyst: .amethyst
        case .gold: .gold
        }
    }
}
