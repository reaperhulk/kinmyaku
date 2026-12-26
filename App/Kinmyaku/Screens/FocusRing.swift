import SwiftUI

/// The ring around what a controller or a keyboard has chosen: a seam of gold between two edges of ink, so it can be seen on paper, on cloth and on a gold button.
/// It lies in an overlay and reaches 8 points beyond what it surrounds.
struct FocusRing: View {
    /// For the round buttons, whose ring is a circle.
    var isRound = false
    @Environment(\.accessibilityReduceMotion) private var isStill

    var body: some View {
        Group {
            if isRound { ScreenArt.image("focus_round").resizable() } else { ScreenArt.stretching("focus_ring", 26, 26, 26, 26) }
        }
        .padding(-8)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        // It closes in on the button.
        .transition(isStill ? .opacity : .scale(scale: 1.06).combined(with: .opacity))
    }
}
