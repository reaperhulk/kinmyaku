import simd

/// Colours of the stand-in shapes and the panels. The ground's inks are in Assets/World/Ground.
enum Palette {
    static let panel = SIMD3<Float>(0.078, 0.137, 0.235)

    static let lamp = SIMD3<Float>(1.0, 0.85, 0.45)

    static let stamp = SIMD3<Float>(0.80, 0.22, 0.20)
}
