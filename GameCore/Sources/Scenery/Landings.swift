import GameCore

/// The doorways where the lift stops in the mountain, each in the style of its layer. The village has a lift house of its own.
struct Landings: Sendable {
    private struct Landing: Sendable {
        let stop: LiftStop, stage: Stage, leaves: [Placement]
        /// The left end of its floor.
        let corner: SIMD2<Float>
        let lamp: SIMD2<Float>?
    }

    private let landings: [Landing]
    private let leaf: Part?
    private static let width: Float = 3, height: Float = 2

    init(_ sheet: PartSheet?) {
        leaf = sheet?.parts["door_leaf"]
        guard let sheet else { landings = []; return }
        landings = LiftStop.allCases.compactMap { stop in
            let name = switch stop {
            case .village: ""
            case .fireAndIce: "ice"
            case .roseCity: "rose"
            case .redEarth: "red"
            case .edgeOfTheSea: "sea"
            case .seam: "seam"
            }
            guard let scene = sheet.scenes["landing_\(name)"] else { return nil }
            let corner = SIMD2(Float(World.landing.lowerBound), Float(stop.floor))
            let lamp = scene.first { $0.part.hasPrefix("landing_lamp") }.map { corner + SIMD2($0.x, $0.y + 0.2) }
            return Landing(stop: stop, stage: Stage(sheet, scene.filter { $0.part != "door_leaf" }, offset: corner),
                           leaves: scene.filter { $0.part == "door_leaf" }, corner: corner, lamp: lamp)
        }
    }

    /// Nothing else may stand or hang in front of them.
    func covers(_ x: Float, _ y: Float) -> Bool {
        landings.contains { x > $0.corner.x && x < $0.corner.x + Self.width && y > $0.corner.y - Self.height - 0.1 && y < $0.corner.y + 0.2 }
    }

    func areNeeded(near row: Float) -> Bool { landings.contains { abs($0.corner.y - row) < 24 } }

    /// How far the doors are folded back, from 0 to 1. They open for her once the lift runs, and in the Seam always.
    static func opening(_ stop: LiftStop, _ game: Game) -> Float {
        guard stop == .seam || game.progress.repairs.contains(.lift) else { return 0 }
        let middle = SIMD2(Float(World.landing.lowerBound) + width / 2, Float(stop.floor))
        let gap = SIMD2(Float(game.player.position.x), Float(game.player.position.y)) - middle
        let near = min(max((2.6 - (gap * gap).sum().squareRoot()) / 1.4, 0), 1)
        return near * near * (3 - 2 * near)
    }

    func add(to picture: inout Scenery.Picture, _ game: Game, _ view: View, time: Float, breeze: Breeze) {
        for landing in landings where view.shows(landing.corner + SIMD2(1.5, -1), within: 2.5) {
            let open = Self.opening(landing.stop, game), sheet = landing.stage.sheet
            picture.batch(.landings) { list in
                landing.stage.add(to: &list, view, time: time, breeze: breeze)
                guard let leaf else { return }
                for placement in landing.leaves {
                    // They fold against the posts, so each gets narrow at its outer edge.
                    let side = placement.x - Self.width / 2, narrow = 1 - 0.8 * open
                    let place = landing.corner + SIMD2(Self.width / 2 + side * (2 - narrow), placement.y)
                    var instance = PartInstance(leaf, sheet, at: place, scale: placement.scale)
                    instance.axes.x *= (placement.flip ? -1 : 1) * narrow
                    list.append(instance)
                }
            }
            if let lamp = landing.lamp { picture.glows.append(.init(place: lamp, radius: 3, strength: 0.6)) }
            if open > 0 { picture.glows.append(.init(place: landing.corner + SIMD2(1.5, -0.8), radius: 2.4, strength: 0.7 * open)) }
        }
    }
}
