import Foundation
import GameCore
import Scenery

/// A short moment over the game while it goes on: the eye moves, a little is added to the picture, and play never stops.
/// Start one on the event, call `update` for each drawn frame, and use `camera` in place of the game's own while it lasts.
public struct StoryMoment: Sendable {
    public enum Kind: Sendable, Equatable {
        /// The first time in a layer, or in the Seam for nil: the eye draws back, light spreads, and the layer's seal appears.
        case arrival(Layer?)
        /// Someone has been found: the eye goes near to both of them, and gold rises.
        case meeting(at: SIMD2<Float>)
    }

    public let kind: Kind
    public private(set) var age = 0.0

    public init(_ kind: Kind) { self.kind = kind }

    var length: Double { if case .arrival = kind { 3.6 } else { 4.4 } }
    public var isFinished: Bool { age >= length }

    public mutating func update(_ dt: Double) { age += dt }

    /// 0 at both ends, and 1 while the moment is held.
    private var held: Float {
        switch kind {
        case .arrival: ease(age, 0, 1.1) * (1 - ease(age, 2.4, length))
        case .meeting: ease(age, 0, 0.9) * (1 - ease(age, 3.2, length))
        }
    }

    /// - Parameters:
    ///   - feet: where the player is drawn.
    ///   - screen: size of the play area in points.
    public func camera(feet: Vec2, _ screen: SIMD2<Float>) -> (view: View, tile: Float) {
        let play = Shot.play(feet, screen)
        let goal: Shot = switch kind {
        case .arrival: Shot(play.middle.x, play.middle.y, play.box.x * 1.42, play.box.y * 1.42)
        case .meeting(let place):
            Shot((play.middle.x + place.x) / 2, (Float(feet.y) + place.y) / 2 - 0.7, min(play.box.x, max(4.6, play.box.x * 0.6)), min(play.box.y, max(3.4, play.box.y * 0.6)))
        }
        return play.to(goal, held).camera(screen)
    }

    /// Lamplight to put first in the frame's list.
    public func lamp(feet: Vec2) -> Lamp? {
        guard held > 0 else { return nil }
        let place = SIMD2(Float(feet.x), Float(feet.y) - 0.6)
        return switch kind {
        case .arrival: Lamp(position: place, radius: 5 + 7 * held, strength: 0.75 * held)
        case .meeting(let friend): Lamp(position: (place + friend) / 2, radius: 5, strength: 0.6 * held)
        }
    }

    /// Adds the seal or the gold on top of the picture that `Scenery` made for the same view. Needs the `story` set for an arrival.
    public func add(to picture: inout Scenery.Picture, _ view: View, tile: Float, sheets: [SceneName: PartSheet]) {
        switch kind {
        case .arrival(let layer):
            guard let sheet = sheets[.story], let part = sheet.parts[Self.seal(layer)] else { return }
            let shown = ease(age, 0.5, 0.75) * (1 - ease(age, 2.7, 3.2))
            guard shown > 0 else { return }
            // Pressed on like a stamp, the same size on every screen.
            let press = 1 + 0.7 * Float(max(0, 1 - (age - 0.5) / 0.18))
            let middle = view.camera + Self.sealPlace(view.reach * tile, height: part.size.y * Self.sealSize) / tile
            picture.batch(.story, inFront: true) { list in
                var instance = PartInstance(part, sheet, at: middle, scale: Self.sealSize / tile * press, angle: -0.04)
                instance.opacity = shown
                list.append(instance)
            }
        case .meeting(let place):
            guard let sheet = sheets[.common] else { return }
            picture.batch(.common, inFront: true) { list in
                Burst(kind: .gold, time: 0.25, middle: place - SIMD2(0, 0.3), half: SIMD2(0.35, 0.25), count: 22, power: 0.7).add(to: &list, sheet, at: age)
                Burst(kind: .gold, time: 0.9, middle: place - SIMD2(0, 0.5), half: SIMD2(0.6, 0.3), count: 14, power: 0.5).add(to: &list, sheet, at: age)
            }
        }
    }

    /// Points for one tile of its drawing.
    static let sealSize: Float = 76

    /// Upper right, where a print has its seal: under the display, beside the buttons, and never over the player in the middle.
    /// - Parameters:
    ///   - half: half of the play area, in points.
    /// - Returns: the way from the middle of the play area to the middle of the seal, in points.
    static func sealPlace(_ half: SIMD2<Float>, height: Float) -> SIMD2<Float> {
        SIMD2(min(half.x - 78, 220), height / 2 + 138 - half.y)
    }

    static func seal(_ layer: Layer?) -> String {
        switch layer {
        case .cedarRoots: "title_cedar_roots"
        case .fireAndIce: "title_fire_and_ice"
        case .roseCity: "title_rose_city"
        case .redEarth: "title_red_earth"
        case .edgeOfTheSea: "title_edge_of_the_sea"
        case nil: "title_seam"
        }
    }
}
