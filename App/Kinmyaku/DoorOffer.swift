import GameCore
import Scenery

extension DoorOffer {
    /// Everything at one door. A mended house offers nothing, except for the few that do something.
    static func all(at door: Scenery.Door, _ game: Game) -> [DoorOffer] {
        let progress = game.progress
        guard case .house(let repair) = door else {
            let pack = progress.pack.reduce(0) { $1.key == .gold ? $0 : $0 + progress.value(of: $1.key) * $1.value }
            return [DoorOffer(act: .shop, title: "Shop", detail: progress.packCount == 0 ? "Better tools" : pack > 0 ? "Sell for \(pack.formatted()) coins" : "Leave your gold")]
        }
        guard progress.repairs.contains(repair) else {
            let standing = DoorCard.Standing(repair, progress)
            let detail: String? = switch standing { case .ready: nil; case .short(let missing): "\(missing) more gold"; case .waiting(let reason): reason }
            return [DoorOffer(act: .mend(repair), title: repair.title, detail: detail, standing: standing, isOpen: standing == .ready)]
        }
        switch repair {
        case .lift:
            let canRide = !game.liftDestinations.isEmpty
            return [DoorOffer(act: .lift, title: "Lift", detail: canRide ? "Ride down" : "First stop: \(LiftStop.cedarHalf.row) m down", isOpen: canRide)]
        case .bathhouse: return progress.isFamilyTogether ? [DoorOffer(act: .footBath, title: "Foot bath")] : []
        case .shrine: return [DoorOffer(act: .message, title: "Message"), DoorOffer(act: .credits, title: "Credits")]
        default: return []
        }
    }

    /// The way into a place beside the mountain, or home from it.
    static func way(_ doorway: Doorway, _ game: Game) -> DoorOffer {
        switch doorway {
        case .into(.finnsDoors): return DoorOffer(act: .enter(doorway), title: SidePlace.finnsDoors.title, detail: "Go in")
        case .into(let place) where !place.songs.isEmpty:
            let left = place.songs.count - game.sung(in: place)
            return DoorOffer(act: .enter(doorway), title: place.title, detail: left == 0 ? "Go down" : "\(left) \(left == 1 ? "song" : "songs") to answer")
        case .into(let place) where !place.winds.isEmpty:
            let left = game.lanterns(in: place).count { !$0.isLit }
            return DoorOffer(act: .enter(doorway), title: place.title, detail: left == 0 ? "Go up" : "\(left) \(left == 1 ? "kite" : "kites") to free")
        case .into(let place):
            let dark = game.lanterns(in: place).count { !$0.isLit }
            let asleep = place.seeds.indices.count { !game.hasGrown($0, in: place) }
            return DoorOffer(act: .enter(doorway), title: place.title, detail: asleep > 0 ? "\(asleep) \(asleep == 1 ? "seed" : "seeds") asleep" : dark == 0 ? "Go down" : "\(dark) dark \(dark == 1 ? "lantern" : "lanterns")")
        case .home(from: .finnsDoors): return DoorOffer(act: .enter(doorway), title: "The great hall", detail: "Go back")
        case .home: return DoorOffer(act: .enter(doorway), title: "The village", detail: "Go home")
        }
    }
}
