@testable import GameCore
import Testing
@testable import Puppets

private let shopkeeper = Townsperson.neighbour(.shopkeeper), oldMiner = Townsperson.neighbour(.oldMiner)
private let oilGirl = Townsperson.neighbour(.oilGirl), whittler = Townsperson.neighbour(.whittler)

struct TownTalkTests {
    private func newGame() -> Game { Game(world: World(width: 40, height: 6, fill: .clay)) }

    /// Everything that can happen, as news.
    private var allNews: [TownTalk.News] {
        var all: [TownTalk.News] = [.fainted, .lampOut, .packFull, .tooHard, .find(.finn), .lantern, .crackers, .rocket]
        all += Ore.allCases.map { .ore($0) } + Tool.allCases.map { .bought($0) } + Repair.allCases.map { .mended($0) }
        all += LiftStop.allCases.filter { $0 != .village }.map { .reached($0) } + Place.allCases.map { .find(.stamp($0)) }
        all += Promise.allCases.map { .kept($0) } + SidePlace.allCases.filter(\.isInStreet).map { .gate($0) } + Letter.allCases.map { .find(.letter($0)) } + Treasure.allCases.map { .find(.treasure($0)) }
        all += Keepsake.allCases.map { .find(.keepsake($0)) }
        return all + Ability.allCases.map { .find(.ability($0)) } + Layer.allCases.map { .find(.elara($0)) }
    }

    @Test func theFirstTripsAreExplainedAsTheyHappen() {
        var talk = TownTalk(), game = newGame()
        func says(_ person: Townsperson, _ words: String) {
            let text = talk.words(from: person, game).text
            #expect(text.contains(words), "\(person.name) says: \(text)")
        }
        talk.notice([], game.progress)
        says(oldMiner, "hatch is the way in")
        says(shopkeeper, "Bring me ore")
        says(oilGirl, "not for long! \(Repair.lift.gold) gold")

        // Home again with some copper and a first piece of gold.
        game.progress.pack = [.copper: 4, .gold: 1]
        talk.notice([.collected(.copper), .collected(.gold)], game.progress)
        says(shopkeeper, "Is that ore in your pack?")
        says(whittler, "never for selling")
        game.progress.unloadPack()
        talk.notice([], game.progress)
        says(shopkeeper, "20 more coins, and this pickaxe is yours")
        says(oilGirl, "You have 1.")

        game.progress.coins = 45
        game.progress.gold = 3
        says(shopkeeper, "You have 45 coins!")
        says(whittler, "enough gold for the lanterns")
        let hasLanterns = game.progress.make(.lanterns)
        #expect(hasLanterns)
        talk.notice([], game.progress)
        says(whittler, "somebody comes home to it")
        game.progress.gold = 4
        says(oilGirl, "It's this door!")
        let hasLift = game.progress.make(.lift)
        #expect(hasLift)
        talk.notice([], game.progress)
        says(oilGirl, "stop halfway")
        says(oilGirl, "It moved!")
        // Nobody says that the lift is broken once it runs.
        for _ in 0..<30 { for person in [shopkeeper, oldMiner, oilGirl, whittler] {
            let text = talk.words(from: person, game).text
            #expect(!text.contains("for now") && !text.contains("not for long"))
        } }
    }

    @Test func everyPieceOfNewsIsNoticedByThoseWhoWereAlwaysHere() {
        for item in allNews {
            let lines = TownLines.about(item)
            #expect(lines.contains { line in [shopkeeper, oldMiner, oilGirl, whittler].contains { line.0.fits($0) } }, "\(item)")
        }
    }

    @Test func newsIsToldTwiceAndThenItIsOld() {
        var talk = TownTalk()
        let game = newGame()
        talk.notice([], game.progress)
        talk.notice([.found(.stamp(.egypt))], game.progress)
        let egypt = "mountains, so they built"
        var told = 0
        for _ in 0..<12 { for person in Townsperson.allCases where talk.words(from: person, game).text.contains(egypt) { told += 1 } }
        #expect(told == 1)
    }

    @Test func nobodyGossipsAboutTheirOwnReturnAndNewcomersIntroduceThemselves() {
        var talk = TownTalk(), game = newGame()
        talk.notice([], game.progress)
        game.progress.repairs = [.forge]
        talk.notice([], game.progress)
        let first = talk.thanks(.forge).text, own = talk.words(from: .keeper(.forge), game).text, new = talk.words(from: .neighbour(.fiddler), game).text
        #expect(first == Repair.forge.lines.thanks && !own.contains("Tetsu") && new == Neighbour.fiddler.lines.thanks)
    }

    @Test func oldSavesDoNotAnnounceCopperAgain() {
        var talk = TownTalk(), game = newGame()
        game.progress.coins = 90
        game.progress.pack = [.copper: 2]
        talk.notice([.collected(.copper)], game.progress)
        #expect(talk.news.isEmpty)
        talk.notice([.collected(.silver)], game.progress)
        talk.notice([.collected(.silver)], game.progress)
        #expect(talk.news == [.ore(.silver)])
    }

    @Test func theStreetKnowsAboutPromises() {
        var talk = TownTalk(), game = newGame()
        game.progress.repairs = [.lanterns, .stampOffice, .teahouse]
        talk.notice([], game.progress)
        func hears(_ person: Townsperson, _ words: String) -> Bool { (0..<14).contains { _ in talk.words(from: person, game).text.contains(words) } }
        #expect(hears(shopkeeper, "Hotaru"))
        // Whoever has a letter to be collected is named, also while the house is still empty.
        game.progress.finds = [.letter(.teahouse), .letter(.forge)]
        #expect(hears(shopkeeper, "the teahouse") && hears(whittler, "the forge"))
        #expect(!hears(.keeper(.teahouse), "by the kettle"))
        game.promises.made = [.lanterns, .letters]
        game.promises.delivered = [.teahouse]
        #expect(hears(.keeper(.teahouse), "by the kettle"))
        talk.notice([.lit(Cell(0, 0), left: 0), .gateOpened(.lanternPath)], game.progress)
        #expect(hears(oldMiner, "leaned on them for years"))
        #expect(!hears(whittler, "path is lit"))
        game.promises.kept = [.lanterns]
        #expect(hears(whittler, "path is lit") && hears(.keeper(.lanterns), "say good night to them"))
        for letter in Letter.allCases { #expect(TownLines.memory(letter).count <= 100) }
        for text in Promise.allCases.flatMap(\.after) { #expect(text.count <= 100) }
    }

    @Test func theStreetSaysWhyThingsAreWorthWanting() {
        for tool in Tool.allCases {
            for level in tool.prices.indices { #expect(TownAdvice.why(tool, after: level).map { $0.count <= 100 } == true) }
            #expect(TownAdvice.why(tool, after: tool.prices.count) == nil)
        }
        for treasure in Treasure.allCases { #expect(TownAdvice.wish(treasure).count <= 100, "\(treasure)") }
        var talk = TownTalk(), game = newGame(), heard: Set<String> = []
        game.progress.repairs = [.lanterns, .lift]
        game.progress.coins = 5
        talk.notice([], game.progress)
        for _ in 0..<40 { for person in Townsperson.allCases { heard.insert(talk.words(from: person, game).text) } }
        #expect(heard.contains(TownAdvice.why(.pickaxe, after: 0)!))
        // Only treasures from places she has been to are talked about.
        #expect(heard.contains(TownAdvice.wish(.daruma)) && heard.contains(TownAdvice.wish(.foxMask)))
        #expect(!heard.contains(TownAdvice.wish(.sunstone)) && !heard.contains(TownAdvice.wish(.mendedCup)))
        // Once every tool is as good as the village can make it, they name the house that is missing.
        for tool in Tool.allCases { game.progress.coins = 100; game.progress.buy(tool) }
        talk.notice([], game.progress)
        for _ in 0..<12 { for person in Townsperson.allCases { heard.insert(talk.words(from: person, game).text) } }
        #expect(heard.contains { $0.contains("the workshop") && $0.contains("tools") })
    }

    @Test func kinjiSellsGoldLeafToWhoeverHasCoinsToSpare() {
        var talk = TownTalk(), game = newGame()
        game.progress.repairs = [.lanterns, .assayOffice]
        talk.notice([], game.progress)
        func hears(_ person: Townsperson) -> Bool { (0..<30).contains { _ in talk.words(from: person, game).text.contains(/(gold|into|as) leaf/) } }
        #expect(!hears(.keeper(.assayOffice)) && !hears(oldMiner))
        game.progress.coins = Progress.leafPrice
        #expect(hears(.keeper(.assayOffice)) && hears(oldMiner))
    }

    @Test func whoeverGetsStuckIsHelped() {
        var talk = TownTalk(), game = newGame()
        game.progress.repairs = [.lanterns]
        game.progress.coins = 1
        talk.notice([], game.progress)
        for _ in 0..<30 { for person in [shopkeeper, oldMiner, oilGirl, whittler] { _ = talk.words(from: person, game) } }
        func sell() {
            game.progress.pack = [.copper: 1]
            talk.notice([], game.progress)
            game.progress.unloadPack()
            talk.notice([], game.progress)
        }
        func isHelp(_ person: Townsperson) -> Bool {
            let text = talk.words(from: person, game).text
            return TownAdvice.whenStuck(game.progress).contains(text)
        }
        sell()
        sell()
        #expect(!isHelp(oldMiner))
        sell()
        #expect(isHelp(oldMiner) && isHelp(whittler) && !isHelp(oldMiner))
        talk.notice([.found(.ability(.umbrella))], game.progress)
        #expect(!isHelp(oilGirl))
        // Twice in the dark is a pattern, and once is bad luck.
        talk.notice([.lampOut], game.progress)
        #expect(talk.words(from: oldMiner, game).text != TownAdvice.darkness(game.progress))
        talk.notice([.lampOut], game.progress)
        #expect(talk.words(from: oldMiner, game).text == TownAdvice.darkness(game.progress))
        // Whatever has been done, there is always something to try, and it fits a bubble.
        for house in Repair.allCases {
            game.progress.repairs.insert(house)
            game.progress.gold = 50
            for stop in LiftStop.allCases.prefix(game.progress.repairs.count) { game.progress.reached.insert(stop) }
            for text in TownAdvice.whenStuck(game.progress) + [TownAdvice.fainting(game.progress), TownAdvice.darkness(game.progress)] { #expect(text.count <= 100, "\(text)") }
        }
    }

    @Test func everybodyGreetsFinnButNobodyGivesHimAway() {
        var talk = TownTalk(), game = newGame()
        let greetings = Set(Townsperson.allCases.map(TownAdvice.toFinn))
        #expect(greetings.count == Townsperson.allCases.count && greetings.allSatisfy { $0.count <= 100 })
        func listen() -> Set<String> { Set((0..<40).flatMap { _ in Townsperson.allCases.map { talk.words(from: $0, game).text } }) }
        game.progress.reached = Set(LiftStop.allCases)
        game.progress.repairs = Set(Repair.allCases.dropLast())
        game.progress.hasRocket = true
        for layer in Layer.allCases { game.progress.finds.insert(.elara(layer)) }
        talk.notice([], game.progress)
        let before = listen(), secret = Set(TownLines.about(.find(.finn)).map(\.1))
        #expect(before.isDisjoint(with: greetings) && before.isDisjoint(with: secret))
        #expect(!before.contains { $0.contains("Finn") || $0.lowercased().contains("obey") })
        game.progress.finds.insert(.finn)
        talk.notice([.found(.finn)], game.progress)
        #expect(greetings.isSubset(of: listen()))
    }

    /// Plays through the whole village and listens to everybody after each step.
    @Test func aWholeGameOfTalkIsShortAndHardlyRepeats() {
        var talk = TownTalk(), game = newGame(), heard: [String] = [], last: [Townsperson: String] = [:]
        talk.notice([], game.progress)
        let tones = ["hello", "hum", "wonder", "ask", "thanks", "laugh"]
        func listen(_ events: [Event]) {
            talk.notice(events, game.progress)
            for person in Townsperson.allCases where person.isHere(game.progress.repairs) {
                let words = talk.words(from: person, game)
                #expect(words.text.count <= 100 && words.text.count > 5, "\(words.text)")
                #expect(tones.contains(words.tone))
                #expect(last[person] != words.text, "\(person.name) repeats: \(words.text)")
                last[person] = words.text
                heard.append(words.text)
            }
        }
        for (k, repair) in Repair.allCases.enumerated() {
            let layer = repair.layer
            var events: [Event] = []
            if let layer, k % 4 == 0 {
                game.progress.reached.formUnion([LiftStop(layer), LiftStop(halfway: layer)])
                events += [.reached(LiftStop(layer)), .reached(LiftStop(halfway: layer)), .found(.elara(layer))]
                game.progress.finds.insert(.elara(layer))
            }
            if k == 20 { game.progress.reached.insert(.seam); events.append(.reached(.seam)) }
            for ore in Ore.allCases.prefix(2 + k / 4) { game.progress.pack[ore, default: 0] += 3; events.append(.collected(ore)) }
            if k < Place.allCases.count { game.progress.finds.insert(.stamp(Place.allCases[k])); events.append(.found(.stamp(Place.allCases[k]))) }
            if k > 3, k < 8 { let ability = Ability.allCases[k - 4]; game.progress.finds.insert(.ability(ability)); events.append(.found(.ability(ability))) }
            listen(events + [[.fainted], [.lampOut], [.packFull(Cell(0, 0))], [.tooHard(Cell(0, 0))]][k % 4])
            game.progress.unloadPack()
            game.progress.coins += 60 * (k + 1)
            listen([])
            for tool in Tool.allCases { game.progress.buy(tool) }
            listen([])
            game.progress.gold = max(game.progress.gold, repair.gold - 1)
            listen([])
            game.progress.gold += 2
            listen([])
            let isMended = game.progress.make(repair)
            #expect(isMended, "\(repair)")
            listen([])
        }
        #expect(game.progress.isFinished)
        listen([])
        #expect(Townsperson.allCases.filter { $0.isHere(game.progress.repairs) }.allSatisfy { heard.contains($0.lines.ending) })
        #expect(Set(heard).count > 220, "\(Set(heard).count) different lines in \(heard.count)")
        for item in allNews { for (_, text) in TownLines.about(item) { #expect(text.count <= 100, "\(text)") } }
        for ability in Ability.allCases { #expect(TownLines.hint(ability).count <= 100) }
    }
}
