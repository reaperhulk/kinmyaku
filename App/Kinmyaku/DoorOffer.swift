import GameCore
import Puppets
import Scenery

extension DoorOffer {
    /// Everything at one door. A mended house offers nothing, except for the few that do something.
    static func all(at door: Scenery.Door, _ game: Game) -> [DoorOffer] {
        let progress = game.progress
        guard case .house(let repair) = door else {
            let pack = progress.pack.reduce(0) { $1.key == .gold ? $0 : $0 + progress.value(of: $1.key) * $1.value }
            return [DoorOffer(act: .shop, title: "Shop", detail: progress.packCount == 0 ? "Better tools" : pack > 0 ? "Sell for \(pack.formatted()) coins" : "Leave your gold")]
        }
        guard progress.repairs.contains(repair) else { return [mending(repair, progress)] }
        switch repair {
        case .lift:
            let canRide = !game.liftDestinations.isEmpty
            return [DoorOffer(act: .lift, title: "Lift", detail: canRide ? "Ride down" : "First stop: \(LiftStop.cedarHalf.row) m down", isOpen: canRide)]
        case .bathhouse: return progress.isComplete ? [DoorOffer(act: .footBath, title: "Foot bath")] : []
        case .shrine: return [DoorOffer(act: .message, title: "Message"), DoorOffer(act: .credits, title: "Credits")]
        default: return []
        }
    }

    /// The way into a place beside the mountain, or home from it.
    static func way(_ doorway: Doorway, _ game: Game) -> DoorOffer {
        switch doorway {
        case .into(let place):
            let dark = game.lanterns(in: place).count { !$0.isLit }
            return DoorOffer(act: .enter(doorway), title: place.title, detail: dark == 0 ? "Go down" : "\(dark) dark \(dark == 1 ? "lantern" : "lanterns")")
        case .home: return DoorOffer(act: .enter(doorway), title: "The village", detail: "Go home")
        }
    }

    private static func mending(_ repair: Repair, _ progress: GameCore.Progress) -> DoorOffer {
        var offer = DoorOffer(act: .mend(repair), title: "Mend the \(repair.title.lowercased())", note: repair.lines.note, isOpen: false)
        if progress.isAvailable(repair) {
            offer.gold = repair.gold
            offer.isOpen = progress.gold >= repair.gold
            if !offer.isOpen { (offer.missing, offer.detail) = (repair.gold - progress.gold, "\(repair.gold - progress.gold) more gold") }
        } else if let layer = repair.layer {
            offer.detail = "Reach \(LiftStop(layer).title) first"
        } else {
            let left = Repair.allCases.count - 1 - progress.repairs.count
            offer.detail = left > 0 ? "\(left) other \(left == 1 ? "repair" : "repairs") first" : "Reach \(LiftStop.seam.title) first"
        }
        return offer
    }
}
