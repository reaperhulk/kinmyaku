import SwiftUI

/// The button of the pickaxe shows the one that she carries.
struct PickaxePlate: View {
    let level: Int
    let size: CGFloat
    let isHeld: Bool

    var body: some View {
        ZStack {
            Drawing(isHeld ? "round_paper" : "round_ink", size)
            Drawing("Tools/pickaxe_\(min(max(level, 1), 6))", size * 0.62)
        }
    }
}
