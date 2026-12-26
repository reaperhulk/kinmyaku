/// Stone lanterns that she lights by walking up to them. Once lit they burn for good, and fill her own lamp again.
extension Game {
    public struct StoneLantern: Equatable, Sendable {
        public let cell: Cell
        public let isLit: Bool
    }

    public func lanterns(in place: SidePlace) -> [StoneLantern] {
        place.lanterns.map { StoneLantern(cell: $0, isLit: isLit($0, in: place)) }
    }

    func isLit(_ cell: Cell, in place: SidePlace) -> Bool { promises.lit[place]?.contains(place.lanterns.firstIndex(of: cell)!) ?? false }

    /// True once she has done there what there is to do: every lantern burns, the water is back, or everything has grown.
    public func isAwake(_ place: SidePlace) -> Bool {
        if !place.songs.isEmpty { return sung(in: place) == place.songs.count }
        if place == .finnsDoors { return progress.finds.contains(.pebble) }
        if !place.seeds.isEmpty { return promises.grown[place, default: []].count == place.seeds.count }
        return place.lanterns.isEmpty ? promises.springs.contains(place) : isGateOpen(in: place)
    }

    /// The tiles that shut the way on until every lantern is lit.
    func isGateOpen(in place: SidePlace) -> Bool { promises.lit[place, default: []].count == place.lanterns.count }

    mutating func lightLanterns(_ events: inout [Event]) {
        guard let place = sidePlace, !place.lanterns.isEmpty else { return }
        let p = player.position
        guard let index = place.lanterns.firstIndex(where: { abs(p.x - Double($0.x) - 0.5) < 0.9 && abs(p.y - Double($0.y) - 1) < 0.9 }) else { return }
        if !promises.lit[place, default: []].contains(index) {
            // In a kiln only the lowest hearth is lit by hand.
            guard !place.isKiln || index == place.lanterns.count - 1 else { return }
            light(index, in: place, &events)
        }
        // Whoever stops beside a flame leaves with a full lamp.
        player.lampLeft = max(player.lampLeft, progress.lampSeconds)
    }

    mutating func light(_ index: Int, in place: SidePlace, _ events: inout [Event]) {
        promises.lit[place, default: []].insert(index)
        if !place.winds.isEmpty { daylight.freedAt[index] = time }
        events.append(.lit(place.lanterns[index], left: place.lanterns.count - promises.lit[place]!.count))
        guard isGateOpen(in: place) else { return }
        openGates()
        events.append(.gateOpened(place))
    }

    /// Takes away the gates of every place where all the lanterns burn.
    mutating func openGates() {
        for place in SidePlace.allCases where !place.lanterns.isEmpty && isGateOpen(in: place) {
            for cell in place.gates { world[cell.x, cell.y] = Tile(.air) }
        }
    }
}
