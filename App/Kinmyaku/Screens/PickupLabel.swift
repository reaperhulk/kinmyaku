import GameCore
import SwiftUI
import UIKit

/// The labels over the miner: what was picked up and what it is worth, the newest nearest to them. Each comes up from below and floats away.
/// Deep down there is something to pick up all the time. So each label is a finished picture that the system moves without the app, or
/// frames of the game would come late.
struct PickupStack: UIViewRepresentable {
    let pickups: [Pickup]
    /// Just above the head, in the space that this view fills.
    let point: CGPoint
    /// Where the labels may be.
    let area: CGRect
    /// A card at the top takes room, so there are fewer labels and they stay below it.
    var isCardUp = false
    @Environment(\.accessibilityReduceMotion) private var isStill

    /// Half of the widest label, so that none runs off the side.
    private static let halfWidth: CGFloat = 124
    private static let height: CGFloat = 190
    /// From the top of the area to under a card, and the two labels below that.
    private static let underCard: CGFloat = 320

    func makeUIView(context: Context) -> PickupLabels { PickupLabels() }

    func updateUIView(_ view: PickupLabels, context: Context) {
        let x = min(max(point.x, area.minX + Self.halfWidth), max(area.maxX - Self.halfWidth, area.minX + Self.halfWidth))
        // A low screen has room for fewer.
        let isLow = area.height < 500
        view.show(pickups.suffix(isCardUp ? (isLow ? 1 : 2) : isLow ? 3 : PickupLog.most), isStill: isStill)
        view.move(to: CGPoint(x: x, y: max(point.y, area.minY + (isCardUp && !isLow ? Self.underCard : Self.height))))
    }
}

final class PickupLabels: UIView {
    private struct Label {
        /// The words lie over the rays.
        let whole = CALayer(), rays: CALayer?, ore = CALayer(), words = CALayer()
        var pickup: Pickup
        var size: CGSize
        /// Of its middle, up from the lowest edge.
        var height: CGFloat = 0
    }

    /// Everything hangs on this one, with its origin over her head.
    private let place = CALayer()
    private var labels: [Label] = []
    private static let gap: CGFloat = 3, seconds = 0.35

    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        accessibilityTraits = .staticText
        layer.addSublayer(place)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func move(to point: CGPoint) {
        guard !labels.isEmpty, place.position != point else { return }
        quietly { place.position = point }
    }

    func show(_ pickups: [Pickup], isStill: Bool) {
        guard pickups != labels.map(\.pickup) else { return }
        quietly {
            // The last one goes at once. If it floated away while somebody calls, frames of the game came late.
            for label in labels where !pickups.contains(where: { $0.id == label.pickup.id }) {
                if pickups.isEmpty { label.whole.removeFromSuperlayer() } else { leave(label.whole, isStill) }
            }
            let old = labels
            labels = pickups.map { pickup in
                guard var label = old.first(where: { $0.pickup.id == pickup.id }) else { return made(pickup) }
                if label.pickup != pickup {
                    label.pickup = pickup
                    dress(&label)
                }
                return label
            }
            var height: CGFloat = 0
            for index in labels.indices.reversed() {
                let middle = height + labels[index].size.height / 2, before = labels[index].height
                height += labels[index].size.height + Self.gap
                let isNew = labels[index].whole.superlayer == nil
                labels[index].height = middle
                labels[index].whole.position = CGPoint(x: 0, y: -middle)
                if isNew {
                    place.addSublayer(labels[index].whole)
                    enter(labels[index], isStill)
                } else if before != middle, !isStill {
                    slide(labels[index].whole, from: middle - before)
                }
            }
        }
        isAccessibilityElement = !labels.isEmpty
        accessibilityLabel = labels.map { label in
            let pickup = label.pickup
            return pickup.ore == .gold ? "\(pickup.count) gold, mends the village" : "\(pickup.count) \(pickup.ore.title), \(pickup.total) coins"
        }.joined(separator: ". ")
    }

    private func quietly(_ change: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        change()
        CATransaction.commit()
    }

    // MARK: Pictures

    private func made(_ pickup: Pickup) -> Label {
        var label = Label(rays: pickup.ore.rank >= 2 ? CALayer() : nil, pickup: pickup, size: .zero)
        let plaque = ScreenArt.picture("plaque")
        label.whole.contents = plaque.cgImage
        label.whole.contentsScale = plaque.scale
        label.whole.contentsCenter = CGRect(x: 14 / plaque.size.width, y: 14 / plaque.size.height, width: 1 - 28 / plaque.size.width, height: 1 - 28 / plaque.size.height)
        if let rays = label.rays {
            rays.contents = ScreenArt.picture("burst").cgImage
            rays.contentsGravity = .resizeAspect
            label.whole.addSublayer(rays)
        }
        label.ore.contents = ScreenArt.picture("Icons/ore_\(pickup.ore)").cgImage
        label.ore.contentsGravity = .resizeAspect
        label.whole.addSublayer(label.ore)
        label.whole.addSublayer(label.words)
        dress(&label)
        return label
    }

    private func dress(_ label: inout Label) {
        let picture = PickupArt.picture(label.pickup, traitCollection.preferredContentSizeCategory), ore = label.pickup.ore
        label.size = picture.size
        label.whole.bounds = CGRect(origin: .zero, size: picture.size)
        label.words.contents = picture.cgImage
        label.words.frame = label.whole.bounds
        let middle = CGPoint(x: PickupArt.margin(ore) + ore.pictureSize / 2, y: picture.size.height / 2)
        label.ore.bounds = CGRect(x: 0, y: 0, width: ore.pictureSize, height: ore.pictureSize)
        label.ore.position = middle
        label.rays?.bounds = CGRect(x: 0, y: 0, width: ore.pictureSize * 2.3, height: ore.pictureSize * 2.3)
        label.rays?.position = middle
    }

    // MARK: Movement

    private func animation(_ path: String, from: Any, to: Any) -> CABasicAnimation {
        let animation = CABasicAnimation(keyPath: path)
        (animation.fromValue, animation.toValue, animation.duration) = (from, to, Self.seconds)
        animation.timingFunction = CAMediaTimingFunction(name: .easeOut)
        return animation
    }

    private func enter(_ label: Label, _ isStill: Bool) {
        label.whole.add(animation("opacity", from: 0, to: 1), forKey: "opacity")
        label.rays?.transform = isStill ? CATransform3DIdentity : CATransform3DMakeRotation(40 * .pi / 180, 0, 0, 1)
        guard !isStill else { return }
        slide(label.whole, from: 22)
        func land(_ layer: CALayer?, _ path: String, from: Double) {
            let spring = CASpringAnimation(perceptualDuration: 0.45, bounce: 0.35)
            spring.keyPath = path
            (spring.fromValue, spring.duration) = (from, spring.settlingDuration)
            layer?.add(spring, forKey: path)
        }
        land(label.ore, "transform.scale", from: 1.7)
        land(label.rays, "transform.scale", from: 0.3)
        land(label.rays, "transform.rotation.z", from: 0)
    }

    /// From `distance` below where it is now. Added up with a movement that is still going on.
    private func slide(_ layer: CALayer, from distance: CGFloat) {
        let slide = animation("position.y", from: distance, to: 0)
        slide.isAdditive = true
        layer.add(slide, forKey: nil)
    }

    private func leave(_ layer: CALayer, _ isStill: Bool) {
        CATransaction.begin()
        CATransaction.setCompletionBlock { layer.removeFromSuperlayer() }
        let from = layer.presentation()?.opacity ?? 1
        layer.opacity = 0
        layer.add(animation("opacity", from: from, to: 0), forKey: "opacity")
        if !isStill {
            layer.position.y -= 34
            slide(layer, from: 34)
        }
        CATransaction.commit()
    }
}

/// The finished pictures of the words and the coin, as large as the whole label.
@MainActor private enum PickupArt {
    private struct Key: Hashable { let ore: Ore, total: Int, count: Int, letters: UIContentSizeCategory }
    private static var known: [Key: UIImage] = [:]

    static func margin(_ ore: Ore) -> CGFloat { ore.rank >= 2 ? 14 : 10 }

    static func picture(_ pickup: Pickup, _ letters: UIContentSizeCategory) -> UIImage {
        let letters = min(letters, .extraExtraLarge), ore = pickup.ore
        let key = Key(ore: ore, total: pickup.total, count: pickup.count, letters: letters)
        if let picture = known[key] { return picture }
        if known.count > 60 { known = [:] }
        _ = ScreenArt.hasLetters
        let traits = UITraitCollection(preferredContentSizeCategory: letters), size = CGFloat(15 + ore.rank * 2)
        func text(_ words: String, _ name: String, _ size: CGFloat, _ style: UIFont.TextStyle, _ color: Color) -> NSAttributedString {
            var font = UIFont(name: name, size: size) ?? .systemFont(ofSize: size)
            if name.hasPrefix("Zen") {
                font = UIFont(descriptor: font.fontDescriptor.addingAttributes([.featureSettings: [[UIFontDescriptor.FeatureKey.type: kNumberSpacingType, .selector: kMonospacedNumbersSelector]]]), size: size)
            }
            return NSAttributedString(string: words, attributes: [.font: UIFontMetrics(forTextStyle: style).scaledFont(for: font, compatibleWith: traits), .foregroundColor: UIColor(color)])
        }
        let name = text(pickup.count > 1 ? "\(ore.title) ×\(pickup.count)" : ore.title, "ReggaeOne-Regular", size, .callout, ScreenArt.paper)
        let worth = ore == .gold ? text("mends the village", "ZenOldMincho-Black", 14, .subheadline, ScreenArt.gold) : text("+\(pickup.total)", "ZenOldMincho-Black", size, .callout, ScreenArt.paper)
        let nameSize = name.size(), worthSize = worth.size(), start = margin(ore) + ore.pictureSize + 6
        let coin: CGFloat = ore == .gold ? 0 : 3 + size
        let whole = CGSize(width: (start + nameSize.width + 6 + worthSize.width + coin + 12).rounded(.up), height: max(ore.pictureSize + 10, nameSize.height, worthSize.height).rounded(.up))
        let format = UIGraphicsImageRendererFormat()
        (format.scale, format.preferredRange) = (3, .standard)
        let picture = UIGraphicsImageRenderer(size: whole, format: format).image { _ in
            name.draw(at: CGPoint(x: start, y: (whole.height - nameSize.height) / 2))
            let x = start + nameSize.width + 6
            worth.draw(at: CGPoint(x: x, y: (whole.height - worthSize.height) / 2))
            if coin > 0 { ScreenArt.picture("Icons/coin").draw(in: CGRect(x: x + worthSize.width + 3, y: (whole.height - size) / 2, width: size, height: size)) }
        }
        known[key] = picture
        return picture
    }
}

extension Ore {
    var title: String { "\(self)".capitalized }

    /// 0 for copper to 4 for pearl. The rarer the ore, the larger its label, and gems and gold have rays behind them.
    fileprivate var rank: Int {
        switch self {
        case .copper: 0
        case .silver: 1
        case .amethyst, .gold: 2
        case .opal: 3
        case .pearl: 4
        }
    }

    fileprivate var pictureSize: CGFloat { CGFloat(20 + rank * 4) }
}
