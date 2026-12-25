import simd

/// Stand-in for the game rules: a marker that walks and jumps on flat ground.
/// Units are tiles; y is positive downwards and the ground is y = 0.
struct PlaceholderWorld {
    private(set) var position = SIMD2<Float>(0, -0.5)
    private(set) var previous = SIMD2<Float>(0, -0.5)
    private var fallSpeed: Float = 0

    mutating func step(stick: SIMD2<Float>, jump: Bool) {
        let dt = Float(FixedStepLoop.step)
        previous = position
        position.x += stick.x * 6 * dt
        if jump, position.y >= -0.5 { fallSpeed = -11 }
        fallSpeed += 30 * dt
        position.y += fallSpeed * dt
        if position.y >= -0.5 {
            position.y = -0.5
            fallSpeed = 0
        }
    }

    func drawnPosition(blend: Float) -> SIMD2<Float> {
        previous + (position - previous) * blend
    }
}
