import Foundation
import GameCore
import Scenery

/// Which sound goes with which event, from Audio/README.md.
struct SoundTable {
    struct Cue: Equatable {
        var name: String
        var delay = 0.0
    }

    /// The sounds of one kind of ground, from grounds.json. Without a name the ordinary sound is right.
    struct Ground: Decodable, Equatable { var dig, step: String? }
    var grounds = Self.allGrounds
    static let allGrounds: [String: Ground] = Bundle.main.url(forResource: "grounds", withExtension: "json", subdirectory: "Assets/Sounds")
        .flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode([String: Ground].self, from: $0) } ?? [:]

    private var lastVariant: [String: Int] = [:]
    private var tooHardCount = 0
    private var pourCount = 0
    private var isLastOre = false
    private var row = (ore: Ore.copper, count: 0, last: ContinuousClock.now)
    /// The pickaxes from level 4 on sing a little when they are swung.
    var isFinePickaxe = false
    /// The everlasting wick goes on glowing after the lamp.
    var hasWick = false

    /// `ground` is the picture of the tile that was hit or landed on.
    mutating func cue(for event: Event, ground: String? = nil) -> Cue? {
        let ground = ground.flatMap { grounds[$0] }
        return switch event {
        case .hit(_, let material): Cue(name: variant(Self.dig("hit", material, ground), of: 5))
        case .broke(_, let material): Cue(name: variant(Self.dig("broke", material, ground), of: 5))
        case .collected(let ore): collected(ore)
        case .packFull: Cue(name: "pack_full")
        case .tooHard: tooHard()
        case .jumped: Cue(name: variant("jumped"))
        case .landed(let speed): Cue(name: speed >= 12 ? "landed_hard" : "landed_\(ground?.step ?? "soft")")
        case .boulderLoosened: Cue(name: "boulder_loosened")
        case .boulderLanded: Cue(name: "boulder_landed")
        case .found(.elara(let layer)): Cue(name: "found_elara_\(layer.rawValue + 1)")
        case .found(.stamp): Cue(name: "found_stamp")
        case .found(.ability): Cue(name: "found_ability")
        case .found(.finn): Cue(name: "found_finn")
        // Heard with its card, because the gold runs in time with it.
        case .found(.treasure): nil
        case .found(.letter): Cue(name: "letter_found")
        case .found(.pebble): Cue(name: "pebble_given")
        case .found(.keepsake(let keepsake)): Cue(name: "keepsake_\(keepsake.rawValue)")
        // Five lanterns sing the village tune, one note further each, in whichever order she comes to them.
        // The kiln's fire climbs a chord, one step for each room.
        case .lit(let cell, let left) where SidePlace.at(row: cell.y)?.isKiln == true: Cue(name: "kiln_hearth_\((SidePlace.at(row: cell.y)?.lanterns.count ?? 0) - left)")
        case .lit(let cell, let left): Cue(name: "lantern_lit_\((SidePlace.at(row: cell.y)?.lanterns.count ?? 0) - left)")
        // The tune finishes first.
        case .gateOpened(.climbingKiln): Cue(name: "kiln_opened", delay: 1.5)
        case .gateOpened(.tideCave): Cue(name: "tide_turns", delay: 1.5)
        case .gateOpened(.walledGarden): Cue(name: "garden_blooms")
        // The last phrase has its own sound.
        case .gateOpened(.bellHall): nil
        // All five kites fly, and the wind is glad of it.
        case .gateOpened(.windyPeak): Cue(name: variant("wind_gust"), delay: 1.5)
        case .gateOpened: Cue(name: "hall_opens", delay: 3)
        case .tideTurned(let isRising): Cue(name: isRising ? "tide_rises" : "tide_falls")
        case .turned: Cue(name: variant("mirror_turns"))
        // The last one has a sound of its own, for the whole garden.
        case .bloomed(_, let left): left == 0 ? nil : Cue(name: variant("seed_blooms"))
        case .rang(_, let note, _): Cue(name: "song_bell_\(note + 1)")
        case .misheard: Cue(name: "song_wrong", delay: 0.8)
        case .sungBack: Cue(name: "song_done", delay: 0.8)
        case .handedPebble: Cue(name: variant("pebble_handed"))
        // Heard from the moment it begins to open. See GearSounds.
        case .obeyed: nil
        case .springReturned: Cue(name: "spring_returns")
        // The scene of the falling wall has its own sounds, in time with the stones.
        case .nurseryOpened: nil
        case .steamLift: Cue(name: "steam_lift")
        case .reached(.seam): Cue(name: "reached_seam")
        case .reached(.village): nil
        // A place on the way is no arrival.
        case .reached(let stop) where stop.isHalfway: Cue(name: "reached_halfway")
        case .reached: Cue(name: "reached_layer")
        case .hurt: Cue(name: "hurt")
        case .fainted: Cue(name: "fainted")
        case .lampOut: Cue(name: "lamp_out")
        case .grappled: Cue(name: "grapple_hit")
        case .grappleMissed: Cue(name: "grapple_miss")
        case .sealLit: Cue(name: "seal_lit")
        case .sealBroken: Cue(name: "seal_broken")
        // What stands at the sea is a chest with a lock.
        case .smashed(let cell) where Layer.at(depth: cell.y) == .edgeOfTheSea: Cue(name: "chest_opens")
        case .smashed(let cell): Cue(name: variant(Self.smash(Layer.at(depth: cell.y))))
        case .poured: pour()
        case .splashed(let speed): Cue(name: speed >= 9 ? "splash_in_hard" : "splash_in")
        case .surfaced: Cue(name: "splash_out")
        case .swam: Cue(name: variant("swim"))
        // Few creatures have a sound for everything they do. A name without a file is silent.
        case .creature(let kind, let act, _): Cue(name: "creature_\(kind)_\(act)".lowercased())
        case .swung: Cue(name: variant(isFinePickaxe ? "swing_fine" : "swing"))
        case .struck(let kind, _): Cue(name: variant("strike_\(Self.hide(kind))"))
        case .launched: Cue(name: "rocket_start")
        case .exploded: Cue(name: variant("cracker_blast"))
        case .stomped: Cue(name: variant("ground_smash", of: 2))
        case .rose: Cue(name: "daruma_rises")
        case .healed: Cue(name: "heart_returns")
        case .putBack: Cue(name: "pack_swap")
        // Heard when its notice comes up, which may be later.
        case .earned: nil
        }
    }

    /// A second sound that answers the first a little later.
    static func echo(of event: Event, hasWick: Bool = false) -> Cue? {
        switch event {
        case .found(.stamp(let place)): Cue(name: "charm_\(place)".lowercased(), delay: 1.2)
        case .lampOut where hasWick: Cue(name: "wick_glows", delay: 1.4)
        // What the animal has to say about it.
        case .struck(let kind, _): Cue(name: "creature_\(kind)_knocked".lowercased(), delay: 0.05)
        default: nil
        }
    }

    /// The gold in the sound sets out with the gold on the card.
    static func mending(_ treasure: Treasure) -> Cue { Cue(name: "treasure_\(treasure)".lowercased(), delay: MendedPicture.wait) }

    static func mended(_ repair: Repair) -> Cue { Cue(name: "repair_\(repair)".lowercased(), delay: 2.5) }

    /// What the pickaxe meets.
    private static func hide(_ kind: CreatureKind) -> String {
        switch kind {
        case .scorpion, .scarab, .hermitCrab: "shell"
        case .newt, .puffer, .seal: "wet"
        case .echidna: "spines"
        default: "soft"
        }
    }

    /// A few pieces of one ore in a quick row climb a step each. The rarer ones never come in a row, and always sound the same.
    private mutating func collected(_ ore: Ore) -> Cue {
        let now = ContinuousClock.now, takes = switch ore { case .copper: 5; case .silver: 4; case .amethyst: 3; default: 1 }
        let count = row.ore == ore && row.last.duration(to: now) < .seconds(1.5) ? min(row.count + 1, takes) : 1
        row = (ore, count, now)
        return Cue(name: count == 1 ? "collected_\(ore)" : "collected_\(ore)_\(count)")
    }

    /// The rules send this every 0.2 s while the player keeps pushing. Every second one is enough.
    private mutating func tooHard() -> Cue? {
        tooHardCount += 1
        return tooHardCount % 2 == 1 ? Cue(name: variant("too_hard")) : nil
    }

    /// The prize of a hand-made room was taken: what it hides, or where that is only ore, the last of it.
    /// `world` is the mountain after the event.
    static func solves(_ event: Event, in world: World) -> Bool {
        switch event {
        case .found(let find): return world.rooms.contains { Room.named($0.name)?.prize == find }
        case .broke(let cell, _):
            guard let place = world.room(at: cell.x, cell.y), let room = Room.named(place.name), room.prize == nil else { return false }
            let ores = room.cells(["1", "2", "3", "4", "5", "g", "G"]).map { Cell(place.corner.x + $0.x, place.corner.y + $0.y) }
            return ores.contains(cell) && ores.allSatisfy { world[$0.x, $0.y].ore == nil }
        default: return false
        }
    }

    /// Everything that an event sounds like, and how long to wait before each.
    mutating func cues(for event: Event, ground: String? = nil, in world: World) -> [(cue: Cue, delay: Double)] {
        // The ore is taken right after its rock breaks, unless the pack is full.
        let wasLastOre = isLastOre, solves = Self.solves(event, in: world)
        isLastOre = if case .broke = event { solves } else { false }
        if wasLastOre, case .collected = event { return [(Self.solved, 0)] }
        let isPrize = solves && !isLastOre
        // The notes for a piece of ore are always in tune. The piece itself knocks a little differently each time.
        let clink: Cue? = if case .collected(let ore) = event { Cue(name: variant("clink_\(ore)", of: 4)) } else { nil }
        // Clay that holds back a spring lets the water go.
        let water: Cue? = if case .broke(let cell, _) = event, let place = SidePlace.at(row: cell.y), place.source != nil, place.plugs.contains(cell) { Cue(name: variant("basin_opens", of: 2)) } else { nil }
        let own = [cue(for: event, ground: ground), clink, water, Self.echo(of: event, hasWick: hasWick)].compactMap(\.self).map { (cue: $0, delay: isPrize ? Self.solvedLead : 0) }
        return isPrize ? [(Self.solved, 0)] + own : own
    }
    static let solved = Cue(name: "room_solved")
    static func earned(_ achievement: Achievement) -> Cue {
        Cue(name: achievement == .everything ? "achievement_all" : achievement.isSecret ? "achievement_secret" : "achievement")
    }
    /// The find's own sound comes after that of the room.
    static let solvedLead = 1.2

    /// Casks and crates are wood, the ice has something frozen in, and the jars of the desert are clay.
    private static func smash(_ layer: Layer) -> String {
        switch layer {
        case .cedarRoots, .redEarth: "broke_wood"
        case .fireAndIce: "broke_ice"
        case .roseCity: "broke_tile"
        case .edgeOfTheSea: "broke_wood"
        }
    }

    /// Sand can leave many tiles at once, and one soft hiss is enough for a few of them.
    private mutating func pour() -> Cue? {
        pourCount += 1
        return pourCount % 4 == 1 ? Cue(name: variant("sand_pour")) : nil
    }

    mutating func footstep(on ground: String? = nil) -> Cue {
        Cue(name: variant(ground.flatMap { grounds[$0]?.step }.map { "step_\($0)" } ?? "step", of: 6))
    }

    /// The hardest rocks always sound like themselves, because that tells the player how hard they are.
    private static func dig(_ verb: String, _ material: GameCore.Material, _ ground: Ground?) -> String {
        let isPlain = ![.denseRock, .ancientRock, .boulder].contains(material)
        return "\(verb)_\(isPlain ? ground?.dig ?? "\(material)" : "\(material)")".lowercased()
    }

    /// One of a few takes, never the same one twice running.
    private mutating func variant(_ base: String, of count: Int = 3) -> String {
        let pick = (1...count).filter { $0 != lastVariant[base] }.randomElement()!
        lastVariant[base] = pick
        return "\(base)_\(pick)"
    }
}

/// The space around her, which answers every sound that she makes.
enum Space: CaseIterable, Sendable {
    /// Roots and soft earth, close around her.
    case burrow
    case iceHall, tomb, redCave, seaCave, hallOfGold

    /// How much of it is heard, from 0 to 1. Little: digging is heard for hours.
    var share: Float {
        switch self {
        case .burrow: 0.07
        case .redCave: 0.09
        case .iceHall, .seaCave: 0.13
        case .tomb: 0.14
        case .hallOfGold: 0.18
        }
    }
}

/// How loud the music and background sound should be, by file name.
enum SoundMix {
    /// Nil in the open air and under water.
    static func space(for game: Game) -> Space? {
        if game.isAtSurface || game.isUnderWater { return nil }
        if game.sidePlace?.isInOpenAir == true { return nil }
        // The other side places are halls of stone, wherever their rows are.
        return game.sidePlace == nil ? space(at: Int(game.player.position.y)) : .tomb
    }

    static func space(at depth: Int) -> Space {
        guard depth < Layer.rows * Layer.allCases.count else { return .hallOfGold }
        return switch Layer.at(depth: depth) {
        case .cedarRoots: .burrow
        case .fireAndIce: .iceHall
        case .roseCity: .tomb
        case .redEarth: .redCave
        case .edgeOfTheSea: .seaCave
        }
    }

    static let places = ["village", "layer1_cedar_roots", "layer2_fire_and_ice", "layer3_rose_city",
                         "layer4_red_earth", "layer5_edge_of_the_sea", "seam"]
    /// The village's music fills out as it is mended: the piece, and the repairs it needs.
    static let village = [("music_village_broken", 0), ("music_village_waking", 2), ("music_village", 6),
                          ("music_village_lively", 11), ("music_village_festival", 17)]

    /// Some skies have their own piece, with the same chords, once the village has come back to life.
    static let skies: [SkyName: String] = [.night: "music_village_night", .snow: "music_village_snow", .blossom: "music_village_blossom"]
    static let skyRepairs = 6

    static func ambient(_ sky: SkyName) -> String { sky == .evening ? "ambient_village" : "ambient_village_\(sky)" }

    /// `round` goes up as the music repeats, and layers take turns between their two pieces.
    static func volumes(for game: Game, round: Int = 0, sky: SkyName = .evening, isInShop: Bool = false) -> [String: Float] {
        let depth = Int(game.player.position.y)
        // Each place beside the mountain has its own piece, which plays alone.
        if game.sidePlace == .finnsDoors { return ["ambient_finns_doors": 1, "music_finns_room": 1] }
        // The wind above the clouds, and the village's tune from far below.
        if game.sidePlace == .windyPeak { return ["ambient_high_sky": 1, "music_village_blossom": 0.8] }
        if let place = game.sidePlace { return ["ambient_\(place.rawValue)": 1, "music_\(place.rawValue)": game.isUnderWater ? 0.5 : 1] }
        let place = if game.isAtSurface { 0 }
            else if depth >= Layer.rows * Layer.allCases.count { places.count - 1 }
            else { Layer.at(depth: depth).rawValue + 1 }
        let home = village.last { $0.1 <= game.progress.repairs.count }!.0
        var volumes: [String: Float] = [place == 0 ? ambient(sky) : "ambient_\(places[place])": 1]
        guard place > 0 else {
            let piece = game.progress.repairs.count >= skyRepairs ? skies[sky] ?? home : home
            volumes[isInShop ? "music_shop" : piece] = 1
            // Every part of the street has air and musicians of its own. The shop has its own music.
            let town = TownSounds.volumes(at: game.player.position.x, repairs: game.progress.repairs, isDark: [.dusk, .night].contains(sky))
            for (name, volume) in town where !(isInShop && name.hasPrefix("music_")) { volumes[name] = volume }
            // The street sinks away under whoever flies up to the clouds, and only the wind is left. The tune can still be made out.
            let height = height(game.player.position.y)
            if height > 0 {
                for name in volumes.keys where name.hasPrefix("ambient_") || name.hasPrefix("music_town_") { volumes[name]! *= 1 - 0.85 * height }
                volumes[piece] = 1 - 0.4 * height
                volumes["ambient_high_sky"] = height
            }
            return volumes
        }
        // Half as loud under water, where everything sounds far away.
        var music: Float = game.isUnderWater ? 0.5 : 1
        let tension = if game.player.health == 1 { "music_danger" }
            else if game.player.lampLeft < 15 { "music_low_lamp" } else { String?.none }
        if let tension {
            volumes[tension] = music
            music *= 0.7
        } else if let special = special(for: game) {
            volumes[special] = music
            return volumes
        }
        if place < places.count - 1, round % 2 == 1 {
            // The second pieces have other chords, which the village's would clash with.
            volumes["music_\(places[place])_2"] = music
        } else {
            volumes["music_\(places[place])"] = music
            volumes[home] = 0.25 * music
        }
        return volumes
    }

    /// 0 over the roofs, to 1 among the high clouds.
    static func height(_ y: Double) -> Float { Float(min(max((-4 - y) / 7, 0), 1)) }

    /// Finn's room and the hand-made rooms have a piece that plays alone.
    private static func special(for game: Game) -> String? {
        let feet = game.player.position, cell = Cell(Int(feet.x.rounded(.down)), Int((feet.y - 0.5).rounded(.down)))
        if let door = game.world.nursery, abs(door.x - cell.x) <= 3, abs(door.y - cell.y) <= 3 { return "music_finns_room" }
        return game.world.room(at: cell.x, cell.y) == nil ? nil : "music_rooms"
    }
}
