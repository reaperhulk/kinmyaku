import Foundation
import Scenery
import UIKit

/// How much the graphics chip is given to do. High shows everything. App/PERFORMANCE.md has what each part costs.
enum GraphicsLevel: Int, Comparable, Sendable {
    case low, medium, high

    static func < (one: Self, other: Self) -> Bool { one.rawValue < other.rawValue }

    /// Pixels in a point, on a screen that has `most`.
    func scale(most: CGFloat) -> CGFloat { self == .low ? min(most, 2) : most }

    /// Pictures a second, at the most.
    var frames: Int { self == .low ? 60 : 120 }

    var flourishes: Set<Flourish> {
        switch self {
        case .high: Set(Flourish.allCases)
        // Those that fill much of the screen go first.
        case .medium: Set(Flourish.allCases).subtracting([.beams, .wallLight])
        case .low: []
        }
    }
}

/// Chooses the level for a device. It goes down at once when the device needs it, and comes back up only after it has been well for a while,
/// so that the picture never flickers between two of them.
struct GraphicsJudge {
    /// Seconds without trouble before it goes back up.
    static let patience = 120.0

    /// A screen of 120 pictures a second comes with a graphics chip that has room to spare.
    let isFast: Bool
    private(set) var level: GraphicsLevel
    private var wellSince: Double?

    init(isFast: Bool) {
        self.isFast = isFast
        level = isFast ? .high : .medium
    }

    mutating func update(at time: Double, heat: ProcessInfo.ThermalState, savesPower: Bool) {
        let best = isFast ? GraphicsLevel.high : .medium
        let wanted: GraphicsLevel = savesPower || heat == .critical ? .low : heat == .serious ? (isFast ? .medium : .low) : best
        guard wanted > level else {
            (level, wellSince) = (wanted, nil)
            return
        }
        let since = wellSince ?? time
        wellSince = since
        if time - since >= Self.patience { (level, wellSince) = (wanted, nil) }
    }
}
