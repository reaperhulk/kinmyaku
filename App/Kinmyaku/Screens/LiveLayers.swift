import SwiftUI
import UIKit

// What moves by itself in the display over the world. These are plain layers that the system animates without the app, and none of them
// has a mask: both held up frames of the game.

/// A round bar that fills from the left. It can pulse slowly.
struct GaugeBar: UIViewRepresentable {
    let share: Double
    /// From top to bottom.
    let colors: [Color]
    var pulses = false

    func makeUIView(context: Context) -> Bar { Bar() }
    func updateUIView(_ view: Bar, context: Context) { view.show(share, colors.map { UIColor($0).cgColor }, pulses) }

    final class Bar: UIView {
        private let track = CALayer(), fill = CAGradientLayer(), edge = CALayer()
        private var share = 0.0, pulses = false

        init() {
            super.init(frame: .zero)
            isUserInteractionEnabled = false
            track.backgroundColor = UIColor(ScreenArt.deepInk).cgColor
            edge.borderColor = UIColor(ScreenArt.paper).withAlphaComponent(0.8).cgColor
            edge.borderWidth = 1.2
            for part in [track, fill, edge] { layer.addSublayer(part) }
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        func show(_ share: Double, _ colors: [CGColor], _ pulses: Bool) {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            self.share = min(max(share, 0), 1)
            fill.colors = colors.count == 1 ? colors + colors : colors
            place()
            CATransaction.commit()
            guard pulses != self.pulses else { return }
            self.pulses = pulses
            beat()
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            place()
            CATransaction.commit()
        }

        // The system drops animations of a view that leaves the window.
        override func didMoveToWindow() {
            super.didMoveToWindow()
            beat()
        }

        private func place() {
            let height = bounds.height
            track.frame = bounds
            // Never narrower than it is high, or it would show beyond the round end.
            fill.frame = CGRect(x: 0, y: 0, width: max(bounds.width * share, height), height: height)
            fill.isHidden = share <= 0
            edge.frame = bounds.insetBy(dx: -0.6, dy: -0.6)
            (track.cornerRadius, fill.cornerRadius, edge.cornerRadius) = (height / 2, height / 2, height / 2 + 0.6)
        }

        private func beat() {
            fill.removeAnimation(forKey: "pulse")
            guard pulses, window != nil else { return }
            let pulse = CABasicAnimation(keyPath: "opacity")
            (pulse.fromValue, pulse.toValue, pulse.duration) = (1, 0.5, .pi / 4)
            (pulse.autoreverses, pulse.repeatCount) = (true, .infinity)
            pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            // Or the system would drop it for good when the app leaves the screen.
            pulse.isRemovedOnCompletion = false
            fill.add(pulse, forKey: "pulse")
        }
    }
}

/// Hearts in one or two rows. The last one beats, twice in quick succession and then a rest.
struct Hearts: UIViewRepresentable {
    let health: Int
    let most: Int
    @Environment(\.accessibilityReduceMotion) private var isStill

    private static let size: CGFloat = 21, gap: CGFloat = 1

    /// How many are in a row. In two rows when there are too many for one.
    static func length(_ most: Int) -> Int { most > 8 ? (most + 1) / 2 : max(most, 1) }

    static func space(_ most: Int) -> CGSize {
        let length = length(most), rows = (max(most, 1) + length - 1) / length
        return CGSize(width: CGFloat(length) * (size + gap) - gap, height: CGFloat(rows) * (size + gap) - gap)
    }

    func makeUIView(context: Context) -> Row { Row() }
    func updateUIView(_ view: Row, context: Context) { view.show(health, most, beats: health == 1 && !isStill) }

    final class Row: UIView {
        private var hearts: [CALayer] = [], shown = (health: -1, most: -1), beats = false

        func show(_ health: Int, _ most: Int, beats: Bool) {
            isUserInteractionEnabled = false
            if shown != (health, most) {
                shown = (health, most)
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                while hearts.count > max(most, 1) { hearts.removeLast().removeFromSuperlayer() }
                while hearts.count < max(most, 1) {
                    let heart = CALayer()
                    heart.contentsGravity = .resizeAspect
                    layer.addSublayer(heart)
                    hearts.append(heart)
                }
                let length = Hearts.length(most), step = Hearts.size + Hearts.gap
                for (index, heart) in hearts.enumerated() {
                    heart.contents = ScreenArt.picture(index < health ? "Icons/heart" : "Icons/heart_empty").cgImage
                    heart.bounds = CGRect(x: 0, y: 0, width: Hearts.size, height: Hearts.size)
                    heart.position = CGPoint(x: CGFloat(index % length) * step + Hearts.size / 2, y: CGFloat(index / length) * step + Hearts.size / 2)
                }
                CATransaction.commit()
            }
            guard beats != self.beats else { return }
            self.beats = beats
            beat()
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            beat()
        }

        private func beat() {
            guard let heart = hearts.first else { return }
            heart.removeAnimation(forKey: "beat")
            guard beats, window != nil else { return }
            let beat = CAKeyframeAnimation(keyPath: "transform.scale")
            beat.values = [1, 1.16, 1, 1.1, 1, 1]
            beat.keyTimes = [0, 0.08, 0.18, 0.27, 0.37, 1]
            (beat.duration, beat.repeatCount) = (1.2, .infinity)
            // Or the system would drop it for good when the app leaves the screen.
            beat.isRemovedOnCompletion = false
            heart.add(beat, forKey: "beat")
        }
    }
}
