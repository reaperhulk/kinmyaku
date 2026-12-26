import Foundation

/// Turns uneven frame times into whole simulation steps of 1/120 s.
struct FixedStepLoop {
    static let step: TimeInterval = 1.0 / 120
    static let settleTime: TimeInterval = 0.25
    /// After a stall, drop time rather than run a long burst of steps.
    static let longestFrame: TimeInterval = 0.1

    private var accumulator: TimeInterval = 0
    private var lastTime: TimeInterval?
    private var frozenUntil: TimeInterval = 0

    /// How far the frame is between the last two steps, 0 to 1, for drawing.
    var blend: Float { Float(accumulator / Self.step) }

    func isFrozen(at time: TimeInterval) -> Bool { time < frozenUntil }

    /// Call on every size change. Each call restarts the wait.
    mutating func layoutChanged(at time: TimeInterval) {
        frozenUntil = time + Self.settleTime
    }

    /// Returns how many steps to run for the frame at `time`.
    /// `speed` is how many seconds of the game pass in one: less than 1 plays it slower.
    mutating func advance(to time: TimeInterval, speed: Double = 1) -> Int {
        defer { lastTime = time }
        guard let lastTime, !isFrozen(at: time) else { return 0 }
        // Time spent frozen never reaches the simulation.
        let elapsed = time - max(lastTime, frozenUntil)
        accumulator += min(max(elapsed, 0), Self.longestFrame) * speed
        let steps = Int(accumulator / Self.step + 1e-6)
        accumulator = max(0, accumulator - Double(steps) * Self.step)
        return steps
    }
}
