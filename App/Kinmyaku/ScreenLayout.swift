import CoreGraphics
import Story

/// Where things go on screen, in the game view's own points.
struct ScreenLayout: Equatable, Sendable {
    enum Arrangement: Equatable, Sendable {
        /// One surface: the world fills it and the controls float on top.
        case full
        /// Half open, horizontal fold: play above, controls below.
        case stacked
        /// Half open, vertical fold: play on the left, map and pack on the right.
        case sideBySide
    }

    /// Space kept clear of the edges, from the safe area.
    struct Insets: Equatable, Sendable {
        var top: CGFloat = 0, left: CGFloat = 0, bottom: CGFloat = 0, right: CGFloat = 0
    }

    /// On a phone held upright.
    static let tileSize: CGFloat = 56
    var tile: CGFloat { CGFloat(playTile(SIMD2(Float(playArea.width), Float(playArea.height)))) }
    static let jumpRadius: CGFloat = 44
    static let toolRadius: CGFloat = 32

    let size: CGSize
    let arrangement: Arrangement
    let playArea: CGRect
    let controlArea: CGRect
    /// 0 is shut, 1 is flat. Always 1 on a phone without a hinge.
    /// For effects only: the areas come from the fold's reserved region.
    var hingeOpenness: Double
    /// For left-handed players: jump and the stick change sides.
    let jumpOnLeft: Bool

    /// `fold` is the active division region, or nil when there is nothing to split around.
    init(size: CGSize, insets: Insets = Insets(), fold: CGRect? = nil, hingeOpenness: Double = 1, jumpOnLeft: Bool = false) {
        self.size = size
        self.jumpOnLeft = jumpOnLeft
        self.hingeOpenness = min(max(hingeOpenness, 0), 1)
        let bounds = CGRect(origin: .zero, size: size)

        if let fold, fold.width > fold.height, fold.minY > 0, fold.maxY < size.height {
            arrangement = .stacked
            playArea = CGRect(x: 0, y: 0, width: size.width, height: fold.minY)
            controlArea = CGRect(x: insets.left, y: fold.maxY,
                                 width: max(0, size.width - insets.left - insets.right),
                                 height: max(0, size.height - fold.maxY - insets.bottom))
        } else if let fold, fold.height > fold.width, fold.minX > 0, fold.maxX < size.width {
            arrangement = .sideBySide
            playArea = CGRect(x: 0, y: 0, width: fold.minX, height: size.height)
            controlArea = CGRect(x: fold.maxX, y: insets.top,
                                 width: max(0, size.width - fold.maxX - insets.right),
                                 height: max(0, size.height - insets.top - insets.bottom))
        } else {
            arrangement = .full
            playArea = bounds
            controlArea = CGRect(x: insets.left, y: insets.top,
                                 width: max(0, size.width - insets.left - insets.right),
                                 height: max(0, size.height - insets.top - insets.bottom))
        }
    }

    /// The part of the screen past the fold, out to its edges. The whole screen when there is no fold to split around.
    var controlHalf: CGRect {
        switch arrangement {
        case .full: CGRect(origin: .zero, size: size)
        case .stacked: CGRect(x: 0, y: controlArea.minY, width: size.width, height: size.height - controlArea.minY)
        case .sideBySide: CGRect(x: controlArea.minX, y: 0, width: size.width - controlArea.minX, height: size.height)
        }
    }

    /// The corner with the camera of a closed Duo. The system keeps a whole strip clear for it, on that side only.
    var cameraCorner: CGRect? {
        let left = controlArea.minX, right = size.width - controlArea.maxX
        guard arrangement == .full, (left > 0) != (right > 0) else { return nil }
        let side = max(left, right)
        return CGRect(x: left > 0 ? 0 : size.width - side, y: 0, width: side, height: side)
    }

    /// Where words may lie over the world, apart from that corner.
    var wordArea: CGRect {
        guard arrangement == .full else { return playArea }
        return cameraCorner == nil ? controlArea : CGRect(x: 0, y: controlArea.minY, width: size.width, height: controlArea.height)
    }

    /// A touch that starts here raises the floating stick under the thumb.
    var stickZone: CGRect {
        switch arrangement {
        case .full: CGRect(x: jumpOnLeft ? size.width / 2 : 0, y: 0, width: size.width / 2, height: size.height)
        case .stacked: CGRect(x: jumpOnLeft ? size.width / 2 : 0, y: controlArea.minY, width: size.width / 2,
                              height: size.height - controlArea.minY)
        case .sideBySide: jumpOnLeft ? controlHalf : playArea
        }
    }

    var jumpCenter: CGPoint {
        // Measured from the screen's edge, not the safe area: on a closed Duo that keeps a whole
        // strip clear for the camera in the top corner, which would push the button off the thumb.
        let margin = Self.jumpRadius + 24
        return CGPoint(x: jumpOnLeft ? margin : size.width - margin, y: controlArea.maxY - margin - thumbRise)
    }

    /// An iPad is held by its sides, not by its lower corners, so the thumbs rest higher. It grows from nothing, because a window can have any size.
    private var thumbRise: CGFloat {
        guard arrangement == .full else { return 0 }
        return min(max((min(size.width, size.height) - 670) / 80, 0), 1) * min(size.height * 0.18, 220)
    }

    /// Up and towards the middle from jump, where the thumb rolls over to it.
    var toolCenter: CGPoint { CGPoint(x: jumpCenter.x + (jumpOnLeft ? 74 : -74), y: jumpCenter.y - 66) }

    /// Beside jump, on the side of the middle.
    var pickaxeCenter: CGPoint { CGPoint(x: jumpCenter.x + (jumpOnLeft ? 98 : -98), y: jumpCenter.y + 8) }

    /// Straight above jump, a little further away than the others, so that nobody lights one by accident.
    var crackerCenter: CGPoint { CGPoint(x: jumpCenter.x + (jumpOnLeft ? -6 : 6), y: jumpCenter.y - 112) }

    enum Button: Equatable, Sendable { case jump, tool, pickaxe, cracker }

    /// The button under a thumb, which may be a little beside it. Between two of them it is the one whose edge is nearer.
    func button(at point: CGPoint, hasTool: Bool, hasCracker: Bool = false) -> Button? {
        buttons(hasTool: hasTool, hasCracker: hasCracker).map { ($0.0, hypot(point.x - $0.1.x, point.y - $0.1.y) - $0.2, $0.3) }
            .filter { $0.1 <= $0.2 }.min { $0.1 < $1.1 }?.0
    }

    /// Each with its middle, its radius, and how far beside it a thumb may land.
    private func buttons(hasTool: Bool, hasCracker: Bool) -> [(Button, CGPoint, CGFloat, CGFloat)] {
        [(.jump, jumpCenter, Self.jumpRadius, 20), (.pickaxe, pickaxeCenter, Self.toolRadius, 14)]
            + (hasTool ? [(.tool, toolCenter, Self.toolRadius, 16)] : [])
            + (hasCracker ? [(.cracker, crackerCenter, Self.toolRadius, 8)] : [])
    }

    /// The nearest place straight above, for the middle of something so large, where no button lies on it.
    func clearOfButtons(_ place: CGPoint, _ size: CGSize, hasTool: Bool, hasCracker: Bool) -> CGPoint {
        var place = place
        for (_, middle, radius, _) in buttons(hasTool: hasTool, hasCracker: hasCracker).sorted(by: { $0.1.y > $1.1.y })
        where abs(place.x - middle.x) < radius + size.width / 2 && abs(place.y - middle.y) < radius + size.height / 2 {
            place.y = middle.y - radius - size.height / 2
        }
        return place
    }

    /// True when things moved, as opposed to the hinge only changing angle.
    func hasSameAreas(as other: ScreenLayout) -> Bool {
        size == other.size && playArea == other.playArea && controlArea == other.controlArea && jumpOnLeft == other.jumpOnLeft
    }
}
