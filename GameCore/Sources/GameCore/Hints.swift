import Foundation

extension Game {
    /// A line of help for the hand-made room she is in, when hints are switched on and something is left to find there.
    public var roomHint: String? {
        guard progress.assist.hints else { return nil }
        if let place = sidePlace { return placeHint(in: place) }
        let middle = Cell(Int(player.position.x.rounded(.down)), Int((player.position.y - Player.height / 2).rounded(.down)))
        guard let placed = world.room(at: middle.x, middle.y), let room = Room.named(placed.name) else { return nil }
        let isLeft = { (find: HiddenFind) in placed.contains(find.cell.x, find.cell.y) }
        let prize = room.cells(["*"]).first.map { Cell(placed.corner.x + $0.x, placed.corner.y + $0.y) }
        // A prize without a name is the ore beside its place, or one of the broken treasures.
        let hasOre = { (place: Cell) in
            (-2...2).contains { dy in (-3...3).contains { dx in
                // Not what lies in the rock behind the walls.
                placed.contains(place.x + dx, place.y + dy) && world[place.x + dx, place.y + dy].ore != nil
            } }
        }
        let hasPrize = if room.prize != nil { world.hidden.contains { $0.find == room.prize && isLeft($0) } } else {
            world.hidden.contains { if case .treasure = $0.find { isLeft($0) } else { false } } || prize.map(hasOre) ?? false
        }
        if hasPrize {
            if let missing = room.needs.first(where: { !progress.has($0) }) {
                return "This one needs \(missing.words), hidden somewhere else in the mountain. The room will wait for you"
            }
            if let line = Room.hints[room.name] { return line }
        }
        if world.hidden.contains(where: { if case .elara = $0.find { isLeft($0) } else { false } }) { return "Somebody small is asleep in this room" }
        return nil
    }

    /// Which way to go for what is left to do in a place beside the mountain: a dark lantern, a mirror, or clay in the way of the water, the fire or the light.
    private func placeHint(in place: SidePlace) -> String? {
        if place == .finnsDoors { return isAwake(place) ? nil : "Go right up to the door, and leave the talking to Finn" }
        if let song = nextSong(in: place) {
            guard isWithEarshot(of: song) else { return "The next song is " + way(to: [song.stone]) }
            return "The next bell to ring is " + way(to: [song.bells[song.phrase[songNote(in: place)]]])
        }
        if let step = gardenStep {
            if let mirror = step.mirror { return "The mirror to knock round is " + way(to: [mirror]) }
            return step.clay.map { "The light needs a way through the clay " + way(to: [$0]) } ?? "The light is on its way to the seed. Give it a moment"
        }
        if !place.winds.isEmpty { return windHint(in: place) }
        let dark = lanterns(in: place).filter { !$0.isLit }.map(\.cell), shut = place.plugs.filter { world.isSolid($0.x, $0.y) }
        if place.isKiln {
            // The lowest hearth comes first, and then the doors.
            guard let lowest = dark.last else { return nil }
            if lowest == place.lanterns.last { return "The lowest hearth is " + way(to: [lowest]) }
            return shut.isEmpty ? "Every door is open. Now the fire finds its own way" : "The nearest shut door is " + way(to: shut)
        }
        if let tide = place.tide {
            guard let lamp = dark.first else { return nil }
            // The wall between the two halves of the cave.
            if player.position.x > Double(place.corner.x + 23) { return player.position.y < Double(lamp.y + 2) ? "The lamp is " + way(to: dark) : "Swim up as the water rises. It carries you to the shrine" }
            if tide.fullness(at: time) == 0 { return "The water is out. Go through at the bottom to the right, before it comes back" }
            return tide.isRising(at: time) ? "Wait for the water to go out. Then there is a way through at the bottom" : "The water is going out. Climb down, and go through at the bottom to the right"
        }
        if !dark.isEmpty { return "The nearest dark lantern is " + way(to: dark) }
        if !shut.isEmpty { return "The nearest plug of clay is " + way(to: shut) }
        return isAwake(place) ? nil : "The water is on its way down. Give it a moment"
    }

    /// Which wind to take to the nearest kite that is left, by the height that she is at.
    private func windHint(in place: SidePlace) -> String? {
        let left = lanterns(in: place).filter { !$0.isLit }.map(\.cell)
        guard !left.isEmpty else { return nil }
        let p = player.position, isRight = p.x > Double(place.corner.x + 24)
        if let near = left.first(where: { abs(Double($0.y + 1) - p.y) < 2 && ($0.x > place.corner.x + 17) == isRight }) { return "There is a kite " + way(to: [near]) }
        if let vane = nearVane { return "Knock the vane with your pickaxe. The wind blows " + (isTurned(vane, in: place) ? "across to the left" : "straight up") + " now" }
        return "The nearest kite is " + way(to: left) + ". Jump into the wind, and steer with the stick"
    }

    private func way(to cells: [Cell]) -> String {
        let p = player.position
        let away = cells.map { Vec2(Double($0.x) + 0.5 - p.x, Double($0.y) + 1 - p.y) }
        guard let nearest = away.min(by: { hypot($0.x, $0.y) < hypot($1.x, $1.y) }) else { return "" }
        let upOrDown = nearest.y < -2 ? "up" : nearest.y > 2 ? "down" : nil
        let side = nearest.x < -2 ? "to the left" : nearest.x > 2 ? "to the right" : nil
        let way = [upOrDown, side].compactMap { $0 }
        return way.isEmpty ? "right here" : way.joined(separator: " and ")
    }
}

extension Ability {
    fileprivate var words: String {
        switch self {
        case .springBoots: "the spring boots"
        case .grapple: "the grapple line"
        case .mirrorLamp: "the mirror lamp"
        case .divingBell: "the diving bell"
        case .umbrella: "the umbrella"
        }
    }
}

extension Room {
    /// How to get to the prize, by the name of the room's file. Quiet rooms have nothing to solve.
    static let hints: [String: String] = [
        "fox_shrine": "The earth in the base of the shrine is soft. Dig into it from the dip on the left",
        "sleeping_boulder": "Dig the clay out from under the boulder, then step aside until it has fallen",
        "lantern_stair": "Go down to the bottom. It lies on the lowest ledge, on the right, just above the floor",
        "lost_kite": "Jump up through the gap in the ceiling, and jump again in mid-air",
        "rope_well": "Climb a little way up the wall, then throw the line up toward the gap in the ceiling",
        "warm_stones": "Pick up the boots on the floor. With them you can jump again in mid-air, up through the gap",
        "northern_lights": "Stand on the crack in the floor and wait. The steam carries you up to the ledges",
        "penguin_camp": "Jump up through the gap in the ceiling, and jump again in mid-air. Then go left",
        "steam_ladder": "Stand on a crack and wait for the steam. It carries you up to the next one",
        "ice_chimney": "Climb a little way up the wall, then throw the line up toward the gap in the ceiling",
        "treasury": "The front has no way in. The soft earth is in its side, down on the right",
        "painted_tomb": "Dig out the clay and step back. Once the sand has poured out, you can go in",
        "riad": "Climb a little way up the wall, then throw the line up toward the gap in the ceiling",
        "dry_well": "Pick up the line on the floor. Aim up at the gap, and hold its button to be pulled along",
        "lantern_swing": "Jump, throw the line at the ceiling ahead and swing. Let go, and throw it again",
        "sun_gallery": "Stand facing the blue tiles and hold the light on them until they crumble",
        "opal_dugout": "Dig down through the soft earth beside the ledge. There is a small room under it",
        "lemur_roots": "Go up from root to root, and jump from the walls where a root is too far",
        "river_delta": "The stamp lies at the bottom of the river. Dive for it, and come up before your air runs out",
        "first_footprints": "Follow the footprints to the soft earth in the floor, and dig down",
        "mirror_hall": "Pick up the mirror lamp. Then climb up on the right, and shine it at the blue tiles",
        "two_suns": "Shine the lamp at the blue tiles. It also shines straight up, and there are more round the corner",
        "drowned_burrow": "The tunnel winds from side to side. The diving bell gives you all the time you need to follow it",
        "causeway": "The highest stone is hollow. Go round to the right, and dig up into it from below",
        "loch": "The stamp lies at the bottom of the loch. Dive for it, and come up before your air runs out",
        "moai_row": "One of the statues stands on soft earth. Dig down there",
        "stilt_houses": "Dive down under the houses to the deepest end, and dig up through the rock into a dry room",
        "bell_chamber": "The diving bell stands on the floor. With it you can stay under water as long as you like",
        "kelp_passage": "Swim across, down on the far side, and back underneath. There is air where the tunnel ends",
        "sunken_villa": "The rooms wind from side to side. The diving bell gives you all the time you need to swim to the last one",
    ]
}
