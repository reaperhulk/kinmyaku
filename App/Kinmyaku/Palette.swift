import GameCore
import simd

/// Colours of the stand-in shapes and the panels. The ground's inks are in Assets/World/Ground.
enum Palette {
    static let panel = SIMD3<Float>(0.078, 0.137, 0.235)

    static let lamp = SIMD3<Float>(1.0, 0.85, 0.45)

    static let stamp = SIMD3<Float>(0.80, 0.22, 0.20)

    static func ore(_ ore: Ore) -> SIMD3<Float> {
        switch ore {
        case .copper: SIMD3(0.86, 0.48, 0.28)
        case .silver: SIMD3(0.85, 0.88, 0.92)
        case .amethyst: SIMD3(0.66, 0.38, 0.88)
        case .gold: SIMD3(1.0, 0.80, 0.22)
        case .opal: SIMD3(0.55, 0.86, 0.80)
        case .pearl: SIMD3(0.96, 0.92, 0.88)
        }
    }
}
