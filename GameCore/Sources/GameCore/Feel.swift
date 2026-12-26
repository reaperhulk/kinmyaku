/// How moving feels. Every number is here, so that two versions are easy to compare.
/// Speeds are in tiles a second. Running and jumping speeds come from the boots, in `Progress`.
enum Feel {
    /// How fast speed changes on the ground and in the air.
    static let groundGrip = 60.0, airGrip = 36.0, lineGrip = 14.0
    /// The pull while rising, and while falling without holding jump.
    static let gravity = 32.0
    /// The pull while rising after letting go of jump, so that a tap is a short hop.
    static let hopGravity = 70.0
    /// The pull while falling with jump held.
    static let floatGravity = 20.0
    static let topFall = 18.0, topFloat = 12.0, topSlide = 3.0
    /// Down a wall while she works at it with the pickaxe, so that she stays with one tile until it breaks.
    static let topCling = 0.5
    /// A jump still counts this long after leaving the ground, and this long before reaching it.
    static let lateJump = 0.09, earlyJump = 0.12
    /// How far a jump slips sideways round a corner overhead instead of stopping at it, in tiles.
    static let cornerSlip = 0.22

    static let wallPush = 4.5, wallJump = 0.92, wallLock = 0.09

    /// The grapple line: how far it flies, how fast it reels in, and how close it pulls, in tiles.
    static let lineReach = 6.5, lineSpeed = 11.0, lineRest = 0.55, lineJump = 0.75
    /// Under water: the pull down, the fastest sinking, and the speed of a stroke of the arms.
    static let waterGravity = 8.0, topSink = 3.2, stroke = 5.4, waterSpeed = 0.65
    /// Seconds under water before it hurts, without the diving bell.
    static let breath = 8.0
    /// Tiles that the mirror lamp's beam crosses, and seconds that a seal has to be lit.
    static let beamReach = 5, sealTime = 0.8
}
