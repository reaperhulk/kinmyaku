import GameCore
import simd

/// Colours of the stand-in shapes and the panels. The ground's inks are in Assets/World/Ground.
enum Palette {
    static let panel = SIMD3<Float>(0.078, 0.137, 0.235)

    static let boulder = SIMD3<Float>(0.56, 0.66, 0.65)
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
    static let hutBroken = SIMD3<Float>(0.45, 0.42, 0.40)
    static let hutMended = SIMD3<Float>(0.72, 0.30, 0.22)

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
