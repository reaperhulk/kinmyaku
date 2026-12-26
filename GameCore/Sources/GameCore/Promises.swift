/// Something that somebody in the village asks for. Nobody has to do it, and nothing in the story waits for it.
///
/// The raw values are in every save, so they stay as they are.
public enum Promise: String, Codable, Sendable, ByCase {
    case lanterns = "light_the_path", letters = "lost_letters", spring = "wake_the_spring", kiln = "light_the_kiln", tide = "visit_the_tide_cave", garden = "wake_the_garden", bells = "answer_the_bells", kites = "free_the_kites"

    /// Who asks, and who says thanks.
    public var giver: Repair {
        switch self {
        case .lanterns: .lanterns
        case .letters: .stampOffice
        case .spring: .bathhouse
        case .kiln: .pottery
        case .tide: .boathouse
        case .garden: .herbGarden
        case .bells: .pagoda
        case .kites: .windmill
        }
    }

    /// Coins that they give for it.
    public var reward: Int {
        switch self {
        case .lanterns: 80
        case .letters: 900
        case .spring: 300
        case .kiln: 260
        case .tide: 320
        case .garden: 600
        case .bells: 1200
        case .kites: 750
        }
    }
}

/// What she has promised and how far she has come. Kept in the save, and empty in one from before there were promises.
public struct Promises: Codable, Sendable, Equatable {
    public internal(set) var made: Set<Promise> = []
    /// Done, and thanked for.
    public internal(set) var kept: Set<Promise> = []
    /// Numbers of the stone lanterns that burn, for each place.
    public internal(set) var lit: [SidePlace: Set<Int>] = [:]
    public internal(set) var delivered: Set<Letter> = []
    /// Where the water runs again.
    public internal(set) var springs: Set<SidePlace> = []
    /// Numbers of the garden mirrors that have been turned, and of the seeds that have grown, for each place.
    public internal(set) var turned: [SidePlace: Set<Int>] = [:]
    public internal(set) var grown: [SidePlace: Set<Int>] = [:]
    /// Notes that have been rung back to a hall that sings, all its phrases together.
    public internal(set) var notes: [SidePlace: Int] = [:]
    /// Counts reminders, so that each is another one.
    var reminders = 0
}

extension Promises {
    private enum Keys: String, CodingKey { case made, kept, lit, delivered, springs, turned, grown, notes, reminders }

    /// A save from before there was a spring has none that runs.
    public init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: Keys.self)
        made = try box.decode(Set<Promise>.self, forKey: .made)
        kept = try box.decode(Set<Promise>.self, forKey: .kept)
        lit = try box.decode([SidePlace: Set<Int>].self, forKey: .lit)
        delivered = try box.decode(Set<Letter>.self, forKey: .delivered)
        springs = try box.decodeIfPresent(Set<SidePlace>.self, forKey: .springs) ?? []
        turned = try box.decodeIfPresent([SidePlace: Set<Int>].self, forKey: .turned) ?? [:]
        grown = try box.decodeIfPresent([SidePlace: Set<Int>].self, forKey: .grown) ?? [:]
        notes = try box.decodeIfPresent([SidePlace: Int].self, forKey: .notes) ?? [:]
        reminders = try box.decode(Int.self, forKey: .reminders)
    }
}

extension KeyedDecodingContainer {
    /// A save from before there were promises has none.
    func decode(_ type: Promises.Type, forKey key: Key) throws -> Promises { try decodeIfPresent(type, forKey: key) ?? Promises() }
}

/// Old letters that were never delivered, one hidden in each layer. Each is for whoever looks after a house now.
public enum Letter: String, Codable, Sendable, ByCase {
    case teahouse, forge, carpenter, glassworks, boathouse

    public var layer: Layer { Layer(rawValue: Self.allCases.firstIndex(of: self)!)! }
    public var recipient: Repair { Repair(rawValue: rawValue)! }
}

/// What somebody says about a promise, one line after another.
public struct Talk: Equatable, Sendable {
    public enum Mood: Sendable { case asks, waits, reads, thanks }
    public let speaker: Repair
    public let mood: Mood
    public let lines: [String]
    /// Coins that they hand over at the end.
    public var coins = 0
}

extension Game {
    /// How much of it is done, and how much there is.
    public func progress(of promise: Promise) -> (done: Int, of: Int) {
        switch promise {
        case .lanterns: (promises.lit[.lanternPath, default: []].count, SidePlace.lanternPath.lanterns.count)
        case .letters: (promises.delivered.count, Letter.allCases.count)
        case .spring: springProgress(in: .hotSpring)
        case .tide: (promises.lit[.tideCave, default: []].count, SidePlace.tideCave.lanterns.count)
        case .kiln: (promises.lit[.climbingKiln, default: []].count, SidePlace.climbingKiln.lanterns.count)
        case .kites: (promises.lit[.windyPeak, default: []].count, SidePlace.windyPeak.lanterns.count)
        case .bells: (sung(in: .bellHall), SidePlace.bellHall.songs.count)
        case .garden: (promises.grown[.walledGarden, default: []].count, SidePlace.walledGarden.seeds.count)
        }
    }

    public func isDone(_ promise: Promise) -> Bool { let (done, all) = progress(of: promise); return done >= all }

    /// Letters that she carries.
    public var letters: [Letter] { Letter.allCases.filter { progress.finds.contains(.letter($0)) && !promises.delivered.contains($0) } }

    /// True while somebody has something to ask, to be given or to be thankful for, so that a sign can be shown beside them.
    public func hasNews(_ repair: Repair) -> Bool {
        guard progress.repairs.contains(repair) else { return false }
        return letters.contains { $0.recipient == repair }
            || Promise.allCases.contains { $0.giver == repair && !promises.kept.contains($0) && (!promises.made.contains($0) || isDone($0)) }
    }

    /// Call when she stops beside somebody. Nil when they have nothing to say about a promise, and then they chat as always.
    /// `isNews` leaves out reminders, so that they can take turns with the chat.
    public mutating func talk(to repair: Repair, isNews: Bool = false) -> Talk? {
        guard isAtSurface, progress.repairs.contains(repair) else { return nil }
        if let letter = letters.first(where: { $0.recipient == repair }) {
            promises.delivered.insert(letter)
            return Talk(speaker: repair, mood: .reads, lines: ["\"\(letter.text)\"", letter.reply])
        }
        guard let promise = Promise.allCases.first(where: { $0.giver == repair && !promises.kept.contains($0) }) else { return nil }
        if isDone(promise) {
            // Somebody may have done it before being asked.
            promises.made.insert(promise)
            promises.kept.insert(promise)
            progress.coins += promise.reward
            return Talk(speaker: repair, mood: .thanks, lines: promise.words.thanks, coins: promise.reward)
        }
        if promises.made.insert(promise).inserted {
            if promise == .letters { world.hideLetters(notIn: progress.finds) }
            return Talk(speaker: repair, mood: .asks, lines: promise.words.asks)
        }
        guard !isNews else { return nil }
        let (done, all) = progress(of: promise), words = promise.words, turn = promises.reminders % (words.waits.count + 1)
        promises.reminders += 1
        return Talk(speaker: repair, mood: .waits, lines: [turn == 0 ? words.left(all - done) : words.waits[turn - 1]])
    }

    /// A painting that she stands in front of, and what it tells.
    public var painting: (lines: [String], place: Vec2)? {
        guard let place = sidePlace, player.grounded else { return nil }
        let spots = place.paintings
        guard let index = spots.firstIndex(where: { abs(Double($0.x) + 0.5 - player.position.x) < 1.6 && abs(Double($0.y + 1) - player.position.y) < 1.1 }),
              place.tales.indices.contains(index) else { return nil }
        return (place.tales[index], Vec2(Double(spots[index].x) + 0.5, Double(spots[index].y + 1)))
    }
}

extension World {
    /// Puts the letters where they fell. They have random numbers of their own, so everything else stays where it is.
    mutating func hideLetters(notIn finds: Set<Find>) {
        var random = SplitMix64(seed: seed ^ 0x1E77_E125)
        for letter in Letter.allCases where !finds.contains(.letter(letter)) && !hidden.contains(where: { $0.find == .letter(letter) }) {
            let taken = Set(hidden.map(\.cell) + vents.map(\.cell) + stashes.map(\.cell))
            let free = ledges(in: letter.layer).filter { !taken.contains($0) && !hidesFinn($0) && water($0.x, $0.y) == 0 && !isSolid($0.x, $0.y - 1) }
            let row = letter.layer.rawValue * Layer.rows + 20
            hidden.append(HiddenFind(find: .letter(letter), cell: free.randomElement(using: &random) ?? digPocket(near: row, &random)))
        }
    }
}
