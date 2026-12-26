/// An old kiln that climbs the hill from the inside, one room above the other. She lights the lowest hearth, and the fire finds its own way up
/// through every door that she has dug open. It never goes out, so the order in which she does things does not matter.
extension SidePlace {
    /// True where a fire climbs from hearth to hearth, instead of being lit by hand every time.
    public var isKiln: Bool { !lanterns.isEmpty && !plugs.isEmpty }
}

extension Game {
    /// Seconds that the fire takes from one room to the next.
    static let climbTime = 2.5

    /// The next hearth that catches fire by itself. They count from the top down, so the fire goes from the last to the first.
    func nextHearth(in place: SidePlace) -> Int? {
        let lit = promises.lit[place, default: []]
        guard let highest = lit.min(), highest > 0 else { return nil }
        let (from, to) = (place.lanterns[highest], place.lanterns[highest - 1])
        let isOpen = place.plugs.allSatisfy { !(min(from.x, to.x)...max(from.x, to.x)).contains($0.x) || !world.isSolid($0.x, $0.y) }
        return isOpen ? highest - 1 : nil
    }

    mutating func climbKiln(_ events: inout [Event]) {
        guard let place = sidePlace, place.isKiln,
              (time / Self.climbTime).rounded(.down) != ((time - Game.step) / Self.climbTime).rounded(.down),
              let next = nextHearth(in: place) else { return }
        light(next, in: place, &events)
    }
}
