import GameCore

/// Which sound goes with which event, from Audio/README.md.
struct SoundTable {
    struct Cue: Equatable {
        var name: String
        var delay = 0.0
    }

    private var lastVariant: [String: Int] = [:]
    private var tooHardCount = 0

    mutating func cue(for event: Event) -> Cue? {
        switch event {
        case .hit(_, let material): Cue(name: variant("hit_\(Self.name(material))"))
        case .broke(_, let material): Cue(name: variant("broke_\(Self.name(material))"))
        case .collected(let ore): Cue(name: "collected_\(Self.name(ore))")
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
        case .creature: nil
        }
    }

    /// The rules send this every 0.2 s while the player keeps pushing. Every second one is enough.
    private mutating func tooHard() -> Cue? {
        tooHardCount += 1
        return tooHardCount % 2 == 1 ? Cue(name: variant("too_hard")) : nil
    }

    /// One of three takes, never the same one twice running.
    private mutating func variant(_ base: String) -> String {
        let pick = (1...3).filter { $0 != lastVariant[base] }.randomElement()!
        lastVariant[base] = pick
        return "\(base)_\(pick)"
    }

    /// The hardest rocks share the hard rock's sounds until they have their own.
    private static func name(_ material: GameCore.Material) -> String {
        switch material {
        case .hardRock, .denseRock, .ancientRock: "hardrock"
        default: "\(material)"
        }
    }

    private static func name(_ ore: Ore) -> String {
        switch ore {
        case .opal: "amethyst"
        case .pearl: "silver"
        default: "\(ore)"
        }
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
        if place > 0 { volumes[0] = 0.25 }
        volumes[place] = 1
        volumes[places.count + place] = 1
        return volumes
    }
}
