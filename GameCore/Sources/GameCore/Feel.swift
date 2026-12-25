/// How moving feels. Every number is here, so that two versions are easy to compare.
/// Speeds are in tiles a second. Running and jumping speeds come from the boots, in `Progress`.
enum Feel {
    /// How fast speed changes on the ground and in the air.
    static let groundGrip = 60.0, airGrip = 36.0
    /// The pull while rising, and while falling without holding jump.
    static let gravity = 32.0
    /// The pull while rising after letting go of jump, so that a tap is a short hop.
    static let hopGravity = 70.0
    /// The pull while falling with jump held.
    static let floatGravity = 20.0
    static let topFall = 18.0, topFloat = 12.0, topSlide = 3.0
    /// A jump still counts this long after leaving the ground, and this long before reaching it.
    static let lateJump = 0.09, earlyJump = 0.12
    /// How far a jump slips sideways round a corner overhead instead of stopping at it, in tiles.
    static let cornerSlip = 0.22

    static let wallPush = 4.5, wallJump = 0.92, wallLock = 0.09
}
