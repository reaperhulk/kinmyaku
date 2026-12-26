/// Things worth remembering, each earned once in a saved game.
///
/// The raw values are in every save and are meant to be the ids in Game Center later, so they must never change.
public enum Achievement: String, Codable, Sendable, CaseIterable, Hashable {
    // Digging
    case firstGold = "first_gold"
    case manyTiles = "dig_1000_tiles"
    case stashes = "open_10_stashes"
    case fullPack = "full_pack_home"
    case darkHome = "home_without_light"
    case steam = "ride_steam"
    case vault = "open_vault"
    case animals = "meet_all_animals"
    // Going down
    case fireAndIce = "reach_fire_and_ice"
    case roseCity = "reach_rose_city"
    case redEarth = "reach_red_earth"
    case edgeOfTheSea = "reach_edge_of_the_sea"
    case seam = "reach_seam"
    // The village
    case firstRepair = "first_repair"
    case tenRepairs = "mend_10_buildings"
    case wholeStreet = "mend_whole_street"
    case shrine = "mend_shrine"
    // Tools and charms
    case bestTool = "one_best_tool"
    case allBestTools = "all_best_tools"
    case abilities = "find_all_abilities"
    case charms = "wear_3_charms"
    // Finds
    case firstStamp = "first_stamp"
    case allStamps = "all_stamps"
    case firstElara = "first_elara"
    case allElaras = "all_elaras"
    case finn = "find_finn"
    case everything = "everything"

    /// How many it takes.
    public var goal: Int {
        switch self {
        case .manyTiles: 1000
        case .stashes, .tenRepairs: 10
        case .animals: CreatureKind.allCases.count
        case .wholeStreet: Repair.allCases.count - 1
        case .allBestTools: Tool.allCases.count
        case .abilities: Ability.allCases.count
        case .charms: 3
        case .allStamps: Place.allCases.count
        case .allElaras: Layer.allCases.count
        default: 1
        }
    }

    /// Would give away the story. It stays hidden until it is earned.
    public var isSecret: Bool {
        switch self {
        case .seam, .shrine, .firstElara, .allElaras, .finn, .everything: true
        default: false
        }
    }
}

/// What a saved game remembers for its achievements, beyond what the mountain and the player's things already tell.
public struct Deeds: Codable, Sendable, Equatable {
    public internal(set) var earned: Set<Achievement> = []
    var tilesDug = 0
    var steamRides = 0
    var vaultsOpened = 0
    var animalsMet: Set<CreatureKind> = []

    mutating func count(_ events: [Event]) {
        for event in events {
            switch event {
            case .broke(_, let material) where material != .boulder: tilesDug += 1
            case .steamLift: steamRides += 1
            case .sealBroken: vaultsOpened += 1
            case .creature(let kind, _, _): animalsMet.insert(kind)
            default: break
            }
        }
    }
}

extension CreatureKind: Codable {}

extension Game {
    /// How far the player has come, from 0 to the goal.
    public func progress(of achievement: Achievement) -> Int {
        deeds.earned.contains(achievement) ? achievement.goal : min(count(for: achievement), achievement.goal)
    }

    /// False while the page should not even count this among its secrets: nobody is told that there is somebody else to find.
    public func mentions(_ achievement: Achievement) -> Bool { achievement != .finn || deeds.earned.contains(.finn) }

    /// True while the page should not tell what this is.
    public func hides(_ achievement: Achievement) -> Bool {
        guard achievement.isSecret, !deeds.earned.contains(achievement) else { return false }
        // Once she has been found, there is no harm in saying that she hides elsewhere too.
        return achievement != .allElaras || !deeds.earned.contains(.firstElara)
    }

    private func count(for achievement: Achievement) -> Int {
        func has(_ isTrue: Bool) -> Int { isTrue ? 1 : 0 }
        func found(_ find: Find) -> Bool { progress.finds.contains(find) }
        return switch achievement {
        // All gold comes from the mountain, and mending is the only use for it.
        case .firstGold: has(progress.gold > 0 || progress.pack[.gold, default: 0] > 0 || !progress.repairs.isEmpty)
        case .manyTiles: deeds.tilesDug
        // Finn's door is among them, but it was no jar.
        case .stashes: world.opened.count - has(isFinnsWayOpen)
        // Resting empties the pack and fills the lamp, so these are true only for someone who has just walked in.
        case .fullPack: has(isAtSurface && progress.isPackFull)
        // An endless lamp counts as out once it would have been.
        case .darkHome: has(isAtSurface && player.lampLeft - progress.assist.spared <= 0)
        case .steam: deeds.steamRides
        case .vault: deeds.vaultsOpened
        case .animals: deeds.animalsMet.count
        case .fireAndIce: has(progress.reached.contains(.fireAndIce))
        case .roseCity: has(progress.reached.contains(.roseCity))
        case .redEarth: has(progress.reached.contains(.redEarth))
        case .edgeOfTheSea: has(progress.reached.contains(.edgeOfTheSea))
        case .seam: has(progress.reached.contains(.seam))
        case .firstRepair, .tenRepairs: progress.repairs.count
        case .wholeStreet: progress.repairs.count - has(progress.isFinished)
        case .shrine: has(progress.isFinished)
        case .bestTool, .allBestTools: Tool.allCases.count { progress.level($0) == $0.prices.count }
        case .abilities: Ability.allCases.count { progress.has($0) }
        case .charms: progress.charms.count
        case .firstStamp, .allStamps: Place.allCases.count { found(.stamp($0)) }
        case .firstElara, .allElaras: Layer.allCases.count { found(.elara($0)) }
        case .finn: has(found(.finn))
        case .everything: has(progress.isComplete)
        }
    }

    /// Marks everything that has been earned by now, and returns what is new, in the order of the page.
    @discardableResult
    mutating func earnAchievements() -> [Achievement] {
        guard deeds.earned.count < Achievement.allCases.count else { return [] }
        let new = Achievement.allCases.filter { !deeds.earned.contains($0) && count(for: $0) >= $0.goal }
        deeds.earned.formUnion(new)
        return new
    }

    /// Works out from the mountain what a save from before there were achievements did not count.
    mutating func recallDeeds() {
        guard world.seed != 0 else { return }
        let new = world.asNew
        func count(_ world: World, _ matches: (Material) -> Bool) -> Int {
            (0..<world.height).reduce(0) { sum, y in sum + (0..<world.width).count { matches(world[$0, y].material) } }
        }
        deeds.tilesDug = max(0, count(new) { $0.toughness != nil } - count(world) { $0.toughness != nil })
        deeds.vaultsOpened = count(world) { $0 == .seal } < count(new) { $0 == .seal } ? 1 : 0
    }
}
