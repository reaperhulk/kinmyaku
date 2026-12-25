import GameCore

/// Which sound goes with which event, from Audio/README.md.
struct SoundTable {
    struct Cue: Equatable {
        var name: String
        var delay = 0.0
    }

    private var lastVariant: [String: Int] = [:]
    private var tooHardCount = 0
    private var pourCount = 0

    mutating func cue(for event: Event) -> Cue? {
        switch event {
        case .hit(_, let material): Cue(name: variant("hit_\(material)".lowercased()))
        case .broke(_, let material): Cue(name: variant("broke_\(material)".lowercased()))
        case .collected(let ore): Cue(name: "collected_\(ore)")
        case .packFull: Cue(name: "pack_full")
        case .tooHard: tooHard()
        case .jumped: Cue(name: variant("jumped"))
        case .landed(let speed): Cue(name: speed >= 12 ? "landed_hard" : "landed_soft")
        case .boulderLoosened: Cue(name: "boulder_loosened")
        case .boulderLanded: Cue(name: "boulder_landed")
        case .found(.elara): Cue(name: "found_elara")
        case .found(.stamp), .found(.ability): Cue(name: "found_stamp")
        case .found(.finn): Cue(name: "found_finn")
        case .nurseryOpened: Cue(name: "nursery_opened", delay: 2)
        case .steamLift: Cue(name: "steam_lift")
        case .reached(.seam): Cue(name: "reached_seam")
        case .reached(.village): nil
        case .reached: Cue(name: "reached_layer")
        case .hurt: Cue(name: "hurt")
        case .fainted: Cue(name: "fainted")
        case .lampOut: Cue(name: "lamp_out")
        case .grappled: Cue(name: "grapple_hit")
        case .grappleMissed: Cue(name: "grapple_miss")
        case .sealLit: Cue(name: "seal_lit")
        case .sealBroken: Cue(name: "seal_broken")
        case .poured: pour()
        case .splashed(let speed): Cue(name: speed >= 9 ? "splash_in_hard" : "splash_in")
        case .surfaced: Cue(name: "splash_out")
        case .swam: Cue(name: variant("swim"))
        }
    }

    /// The rules send this every 0.2 s while the player keeps pushing. Every second one is enough.
    private mutating func tooHard() -> Cue? {
        tooHardCount += 1
        return tooHardCount % 2 == 1 ? Cue(name: variant("too_hard")) : nil
    }

    /// Sand can leave many tiles at once, and one soft hiss is enough for a few of them.
    private mutating func pour() -> Cue? {
        pourCount += 1
        return pourCount % 4 == 1 ? Cue(name: variant("sand_pour")) : nil
    }

    mutating func footstep() -> Cue { Cue(name: variant("step", of: 4)) }

    /// One of a few takes, never the same one twice running.
    private mutating func variant(_ base: String, of count: Int = 3) -> String {
        let pick = (1...count).filter { $0 != lastVariant[base] }.randomElement()!
        lastVariant[base] = pick
        return "\(base)_\(pick)"
    }
}

/// How loud the music and background sound of each place should be.
enum SoundMix {
    static let places = ["village", "layer1_cedar_roots", "layer2_fire_and_ice", "layer3_rose_city",
                         "layer4_red_earth", "layer5_edge_of_the_sea", "seam"]
    static let silent = [Float](repeating: 0, count: places.count * 2)

    static func volumes(for game: Game) -> [Float] {
        var volumes = silent
        let depth = Int(game.player.position.y)
        let place = if game.isAtSurface { 0 }
            else if depth >= Layer.rows * Layer.allCases.count { places.count - 1 }
            else { Layer.at(depth: depth).rawValue + 1 }
        // Half as loud under water, where everything sounds far away.
        let music: Float = game.isUnderWater ? 0.5 : 1
        if place > 0 { volumes[0] = 0.25 * music }
        volumes[place] = music
        volumes[places.count + place] = 1
        return volumes
    }
}
