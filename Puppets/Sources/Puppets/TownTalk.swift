import GameCore

/// Chooses what somebody on the street says: what the player needs to know now, then what has just happened, then what to
/// aim for, and otherwise something of their own. Keep one for each saved game. Tell it what happens, and ask it for words.
public struct TownTalk: Sendable {
    public struct Words: Sendable, Equatable {
        public let text: String
        /// Which sound of their voice goes with it: hello, hum, wonder, ask, thanks or laugh.
        public let tone: String

        public init(text: String, tone: String) { (self.text, self.tone) = (text, tone) }
    }

    /// Something worth talking about.
    enum News: Hashable, Sendable {
        case ore(Ore), find(Find), mended(Repair), reached(LiftStop), bought(Tool)
        case lantern, gate(SidePlace), kept(Promise)
        case crackers, rocket
        case fainted, lampOut, packFull, tooHard
    }

    /// The latest is last.
    private(set) var news: [News] = []
    /// How often each thing has been talked about. Two people may mention the same thing, and then it is old.
    private var told: [String: Int] = [:]
    private var said: Set<String> = []
    private var met: Set<Townsperson> = []
    private var visits: [Townsperson: Int] = [:], chats: [Townsperson: Int] = [:]
    private var seen: Set<Ore> = []
    private var last: Progress?
    /// Promises that were kept when they were last asked. Those from before that are old news.
    private var kept: Set<Promise>?
    /// Loads sold since something new was found, bought, mended or reached. After a few of them she may need help.
    private var loads = 0
    /// Who has helped since then, and with what.
    private var helpers: Set<Townsperson> = [], advice: Set<String> = []
    private var faints = 0, darkness = 0

    public init() {}

    // MARK: News

    /// Call this whenever the game has moved on. `progress` tells what was bought and mended in the meantime.
    public mutating func notice(_ events: [Event], _ progress: Progress) {
        for event in events {
            switch event {
            case .collected(let ore): if !(last ?? progress).knows(ore), seen.insert(ore).inserted { add(.ore(ore)) }
            case .found(let find): add(.find(find)); getsOn()
            case .reached(let stop): add(.reached(stop)); getsOn()
            case .lit(let cell, _): if SidePlace.at(row: cell.y) == .lanternPath { add(.lantern) }
            case .gateOpened(let place), .springReturned(let place): add(.gate(place)); getsOn()
            case .fainted: add(.fainted); faints += 1
            case .lampOut: add(.lampOut); darkness += 1
            case .packFull: add(.packFull)
            case .tooHard: add(.tooHard)
            default: break
            }
        }
        if let last {
            for repair in Repair.allCases where progress.repairs.contains(repair) && !last.repairs.contains(repair) { add(.mended(repair)); getsOn() }
            for tool in Tool.allCases where progress.level(tool) > last.level(tool) { add(.bought(tool)); getsOn() }
            if progress.crackers > last.crackers { add(.crackers) }
            if progress.hasRocket, !last.hasRocket { add(.rocket); getsOn() }
            if last.packCount > 0, progress.packCount == 0, progress.coins > last.coins { loads += 1 }
        }
        last = progress
    }

    /// She has got somewhere, so nobody needs to help.
    private mutating func getsOn() {
        loads = 0
        helpers = []
        advice = []
    }

    private mutating func add(_ item: News) {
        news.removeAll { $0 == item }
        news.append(item)
        if news.count > 8 { news.removeFirst() }
    }

    // MARK: Words

    /// What they say as they step out of a door that has just been mended.
    public mutating func thanks(_ repair: Repair) -> Words {
        met.insert(.keeper(repair))
        told["\(News.mended(repair))", default: 0] += 1
        return Words(text: repair.lines.thanks, tone: "thanks")
    }

    /// The next thing they say to somebody who stops beside them.
    public mutating func words(from person: Townsperson, _ game: Game) -> Words {
        let progress = game.progress, promises = game.promises
        if let kept { for promise in Promise.allCases where promises.kept.contains(promise) && !kept.contains(promise) { add(.kept(promise)); getsOn() } }
        kept = promises.kept
        let visit = visits[person, default: 0]
        visits[person] = visit + 1
        let isNew = met.insert(person).inserted, lines = person.lines
        if progress.isFinished, said.insert(lines.ending).inserted { return Words(text: lines.ending, tone: "thanks") }
        if isNew, case .neighbour(let one) = person, one.repairs > 0 { return Words(text: lines.thanks, tone: "hello") }
        if let text = lesson(from: person, progress) { return Words(text: text, tone: "hello") }
        if let text = help(from: person, progress) { return Words(text: text, tone: "ask") }
        if let words = reaction(from: person) { return words }
        if visit % 2 == 1, progress.finds.contains(.finn), said.insert(TownAdvice.toFinn(person)).inserted { return Words(text: TownAdvice.toFinn(person), tone: "laugh") }
        if visit % 2 == 0, let text = aim(from: person, game) { return Words(text: text, tone: "ask") }
        // The four who never left introduce themselves when there is nothing more urgent.
        if case .neighbour(let one) = person, one.repairs == 0, said.insert(lines.thanks).inserted { return Words(text: lines.thanks, tone: "hello") }
        // Something of their own, in turn.
        let turn = chats[person, default: 0]
        chats[person] = turn + 1
        let chat = person.memories(of: promises) + lines.chat, text = chat[turn % chat.count]
        return Words(text: text, tone: ["hum", "wonder", "laugh"][visit % 3])
    }

    /// For somebody who keeps fainting, keeps running out of light, or brings home one load after another and finds nothing new.
    private mutating func help(from person: Townsperson, _ progress: Progress) -> String? {
        if faints >= 2 {
            faints = 0
            if let text = mention("fainting", TownAdvice.fainting(progress)) { return text }
        }
        if darkness >= 2 {
            darkness = 0
            if let text = mention("darkness", TownAdvice.darkness(progress)) { return text }
        }
        guard loads >= 3, !progress.isFinished, !helpers.contains(person), let text = TownAdvice.whenStuck(progress).first(where: { !advice.contains($0) }) else { return nil }
        helpers.insert(person)
        advice.insert(text)
        return text
    }

    /// Says something about a subject, unless it has been talked about often enough.
    private mutating func mention(_ subject: String, atMost: Int = 2, _ text: String) -> String? {
        guard told[subject, default: 0] < atMost, !said.contains(text) else { return nil }
        told[subject, default: 0] += 1
        said.insert(text)
        return text
    }

    private mutating func reaction(from person: Townsperson) -> Words? {
        for item in news.reversed() {
            // Nobody gossips about themselves.
            if case .mended(let repair) = item, person == .keeper(repair) { continue }
            if case .kept(let promise) = item, person == .keeper(promise.giver) { continue }
            for (speaker, text) in TownLines.about(item) where speaker.fits(person) {
                if let text = mention("\(item)", text) { return Words(text: text, tone: TownLines.tone(item)) }
            }
        }
        return nil
    }

    // MARK: Lessons

    /// What the four who never left teach, at the moment it matters. Each is said once, and those with a number in them once
    /// for each number.
    private mutating func lesson(from person: Townsperson, _ progress: Progress) -> String? {
        guard case .neighbour(let one) = person else { return nil }
        let gold = progress.gold + progress.pack[.gold, default: 0]
        let ore = progress.packCount - progress.pack[.gold, default: 0]
        let hasBegun = progress.packCount > 0 || progress.coins > 0 || gold > 0 || !progress.repairs.isEmpty || Tool.allCases.contains { progress.level($0) > 0 }
        let hasLift = progress.repairs.contains(.lift)
        var all: [String] = []
        switch one {
        case .shopkeeper:
            if !hasBegun { all.append("Bring me ore from below, and I'll give you coins. Coins buy everything on this table.") }
            if ore > 0 {
                all.append("Is that ore in your pack? Put it on my table, and I'll count out the coins.")
            } else if hasBegun, progress.level(.pickaxe) == 0, let price = progress.price(.pickaxe) {
                all.append(progress.coins >= price ? "You have \(progress.coins) coins! A better pickaxe is \(price). The mountain won't know what hit it."
                    : "\(price - progress.coins) more coins, and this pickaxe is yours. It's quicker, and it bites deeper.")
            }
            if hasBegun, !hasLift { all.append("A rope is \(Progress.ropePrice) coins. One tug from anywhere, and you're home, with all you carry.") }
            if progress.level(.pickaxe) > 0, progress.crackers == 0 { all.append("A boulder in your way? A blast cracker is \(Progress.crackerPrice) coins. One bang, and no more boulder.") }
            if progress.isRocketForSale { all.append("Kanade's people built a rocket you can wear! \(Progress.rocketPrice) coins. I've only singed one eyebrow.") }
            if gold > 0 { all.append("Gold? Put it away! I don't buy that. The houses need it more than I do.") }
            if progress.coins > 0 { all.append("Copper's worth \(progress.value(of: .copper)) coins, silver \(progress.value(of: .silver)). Go deeper, and it's gems, and I faint.") }
        case .oldMiner:
            if !hasBegun { all.append("That hatch is the way in. Dig wherever you like, and bring back what shines.") }
            if ore > 0 { all.append("That's a good load. Kiku at the shop pays for all of it. All but the gold.") }
            if hasBegun {
                all.append("A wall is a ladder, if you're quick. Jump at it, and jump again.")
                all.append("Some of them down there bite. Swing your pick, and while they see stars, walk on.")
                all.append("When your lamp gets low, turn round. Up here it fills itself, or so it seems.")
                all.append("Leave yourself a way back up. A deep straight hole is easy to get into.")
            }
        case .oilGirl:
            if hasLift {
                all.append("There's a stop halfway down each place, too! Go there once on foot, and the lift knows the way.")
            } else {
                let price = Repair.lift.gold
                if gold >= price { all.append("You've got \(gold) gold! The lift needs \(price)! It's this door! This one!") }
                else if gold > 0 { all.append("\(price) gold mends the lift. You have \(gold). I can wait. I'm very good at waiting. Is it now?") }
                all.insert("You have to climb home for now. But not for long! \(price) gold, and the lift will fetch you.", at: gold >= price ? 1 : 0)
            }
        case .whittler:
            if gold > 0, progress.repairs.isEmpty {
                let price = Repair.lanterns.gold
                all.append(gold >= price ? "That's enough gold for the lanterns. Go and stand by them. You'll see what it's for."
                    : "Gold! That's never for selling. It goes in the cracks. \(price - gold) more, and the lanterns will burn.")
            }
            if progress.repairs.count == 1 { all.append("Did you see? You mend one thing, and somebody comes home to it. That's all it takes.") }
            all.append("Coins are for you, and gold is for us. That's how the village was made, with gold in its cracks.")
        default: break
        }
        for text in all where !said.contains(text) { said.insert(text); return text }
        return nil
    }

    // MARK: What to aim for

    private mutating func aim(from person: Townsperson, _ game: Game) -> String? {
        let progress = game.progress
        let gold = progress.gold + progress.pack[.gold, default: 0], way = person.index
        func pick(_ texts: [String]) -> String { texts[way % texts.count] }
        // The street wants the same things as the goals on the screen.
        var open = Repair.allCases.filter(progress.isAvailable).sorted { $0.gold < $1.gold }
        for case .mend(let repair, _) in game.goals { open.removeAll { $0 == repair }; open.insert(repair, at: 0) }

        if let ready = open.first(where: { $0.gold <= gold }) {
            let text = pick(["You have enough gold for \(ready.spoken). Go and stand at the door.",
                             "What would you mend with \(ready.gold) gold? I'd choose \(ready.spoken).",
                             "I walked past \(ready.spoken) today. You could mend that now, you know."])
            if let text = mention("ready \(ready)", text) { return text }
        }
        if let tool = Tool.allCases.first(where: { progress.canMake($0) && progress.coins >= progress.price($0)! }), progress.level(tool) > 0 || tool != .pickaxe {
            let text = pick(["Your coins are burning a hole in your pocket. Kiku has \(tool.spoken) for you.",
                             "You could buy \(tool.spoken) by now. I'd do it before the next trip."])
            if let text = mention("buy \(tool) \(progress.level(tool))", text) { return text }
        }
        if progress.isLeafForSale, progress.coins >= Progress.leafPrice,
           let text = mention("leaf", atMost: 3, person == .keeper(.assayOffice) ? "Coins to spare? I beat gold into leaf. It mends a wall just as well as the lump does."
               : pick(["Kinji has gold leaf for \(Progress.leafPrice) coins. That's one more crack you needn't dig for.",
                       "So many coins, and gold still missing? Kinji sells it as leaf. Very thin, very serious."])) { return text }
        if let text = promised(by: person, game, pick) { return text }
        for case .tool(let tool, _) in game.goals {
            if let text = TownAdvice.why(tool, after: progress.level(tool)).flatMap({ mention("why \(tool) \(progress.level(tool))", $0) }) { return text }
        }
        if progress.toolLimit < Tool.pickaxe.prices.count, !Tool.allCases.contains(where: progress.canMake),
           let maker = [Repair.workshop, .forge, .toolmaker, .glassworks].first(where: progress.isAvailable),
           let text = mention("maker \(maker)", pick(["Kiku has nothing better for you yet. Mend \(maker.spoken), and better tools will come.",
                                                      "The best tools aren't made yet. They'll be made in \(maker.spoken), once it's mended."])) { return text }
        if let next = open.first(where: { $0.gold > gold }) {
            let missing = next.gold - gold
            let text = pick(["\(missing) more gold, and we could mend \(next.spoken).",
                             "I still miss \(next.spoken). \(missing) more gold would do it.",
                             "If you find gold, think of \(next.spoken). It needs \(missing) more."])
            if let text = mention("next \(next)", text) { return text }
        }
        if let text = whatIsHidden(progress, pick) { return text }
        if progress.repairs.count == Repair.allCases.count - 1, !progress.isFinished {
            return mention("shrine", atMost: 4, progress.reached.contains(.seam)
                ? pick(["Only the shrine is left. It takes \(Repair.shrine.gold) gold, and then I'll cry, so be warned.", "One more roof. The whole street is holding its breath."])
                : pick(["There's only the shrine now. Its light comes from below the last sea, they say.", "Go down as far as it goes, and then a little farther. The shrine is waiting for that."]))
        }
        return nil
    }

    /// Letters in her pack, and people who would like to ask her for something.
    private mutating func promised(by person: Townsperson, _ game: Game, _ pick: ([String]) -> String) -> String? {
        for letter in game.letters {
            let isHome = game.progress.repairs.contains(letter.recipient)
            if let text = mention("letter \(letter) \(isHome)", isHome
                ? pick(["That letter you've got is for \(letter.address). They're at home. Go on, knock!",
                        "Isn't that a letter for \(letter.address)? I'd run, if I were you. Or walk nicely."])
                : pick(["That letter's for \(letter.address), and nobody's home yet. Mend the door, and they'll come.",
                        "A letter for \(letter.address)? Somebody would have to come home to it first."])) { return text }
        }
        for promise in Promise.allCases where game.progress.repairs.contains(promise.giver) && person != .keeper(promise.giver) {
            guard !game.promises.made.contains(promise) else { continue }
            let text = switch promise {
            case .lanterns: pick(["Hotaru keeps looking down the little stair by the stream. You could ask what's there.",
                                  "Hotaru wants to ask you something, and is hopping from one foot to the other."])
            case .letters: pick(["Fumi has lost something, and won't say what. Stop by the stamp office, will you?",
                                 "Fumi's counted the letters four times today. I think there's something to ask you."])
            case .spring: pick(["Tamaki keeps listening at the drains. You could ask what for.",
                                "Tamaki says the bath used to fill by itself. Ask, before there's another bucket to carry."])
            case .tide: pick(["Tovo keeps measuring that little arch by the harbour, and then himself. Go and ask.",
                              "Tovo stands at the harbour and breathes along with the sea. There's a story in it. Ask."])
            case .kiln: pick(["Haru has been knocking on the hillside and listening. It might be nice to ask why.",
                              "There's a cold kiln inside the hill, and Haru is looking for somebody who has a good lamp."])
            case .bells: pick(["Jakuen keeps an ear to the pagoda's floor. You could ask what there is to hear.",
                               "Jakuen has a favour to ask, and is in no hurry at all to ask it. You'd better go."])
            case .kites: pick(["Fuku's been up on a rice barrel all morning, looking at the peak. You could ask what's up there.",
                               "Fuku has five balls of string, and nothing on the end of any of them. There's a story there. Ask."])
            case .garden: pick(["Midori has been humming at a wall since morning. You could ask who's behind it.",
                                "Midori wants a favour, and is watering the same pot for the third time to think how to ask."])
            }
            if let text = mention("asks \(promise)", text) { return text }
        }
        return nil
    }

    private mutating func whatIsHidden(_ progress: Progress, _ pick: ([String]) -> String) -> String? {
        if let next = Layer.allCases.dropFirst().first(where: { !progress.reached.contains(LiftStop($0)) }),
           next.rawValue == 1 || progress.level(.pickaxe) >= next.rawValue - 1 {
            if let text = mention("deeper \(next)", pick(["Below here it's \(next.spoken). Go and see, and more of us can come home.",
                                                          "Have you been as far as \(next.spoken)? Nobody has, not for years."])) { return text }
        }
        for layer in Layer.allCases where layer == .cedarRoots || progress.reached.contains(LiftStop(layer)) {
            if let ability = Ability.allCases.first(where: { $0.layer == layer && !progress.has($0) }),
               let text = mention("ability \(ability)", TownLines.hint(ability)) { return text }
            if let treasure = Treasure.allCases.first(where: { $0.layer == layer && $0 != .mendedCup && !progress.has($0) && !said.contains(TownAdvice.wish($0)) }),
               let text = mention("treasure \(treasure)", TownAdvice.wish(treasure)) { return text }
            if !progress.finds.contains(.elara(layer)),
               let text = mention("cat \(layer)", pick(["I heard purring from \(layer.spoken). Or I'm getting old.",
                                                        "Something small and grey went down to \(layer.spoken). It had whiskers."])) { return text }
        }
        if progress.hasRocket, !progress.has(.mendedCup), let text = mention("treasure cup", TownAdvice.wish(.mendedCup)) { return text }
        let stamps = Place.allCases.count { !progress.finds.contains(.stamp($0)) }
        if stamps > 0, progress.reached.contains(.fireAndIce) {
            return mention("stamps", pick(["\(stamps == 1 ? "One stamp is" : "\(stamps) stamps are") still lost down there. Look in the odd corners.",
                                           "Fumi says the post is still short of \(stamps == 1 ? "one stamp" : "\(stamps) stamps"). Look where nobody would."]))
        }
        return nil
    }
}

private extension Progress {
    /// True if they must have seen this ore before. A saved game does not say so itself.
    func knows(_ ore: Ore) -> Bool {
        switch ore {
        case .gold: gold > 0 || !repairs.isEmpty || pack[.gold, default: 0] > 0
        case .copper: coins > 0 || pack[.copper, default: 0] > 0 || Tool.allCases.contains { level($0) > 0 }
        case .silver: pack[.silver, default: 0] > 0 || level(.pickaxe) > 1
        case .amethyst: pack[.amethyst, default: 0] > 0 || reached.contains(.roseCity)
        case .opal: pack[.opal, default: 0] > 0 || reached.contains(.edgeOfTheSea)
        case .pearl: pack[.pearl, default: 0] > 0 || reached.contains(.seam)
        }
    }
}

extension Repair {
    /// The way people on the street say it.
    var spoken: String {
        switch self {
        case .lanterns: "the lanterns"
        case .workshop: "the workshop"
        case .lift: "the lift"
        case .teahouse: "the teahouse"
        case .bathhouse: "the bathhouse"
        case .forge: "the forge"
        case .stampOffice: "the stamp office"
        case .assayOffice: "the assay office"
        case .storehouse: "the storehouse"
        case .carpenter: "the carpenter's place"
        case .toolmaker: "the toolmaker's place"
        case .herbGarden: "the herb garden"
        case .observatory: "the observatory"
        case .glassworks: "the glassworks"
        case .pottery: "the pottery"
        case .windmill: "the windmill"
        case .fishMarket: "the fish market"
        case .boathouse: "the boathouse"
        case .pagoda: "the pagoda"
        case .festivalHall: "the festival hall"
        case .shrine: "the shrine"
        }
    }
}

extension Tool {
    var spoken: String {
        switch self {
        case .pickaxe: "a better pickaxe"
        case .lamp: "a brighter lamp"
        case .pack: "a bigger pack"
        case .boots: "springier boots"
        }
    }
}

extension Layer {
    var spoken: String {
        switch self {
        case .cedarRoots: "the Cedar Roots"
        case .fireAndIce: "Fire and Ice"
        case .roseCity: "the Rose City"
        case .redEarth: "the Red Earth"
        case .edgeOfTheSea: "the Edge of the Sea"
        }
    }
}

private extension Townsperson {
    /// What they like to come back to, once a promise is kept or their letter has come. Goes before their other talk.
    func memories(of promises: Promises) -> [String] {
        guard case .keeper(let repair) = self else { return [] }
        return Promise.allCases.filter { $0.giver == repair && promises.kept.contains($0) }.flatMap(\.after)
            + Letter.allCases.filter { $0.recipient == repair && promises.delivered.contains($0) }.map(TownLines.memory)
    }
}
