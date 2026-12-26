import GameCore

/// The sounds of things that go on for a while or break many tiles at once, which no single event tells about.
struct GearSounds {
    private var wasDrifting = false, wasFlying = false, hasFlown = false

    /// Call after every step of the rules.
    mutating func cues(_ game: Game, _ events: [Event]) -> [String] {
        var cues: [String] = []
        let gear = game.gear
        if gear.isDrifting != wasDrifting { cues.append(gear.isDrifting ? "umbrella_opens" : "umbrella_shut") }
        if wasFlying, !gear.isFlying { cues.append("rocket_spent") }
        if gear.isFlying { hasFlown = true }
        if hasFlown, game.player.grounded {
            hasFlown = false
            cues.append("rocket_ready")
        }
        (wasDrifting, wasFlying) = (gear.isDrifting, gear.isFlying)
        if let many = Self.many(game, events) { cues.append("\(many)_\(Int.random(in: 1...3))") }
        return cues
    }

    /// One sound for several tiles that break in the same step. Nil when each of them speaks for itself.
    static func many(_ game: Game, _ events: [Event]) -> String? {
        let broken = events.filter { if case .broke = $0 { true } else { false } }.count
        guard broken > 1 else { return nil }
        let isLoud = events.contains { event in
            switch event {
            case .exploded, .stomped: true
            default: false
            }
        }
        if isLoud { return nil }
        if broken > 3 || game.progress.has(.masonsHammer) && !game.progress.strikesThrough { return "vein_falls" }
        return game.progress.digsWide ? "wide_blow" : "pierce"
    }

    /// True for a tile that is already heard in the one sound for all of them.
    static func isDrowned(_ event: Event, in events: [Event], _ game: Game) -> Bool {
        guard case .broke = event else { return false }
        return many(game, events) != nil || events.contains { other in
            switch other {
            case .exploded, .stomped: true
            default: false
            }
        }
    }
}
