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
    /// Animals of folded paper and mended porcelain, along the floor of the Seam.
    private let seamLife: Stage?
    private static let homes: [(animal: String, x: Float, up: Float)] = [
        ("porcelain_snail", 11.4, 0), ("paper_butterfly", 8.8, 1.9), ("paper_frog", 9.4, 0), ("paper_fish", 11.8, 3.1), ("paper_butterfly", 28.6, 2.6),
        ("paper_frog", 30.4, 0), ("paper_fish", 32.8, 3.6), ("porcelain_snail", 31.7, 0), ("paper_butterfly", 36.4, 2.1),
    ]
    private static let width: Float = 3, height: Float = 2

    init(_ world: World, _ sheet: PartSheet?) {
        leaf = sheet?.parts["door_leaf"]
        guard let sheet else { landings = []; seamLife = nil; return }
        let floor = Float(LiftStop.seam.floor)
        seamLife = Stage(sheet, Self.homes.enumerated().flatMap { index, home -> [Placement] in
            guard let (head, members) = sheet.family(home.animal) else { return [] }
            return members.map { member in
                var member = member
                member.x += home.x - head.x
                member.y += floor - home.up - head.y
                member.phase += Float(index) * 0.29
                if member.tag != nil { member.tag = "\(index)" } else { member.parent = "\(index)" }
                return member
            }
        })
        landings = LiftStop.allCases.compactMap { stop in
            guard stop != .village else { return nil }
            let name = switch stop.layer {
            case .cedarRoots: "cedar"
            case .fireAndIce: "ice"
            case .roseCity: "rose"
            case .redEarth: "red"
            case .edgeOfTheSea: "sea"
            case nil: "seam"
            }
            guard world.hasLanding(stop), let scene = sheet.scenes["landing_\(name)"] ?? sheet.scenes["landing_ice"] else { return nil }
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
        if let seamLife, view.camera.y + view.reach.y > Float(LiftStop.seam.floor - World.seamHeight) {
            picture.batch(.landings) { seamLife.add(to: &$0, view, time: time, breeze: breeze) }
        }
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
