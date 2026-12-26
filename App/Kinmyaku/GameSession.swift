import GameCore
import OSLog
import Puppets
import Scenery
import Story
import SwiftUI

/// What the HUD shows. Only changes when something in it does.
struct Status: Equatable {
    var health = 0, maxHealth = 0
    /// Whole percent, so the HUD is not redrawn on every step.
    var lampPercent = 0
    var pack: [Ore: Int] = [:]
    /// Copper weighs nothing once she has the gourd, so the load can be less than the count.
    var packCount = 0, packLoad = 0, packCapacity = 0
    var coins = 0, gold = 0
    var depth = 0
    var isAtSurface = true
    var liftDestinations: [LiftStop] = []
    /// Ropes to climb home on.
    var ropes = 0
    var crackers = 0
    var canBlowWhistle = false
    var canClimbRope = false, hasFreeRopes = false
    /// Coins that the pack would sell for.
    var packWorth = 0
    var canSendPack = false
    var charms: [Place] = []
    /// The grapple line has been found, so its button shows.
    var hasLine = false
    /// Which of the six pickaxes she carries.
    var pickaxe = 1
    /// Bubbles of air left, or nil when there is no need to count them.
    var bubbles: Int?

    static let mostBubbles = 8

    init(_ game: Game) {
        health = game.player.health
        maxHealth = game.progress.maxHealth
        lampPercent = Int((game.player.lampLeft / game.progress.lampSeconds * 100).rounded(.up))
        pack = game.progress.pack
        packWorth = pack.reduce(0) { $1.key == .gold ? $0 : $0 + game.progress.value(of: $1.key) * $1.value }
        ropes = game.progress.ropes
        crackers = game.isAtSurface ? 0 : game.progress.crackers
        canBlowWhistle = game.canBlowWhistle
        canClimbRope = game.canClimbRope
        hasFreeRopes = game.progress.assist.freeRopes
        packCount = game.progress.packCount
        packLoad = game.progress.packLoad
        packCapacity = game.progress.packCapacity
        coins = game.progress.coins
        gold = game.progress.gold
        depth = game.depth
        isAtSurface = game.isAtSurface
        liftDestinations = game.liftDestinations
        canSendPack = game.canSendPack
        charms = game.progress.charms
        hasLine = game.progress.has(.grapple)
        pickaxe = game.progress.level(.pickaxe) + 1
        if game.isUnderWater, !game.breathesFreely { bubbles = max(0, Int((game.player.breathShare * Double(Self.mostBubbles)).rounded(.up))) }
    }
}

struct SpeechPlace: Equatable {
    var point = CGPoint.zero, feet = CGPoint.zero
    var ground: CGFloat = 0

    func isNear(_ other: SpeechPlace) -> Bool {
        [(point.x, other.point.x), (point.y, other.point.y), (feet.x, other.feet.x), (feet.y, other.feet.y), (ground, other.ground)].allSatisfy { abs($0 - $1) < 0.25 }
    }
}

/// A small voice that calls from out of sight.
struct SmallCall: Equatable {
    /// So that each call is a new one.
    var number = 0
    var nearness = 0.0
    var place = Vec2(0, 0)
    /// Where it comes from in the picture, in points. It can be far outside.
    var point = CGPoint.zero
    /// True once he is with her, and his words belong beside his head.
    var isFinn = false
}

struct Speech: Equatable {
    let text: String
    /// Just above whoever speaks, in tiles.
    let place: SIMD2<Float>
    let isNote: Bool
    let end: Double
}

/// Joins the rules to the screen, sound and saved game.
@MainActor @Observable
final class GameSession {
    enum Screen: Equatable {
        case title, play, village, lift, riding
        case pack, pause, map, stamps, achievements, settings, help, assist, slots, goTo
        /// A scene plays by itself.
        case story
        case message
    }

    private static let settingsKey = "settings"
    private static let liftBell = 1.03
    /// The screen goes dark for this long on the way to the Seam and back.
    private static let blink = 0.4
    /// When the village can be heard in the sound of the rope home.
    private static let ropeBell = 0.95

    private(set) var screen = Screen.play
    private(set) var status: Status
    private(set) var toast: String?
    /// What was just picked up, over her head.
    private(set) var pickups = PickupLog()
    /// What she can do where she stands in the street.
    private(set) var offers: [DoorOffer] = []
    /// The names of the buildings while she is in the street, and where the column 0 of the street is on the screen.
    private(set) var streetSigns: [StreetSign] = []
    private(set) var streetPlace = CGPoint.zero
    /// Where somebody new should go next in the street, and the place over it on the screen, which can be far outside.
    private(set) var signpost: Signpost?
    private(set) var signPlace = CGPoint.zero
    /// Just above her head on the screen, kept up to date while something is shown there.
    private(set) var headPlace = CGPoint.zero
    /// How to do something, while it is useful. Play goes on.
    private(set) var lesson: Lesson?
    /// Cards for things found, shown one at a time.
    private(set) var finds: [Find] = []
    /// The achievement whose notice is up.
    private(set) var achievement: Achievement?
    var layout = ScreenLayout(size: .zero)
    /// The fingers on the screen, for drawing the stick and buttons.
    var touch = TouchControls()
    var villageTab = VillageTab.shop
    var settings = ScreenSettings() { didSet { settingsChanged(); hearSettings(oldValue) } }
    /// What she is played with. The buttons for the thumbs go away while a controller or a keyboard is used.
    private(set) var hands = Pads.usual
    private(set) var signs = Pads.signs(for: Pads.usual)
    /// What a villager says, or a note on the door of a broken building.
    private(set) var speech: Speech?
    /// What was last called by somebody who cannot be seen, until it has faded.
    private(set) var call: SmallCall?
    @ObservationIgnored private var voice = Voice()
    @ObservationIgnored private var pointing = Pointing()
    @ObservationIgnored private var callEnd = 0.0
    @ObservationIgnored private var calls = 0
    /// Where the words of the moment belong, and where she stands, on the screen.
    private(set) var speechPlace = SpeechPlace()
    /// Made when the map opens, and kept up to date on a half-open Duo.
    private(set) var map = MapState()

    @ObservationIgnored private(set) var game: Game
    @ObservationIgnored private(set) var clock = 0.0
    /// When to look at the real clock again.
    @ObservationIgnored private var nextSky = 0.0
    @ObservationIgnored private(set) var cuts = FreshCuts()
    @ObservationIgnored private(set) var scenery: Scenery
    @ObservationIgnored private(set) var cast = Cast()
    /// What happened since the last drawn frame, for the cast.
    @ObservationIgnored private var recent: [Event] = []
    @ObservationIgnored private var previous: Player
    @ObservationIgnored private let keeper: SaveKeeper?
    /// When to save next while she plays.
    @ObservationIgnored private var nextSave = 0.0
    @ObservationIgnored private var hasToldOfFailure = false
    /// Which scene is being told, for whoever leaves in the middle of it.
    @ObservationIgnored private let sceneKey: String?
    @ObservationIgnored private let sound: SoundPlayer?
    @ObservationIgnored private var sounds = SoundTable()
    @ObservationIgnored private var scene = SceneSounds()
    @ObservationIgnored private var sceneAge = 0.0
    @ObservationIgnored private var heardStrokes: [Townsperson: Int] = [:]
    @ObservationIgnored private var toastEnd = 0.0
    @ObservationIgnored private var lessons: Lessons
    /// Each saved game remembers what has been learned in it. A game that is never saved remembers nothing.
    @ObservationIgnored private let lessonsKey: String?
    @ObservationIgnored private let firstsKey: String?
    @ObservationIgnored private var firsts: Firsts
    /// Whether she was under the street at the last look, to hear the hatch.
    @ObservationIgnored private var wasBelow = false
    @ObservationIgnored private var doors: [Scenery.Door] = []
    /// Whoever spoke last. They speak again once the miner has walked away and come back.
    @ObservationIgnored private var spokeAt: Townsperson?
    /// The broken house whose note was read last.
    @ObservationIgnored private var readAt: Repair?
    @ObservationIgnored private var stoodStill = 0.0
    /// What they still have to say.
    @ObservationIgnored private var unsaid: [TownTalk.Words] = []
    @ObservationIgnored private var reminds = false
    /// The wall painting that she looks at, and the line that shows.
    @ObservationIgnored private var painting: (place: Vec2, line: Int)?
    /// Chooses what people say. A fresh one belongs to each saved game.
    @ObservationIgnored private var talk = TownTalk()
    @ObservationIgnored private var newNeighbour: Repair?
    @ObservationIgnored private var findEnd = 0.0
    /// Earned, and not told yet.
    @ObservationIgnored private var untold: [Achievement] = []
    @ObservationIgnored private var achievementEnd = 0.0
    @ObservationIgnored private var noticeStart = 0.0
    @ObservationIgnored private var mapAge = 0.0
    /// When to look for a hint again, and when to give one. Nil outside the rooms that have any.
    @ObservationIgnored private var nextLook = 0.0
    @ObservationIgnored private var hintTime: Double?
    /// Where closing the map, the stamps, the achievements or the settings leads.
    @ObservationIgnored private var behind = Screen.play
    @ObservationIgnored private let defaults: UserDefaults?
    @ObservationIgnored private var haptics = Haptics()
    @ObservationIgnored private var blowing: Set<Cell> = []
    @ObservationIgnored private var wasShort = false
    @ObservationIgnored private var soundWait = 0.0
    @ObservationIgnored let sheets: [SceneName: PartSheet]
    @ObservationIgnored private(set) var story: StoryPlayer?
    /// A short move of the eye while play goes on.
    @ObservationIgnored private(set) var moment: StoryMoment?
    /// Finn's room opens as soon as Elara has been welcomed.
    @ObservationIgnored private var opensNursery = false
    /// True from the first dark until the scene is over.
    @ObservationIgnored private var isStoryNear = false
    @ObservationIgnored private var storySets: Set<SceneName> = []
    /// The last picture of a scene stays while it grows dark before the next one.
    @ObservationIgnored private var leaving: StoryPlayer?
    @ObservationIgnored private var storyMusic: [String: Float] = [:]
    @ObservationIgnored private var storyFade: Float = 1
    /// The game view sets this when everything it was asked to load is there.
    @ObservationIgnored var arePicturesReady = false
    /// The row where the lift is about to stop.
    @ObservationIgnored private var liftGoal: Float?
    /// The row where she may suddenly be next, so that everything there can be loaded before.
    var nextRow: Float? { liftGoal ?? (isAskingToGoHome ? 0 : nil) ?? doorRow ?? story?.nextRow }
    /// Behind the doorway that she stands at.
    private var doorRow: Float? {
        for offer in offers {
            guard case .enter(let doorway) = offer.act else { continue }
            return row(behind: doorway)
        }
        return nil
    }
    private func row(behind doorway: Doorway) -> Float {
        switch doorway {
        case .into(let place): Float(place.doorways[0].y)
        case .home(let place): Float(place.home.y)
        }
    }
    /// One more knock and she wakes up in the village, so that is kept ready.
    var isNearlyOut: Bool { game.player.health <= 1 && !game.isAtSurface }
    private(set) var canSkipStory = false
    /// The scene has reached its last picture and stays there until she goes on.
    private(set) var isStoryWaiting = false
    /// Paper laid over the picture, 0 to 1.
    private(set) var storyVeil: Float = 0
    /// Words over the picture, and how clearly they show.
    private(set) var storyCard: StoryCard?
    private(set) var storyCardStrength: Float = 0
    /// Where the words of the message go, in the play area.
    private(set) var storyMessage: CGRect?
    @ObservationIgnored private let log = Logger(subsystem: "com.reaperhulk.kinmyaku", category: "session")

    init(store: SaveStore?, seed: UInt64 = .random(in: 1 ... .max), sound: SoundPlayer?, opensWithTitle: Bool = false, defaults: UserDefaults? = nil, slot: Int = 1,
         game started: Game? = nil) {
        let saved = store?.load()
        let game = saved ?? started ?? Game(world: World(seed: seed))
        lessonsKey = store == nil ? nil : Self.lessonsKey(slot: slot)
        lessons = lessonsKey.flatMap { defaults?.data(forKey: $0) }.flatMap { try? JSONDecoder().decode(Lessons.self, from: $0) } ?? Lessons(for: game)
        firstsKey = store == nil ? nil : Self.firstsKey(slot: slot)
        // A game from before this was counted has had its first pieces already.
        firsts = firstsKey.flatMap { defaults?.data(forKey: $0) }.flatMap { try? JSONDecoder().decode(Firsts.self, from: $0) } ?? Firsts(ores: saved == nil ? [] : Set(Ore.allCases))
        hasGame = saved != nil
        self.defaults = defaults
        self.game = game
        keeper = store.map(SaveKeeper.init)
        sceneKey = store == nil ? nil : Self.sceneKey(slot: slot)
        self.sound = sound
        previous = game.player
        status = Status(game)
        sheets = Dictionary(uniqueKeysWithValues: SceneName.allCases.map { ($0, PartPages.sheet($0)) })
        var scenery = Scenery(game.world, sheets: sheets, digging: PartPages.digging(), skies: PartPages.skies())
        scenery.show(Self.skyNow, atOnce: true)
        self.scenery = scenery
        if opensWithTitle { screen = .title }
        if let data = defaults?.data(forKey: Self.settingsKey), let saved = try? JSONDecoder().decode(ScreenSettings.self, from: data) { settings = saved }
        settingsChanged()
        #if DEBUG
        // To look at them at once: `-lesson climb` and `-page settings`.
        lesson = UserDefaults.standard.string(forKey: "lesson").flatMap(Lesson.init)
        let pages: [String: Screen] = ["village": .village, "pack": .pack, "lift": .lift, "pause": .pause, "map": .map, "stamps": .stamps, "achievements": .achievements, "settings": .settings, "help": .help, "assist": .assist, "slots": .slots, "goTo": .goTo]
        if let page = UserDefaults.standard.string(forKey: "page").flatMap({ pages[$0] }) {
            screen = page
            updateMap()
        }
        #endif
    }

    /// The village has the hour and the season of the real clock. In debug builds `-sky snow` shows one of the nine skies.
    private static var skyNow: SkyState {
        #if DEBUG
        if let name = UserDefaults.standard.string(forKey: "sky").flatMap(SkyName.init) { return SkyState(name) }
        #endif
        #if DEBUG || MEASURE
        if let sky = Soak.current?.sky { return SkyState(sky) }
        #endif
        return SkyState(at: .now)
    }

    /// The game people play. In debug builds `-seed 7` starts a fresh mountain that is never saved.
    static func standard() -> GameSession {
        #if DEBUG || MEASURE
        // Neither may touch a saved game.
        if Soak.minutes > 0 { return Soak.session() }
        if let leaving = Leaving.session() { return leaving }
        if Measurement.isAsked { return GameSession(store: nil, seed: 7, sound: SoundPlayer(), opensWithTitle: true) }
        if let text = UserDefaults.standard.string(forKey: "seed"), let seed = UInt64(text) {
            return GameSession(store: nil, sound: SoundPlayer(), defaults: .standard, game: Rehearsal.game(Game(world: World(seed: seed))))
        }
        #endif
        return session(slot: slots.current, sound: SoundPlayer())
    }

    /// On a Mac all apps share the folder, so the game has one of its own in it.
    static let slots = SaveSlots(folder: Pads.isMac ? .applicationSupportDirectory.appending(path: "Kinmyaku", directoryHint: .isDirectory) : .applicationSupportDirectory, defaults: .standard)

    /// The game in one of the slots, at the title.
    static func session(slot: Int, sound: SoundPlayer?, in slots: SaveSlots = slots) -> GameSession {
        GameSession(store: slots.store(slot), sound: sound, opensWithTitle: true, defaults: slots.defaults, slot: slot)
    }

    nonisolated static func lessonsKey(slot: Int) -> String { "lessons \(slot)" }
    nonisolated static func firstsKey(slot: Int) -> String { "firsts \(slot)" }
    nonisolated static func sceneKey(slot: Int) -> String { "scene \(slot)" }

    /// What has a sound of its own only once in a saved game, or only when it beats what came before.
    struct Firsts: Codable, Equatable {
        var ores: Set<Ore> = []
        var bestSale = 0

        /// True for the first piece of an ore.
        mutating func take(_ ore: Ore) -> Bool { ores.insert(ore).inserted }

        /// True for more than any sale before, but not for the very first.
        mutating func sell(for coins: Int) -> Bool {
            defer { bestSale = max(bestSale, coins) }
            return bestSale > 0 && coins > bestSale
        }
    }

    /// Set by the window. Puts away this game and opens another, which gets the same sound.
    @ObservationIgnored var changeSession: ((GameSession) -> Void)?

    /// Goes to the game in a slot. This one has to be saved or erased before.
    func change(to slot: Int, plays: Bool) {
        Self.slots.current = slot
        let new = Self.session(slot: slot, sound: sound)
        changeSession?(new)
        if plays { new.start() }
    }

    func play(slot: Int) {
        // On the title nothing has happened since the last save.
        if !isAtTitle { save() }
        change(to: slot, plays: true)
    }

    func erase(slot: Int, plays: Bool) {
        // Nothing that is still being written may land after it.
        finishSaving()
        Self.slots.erase(slot)
        // What was in it must not come back when this game is saved.
        if plays || slot == Self.slots.current { change(to: slot, plays: plays) }
    }

    /// Begins somewhere else in the game, to try that part out. It has a saved game of its own, which starts anew each time,
    /// and the one being played stays the one that the title goes back to.
    func go(to warp: Warp, in slots: SaveSlots = slots) {
        guard SaveSlots.areShown, let game = warp.game() else { return }
        if !isAtTitle { save() }
        slots.erase(SaveSlots.test)
        guard (try? slots.store(SaveSlots.test).save(game)) != nil else { return }
        let new = Self.session(slot: SaveSlots.test, sound: sound, in: slots)
        changeSession?(new)
        new.start()
    }

    /// There is a mountain to go back to, so the title says so.
    let hasGame: Bool

    // MARK: Steps

    /// True while the question about going home is open.
    var isAskingToGoHome = false
    /// True while the card that tells of the assist page is up.
    private(set) var isOfferingAssist = false
    /// A question lies over the game.
    var isAsking: Bool { isAskingToGoHome || isOfferingAssist }
    var isPaused: Bool { screen != .play || isAsking }
    /// Seconds of the game that pass in one second.
    var speed: Double { game.progress.assist.pace.speed }
    /// How often the world is drawn in a second. Behind a menu nothing moves fast, and behind a whole page it cannot be seen.
    /// The pages themselves have a pace of their own.
    var framesNeeded: Int {
        switch screen {
        case .play: isAsking ? 60 : 120
        case .story, .riding, .message: 120
        case .pause, .settings, .help, .slots, .goTo, .lift: 60
        case .title: 30
        case .village, .pack, .map, .stamps, .achievements, .assist: layout.arrangement == .full ? 30 : 60
        }
    }

    @ObservationIgnored private var isAway = false

    func step(_ input: Input) {
        guard !isPaused, !isAway else { return }
        let wasAtSurface = game.isAtSurface, gold = game.progress.gold
        previous = game.player
        let events = game.advance(input)
        #if DEBUG || MEASURE
        Meters.lap("rules")
        defer { if !events.isEmpty { Meters.lap("events") } }
        #endif
        // One thing to read at a time. A prompt waits for the words of somebody, a line or a card, and only danger does not.
        let isBusy = speech != nil || toast != nil || !finds.isEmpty || moment != nil
        lessons.update(Game.step, game, input, events, isHidden: isBusy)
        show(isBusy && lessons.current != .swing ? nil : lessons.current)
        if game.progress.gold > gold, wasAtSurface || game.isAtSurface { say("\((game.progress.gold - gold).formatted()) gold for the village") }
        let isDigging = game.digTarget(input) != nil
        sounds.hasWick = game.progress.has(.everlastingWick)
        for event in events { handle(event, isDigging: isDigging, isSilent: GearSounds.isDrowned(event, in: events, game)) }
        for name in gearSounds.cues(game, input, events) { sound?.play(name, varied: !GearSounds.hasTune(name)) }
        if game.isAtSurface, !wasAtSurface {
            keep()
            showFamily()
        }
    }

    private var gearSounds = GearSounds()
    private var finnSounds = FinnSounds()

    private func show(_ new: Lesson?) {
        #if DEBUG
        if UserDefaults.standard.string(forKey: "lesson") != nil { return }
        #endif
        if new != lesson { lesson = new }
    }

    /// Runs once a frame, whether or not the game is paused.
    func frame(elapsed: Double) {
        clock += elapsed
        let player = game.player
        scenery.update(game.world, player: SIMD2(player.position), speed: Float(player.velocity.x), elapsed: Float(elapsed), repairs: game.progress.repairs)
        // A scene keeps the sky that it began with, and it ends in the game's own.
        if clock > nextSky, !isStoryNear {
            nextSky = clock + 30
            scenery.show(Self.skyNow)
        }
        if let toast, !toast.isEmpty, game.time > toastEnd { self.toast = nil }
        if !finds.isEmpty, clock > findEnd {
            if case .treasure = finds.removeFirst() { sound?.play("treasure_shelved") }
            findEnd = clock + Self.findTime
            hearFind()
        }
        if moment != nil {
            moment!.update(elapsed)
            if moment!.isFinished { moment = nil }
        }
        if !pickups.pickups.isEmpty {
            var log = pickups
            log.expire(at: clock)
            if log != pickups { pickups = log }
        }
        lookAtDoors()
        nameBuildings()
        listenForVoice(elapsed)
        showAchievements()
        giveHint()
        offerAssist()
        if opensNursery, moment == nil, screen == .play {
            opensNursery = false
            tell(.nursery, cut: false)
        }
        updateStory(elapsed)
        keepSafe()
        let new = Status(game)
        #if MEASURE
        if new != status { Soak.current?.changed(from: status, to: new) }
        #endif
        if new != status { status = new }
        mapAge += elapsed
        if layout.arrangement != .full, !isPaused, mapAge > 0.25 { updateMap() }
        updateSound(elapsed)
    }

    private static let findTime = 3.2

    /// One thing to read at a time: while something is taught, and until somebody new has found the way down, the street stays quiet.
    private func nameBuildings() {
        let isShown = screen == .play && !isStoryNear && moment == nil && lesson == nil && game.isAtSurface && game.signpost != .hatch
        let new = isShown ? StreetSign.all(game) { scenery.door(of: $0).map(Double.init) } : []
        if new != streetSigns { streetSigns = new }
    }

    /// Doors that she runs past stay shut, or a button would flash up at every house.
    private func lookAtDoors() {
        let player = game.player
        var here: [Scenery.Door] = []
        if screen == .play, !isStoryNear, game.isAtSurface { here = scenery.doors(at: Float(player.position.x)) }
        if abs(player.velocity.x) > Self.slowWalk, !here.contains(where: doors.contains) { here = [] }
        doors = here
        // Somebody who is learning to walk needs no doors yet.
        var new = lesson == .walk || lesson == .jump ? [] : here.flatMap { DoorOffer.all(at: $0, game) }
        // A house that is still far off keeps quiet beside something that can be done.
        if new.contains(where: { !$0.isWaiting }) { new.removeAll(where: \.isWaiting) }
        // Before the first gold, broken houses are only something to look at. Beside a prompt there is room for what can be done now.
        if game.progress.gold == 0, game.progress.repairs.isEmpty { new.removeAll { $0.standing != nil } }
        if lesson != nil { new.removeAll { !$0.isOpen } }
        if screen == .play, !isStoryNear, abs(player.velocity.x) <= Self.slowWalk, let doorway = game.doorway { new.append(.way(doorway, game)) }
        if new != offers { offers = new }
        var sign = screen == .play && !isStoryNear && lesson != .walk && lesson != .jump ? game.signpost : nil
        // Once she is there, the button at the door or the prompt says the rest.
        let isThere = switch sign {
        case .sell, .tools: offers.contains { $0.act == .shop }
        case .lift: offers.contains { $0.act == .mend(.lift) }
        case .hatch: abs(Signpost.hatch.column - player.position.x) < 1.2
        case nil: false
        }
        if isThere { sign = nil }
        if sign != signpost { signpost = sign }
    }
    private static let slowWalk = 2.5

    /// One at a time, and only once nothing else has something to say.
    private func showAchievements() {
        // One prompt may follow another after a moment, and a notice should not flash up between them.
        if lesson != nil { noticeStart = clock + 1 }
        if let shown = achievement {
            // A prompt may warn of danger, so it goes first. A notice that nobody had time to read comes back later.
            if lesson != nil, achievementEnd - clock > Self.findTime / 2 { untold.insert(shown, at: 0) }
            if lesson != nil || clock > achievementEnd { achievement = nil }
        } else if !untold.isEmpty, !isPaused, finds.isEmpty, moment == nil, toast == nil, clock > noticeStart {
            let earned = untold.removeFirst()
            achievement = earned
            achievementEnd = clock + Self.findTime
            play(SoundTable.earned(earned))
        }
    }

    /// A line about the hidden room she is in, once she has had time to look round, and again now and then.
    private func giveHint() {
        guard clock > nextLook else { return }
        nextLook = clock + 0.5
        guard !isPaused, !isStoryNear else { return }
        guard let hint = game.roomHint else { return hintTime = nil }
        let time = hintTime ?? clock + Self.hintPatience
        hintTime = time
        guard clock > time, toast == nil, lesson == nil, finds.isEmpty else { return }
        say(for: 7, hint)
        hintTime = clock + Self.hintRest
    }
    private static let hintPatience = 8.0, hintRest = 45.0

    /// Only at home, after everything else has been said, and never twice in a saved game.
    private func offerAssist() {
        guard game.shouldOfferAssist, !isPaused, !isStoryNear, toast == nil, finds.isEmpty, moment == nil else { return }
        game.didOfferAssist()
        sound?.play("menu_open")
        isOfferingAssist = true
    }

    private func updateMap() {
        mapAge = 0
        let new = MapState(world: game.world, progress: game.progress, player: game.player.position)
        if new != map { map = new }
    }

    /// Moves everyone to where they are in the frame about to be drawn.
    /// - Parameter reach: how many tiles can be seen from the player to each side and up or down.
    /// - Parameter seen: the columns that are on the screen.
    func pose(at feet: SIMD2<Float>, input: Input, elapsed: Double, reach: SIMD2<Float>, seen: ClosedRange<Double>) {
        let position = Vec2(Double(feet.x), Double(feet.y)), reach = Vec2(Double(reach.x), Double(reach.y))
        cast.update(elapsed * speed, game, position: position, input: isPaused ? Input() : input, events: recent, reach: reach, seen: seen,
                    points: pointing.target.map { Vec2(Double($0.x) + 0.5, Double($0.y) + 0.5) })
        listenToFinn(elapsed)
        let finn = finnSounds.cues(rides: cast.miner.carriesFinn, isUp: cast.finnsMouth != nil, hides: cast.miner.finnHides, sleeps: cast.miner.finnSleeps, recent)
        for name in finn { sound?.play(name, varied: true) }
        talk.notice(recent, game.progress)
        recent.removeAll(keepingCapacity: true)
        listen(at: position, elapsed)
        hearScene(at: feet, elapsed)
        for foot in cast.footfalls {
            scenery.footfall(at: SIMD2<Float>(foot))
            sound?.play(sounds.footstep(on: groundName(under: foot)).name, varied: true)
        }
    }

    /// The things around her, a few times a second, and the villagers at their work. Everything is silent in menus and scenes.
    private func hearScene(at feet: SIMD2<Float>, _ elapsed: Double) {
        guard let sound else { return }
        guard screen == .play, !isPaused, !isStoryNear else {
            _ = scenery.takeSkyCues()
            sound.setScene([:])
            return
        }
        for villager in cast.villagers.visible {
            let strokes = villager.strokes
            defer { heardStrokes[villager.person] = strokes }
            guard let heard = heardStrokes[villager.person], strokes > heard else { continue }
            let away = Float(villager.position.x) - feet.x, volume = 1 - hypot(away, feet.y) / 6
            guard volume > 0 else { continue }
            sound.play("work_\(villager.person.id)_\(1 + strokes % 2)".lowercased(), varied: true, volume: volume, side: away / 9)
        }
        sceneAge += elapsed
        guard sceneAge > 0.2 else { return }
        let listener = feet - SIMD2(0, 0.5), cell = Cell(Int(feet.x.rounded(.down)), Int((feet.y - 0.5).rounded(.down)))
        let cues = scene.update(scenery.things(game, View(camera: listener, reach: SIMD2(9, 9))), listener: listener, isMoving: abs(game.player.velocity.x) > 1,
                                gate: scenery.gate(at: feet), room: game.world.room(at: cell.x, cell.y)?.name,
                                sky: game.isAtSurface ? scenery.skyState : nil, elapsed: Float(sceneAge))
        sceneAge = 0
        // Under water everything else is far away.
        let share: Float = game.isUnderWater ? 0.5 : 1
        sound.setScene(scene.volumes.mapValues { $0 * share })
        for cue in cues + scenery.takeSkyCues() { sound.play(cue.name, varied: true, volume: cue.volume * share, side: cue.side) }
    }

    /// Villagers speak to someone who stops beside them, and a broken building shows the note on its door.
    private func listen(at position: Vec2, _ elapsed: Double) {
        guard game.isAtSurface, screen == .play else {
            lookAtPainting()
            return
        }
        stoodStill = abs(game.player.velocity.x) < 0.1 ? stoodStill + elapsed : 0
        let x = position.x
        if let speech, clock > speech.end || abs(Double(speech.place.x) - x) > 2.5 { self.speech = nil }
        if let person = spokeAt, speech == nil, let line = unsaid.first {
            // Whoever walks away in the middle hears the rest as soon as they come back.
            guard let villager = cast.villagers.visible.first(where: { $0.person == person }), abs(villager.position.x - x) < 2.5 else { return }
            unsaid.removeFirst()
            say(line, by: villager)
            return
        }
        // Nobody talks over a prompt, or in the moment between two of them.
        guard lesson == nil, clock > noticeStart else { return }
        if let repair = newNeighbour, let villager = cast.villagers.villagers.first(where: { $0.person == .keeper(repair) }), villager.opacity == 1 {
            newNeighbour = nil
            say(talk.thanks(repair), by: villager)
        } else if let villager = cast.villagers.neighbour(of: position) {
            guard speech == nil, spokeAt != villager.person, stoodStill > 0.35 else { return }
            // Promises come first, and reminders of them take turns with everything else.
            if case .keeper(let repair) = villager.person {
                reminds.toggle()
                if let promise = game.talk(to: repair, isNews: !reminds) { return hear(promise, from: villager) }
            }
            say(talk.words(from: villager.person, game), by: villager)
        } else if let door = scenery.building(at: Float(x), among: Repair.allCases.filter { !game.progress.repairs.contains($0) }) {
            guard speech == nil, readAt != door.repair, stoodStill > 0.35, lesson == nil, layout.playArea.height >= 500, offers.contains(where: { $0.act == .mend(door.repair) }) else { return }
            readAt = door.repair
            speech = Speech(text: door.repair.lines.note, place: SIMD2(door.top.x, max(door.top.y, -2.2)), isNote: true, end: clock + 6)
        } else if speech == nil {
            (spokeAt, readAt) = (nil, nil)
        }
    }

    /// Riding along, he points at whatever is still shut, and says so beside his own head.
    private func listenToFinn(_ elapsed: Double) {
        let mouth = cast.finnsMouth
        if call?.isFinn == true { if let mouth { call?.place = Vec2(mouth.x, mouth.y - 0.45) } else { call = nil } }
        guard screen == .play, !isPaused, !isStoryNear, moment == nil else { return }
        guard pointing.update(elapsed, game, canSpeak: mouth != nil && call == nil && finds.isEmpty), let mouth else { return }
        calls += 1
        call = SmallCall(number: calls, nearness: 0.5, place: Vec2(mouth.x, mouth.y - 0.45), point: headPlace, isFinn: true)
        callEnd = clock + 2.6
        // The same block that knocked behind the wall, close to her ear now.
        sound?.play("finn_calls", varied: true, volume: 0.5)
    }

    /// Nothing is said about who it is, and it stays silent while anything else asks for her eyes.
    private func listenForVoice(_ elapsed: Double) {
        if call != nil, clock > callEnd { call = nil }
        guard screen == .play, !isPaused, !isStoryNear, moment == nil, finds.isEmpty, toast == nil, lesson == nil, call == nil else { return }
        guard let new = voice.update(elapsed, game) else { return }
        calls += 1
        call = SmallCall(number: calls, nearness: new.nearness, place: new.place, point: CGPoint(x: new.place.x < game.player.position.x ? -1000 : 10_000, y: layout.playArea.midY))
        callEnd = clock + 2.6
        sound?.play("finn_calls", varied: true, volume: Float(0.35 + 0.65 * new.nearness))
    }

    /// Somebody asks for something, reads a letter aloud or says thanks, one bubble after another.
    private func hear(_ talk: Talk, from villager: Villager) {
        let tone = switch talk.mood {
        case .asks: "ask"
        case .waits: "hum"
        case .reads: "wonder"
        case .thanks: "thanks"
        }
        unsaid = talk.lines.dropFirst().map { TownTalk.Words(text: $0, tone: tone) }
        say(TownTalk.Words(text: talk.lines[0], tone: tone), by: villager)
        switch talk.mood {
        case .asks: sound?.play("promise_made")
        case .waits: return
        case .reads: sound?.play("letter_given")
        case .thanks:
            sound?.play("promise_kept")
            cast.cheer()
            say(for: 4, "\(talk.coins.formatted()) coins")
        }
        changedInVillage()
    }

    /// What an old wall painting tells, for as long as she stands before it.
    private func lookAtPainting() {
        unsaid = []
        guard screen == .play, let (lines, place) = game.painting else {
            if speech != nil { speech = nil }
            painting = nil
            return
        }
        if painting?.place != place {
            painting = (place, 0)
            sound?.play("painting_\(1 + (game.sidePlace?.paintings.firstIndex { Double($0.x) + 0.5 == place.x && Double($0.y + 1) == place.y } ?? 0))")
        } else if speech != nil, clock > speech!.end, painting!.line + 1 < lines.count {
            painting!.line += 1
        }
        let text = lines[painting!.line]
        if speech?.text != text { speech = Speech(text: text, place: SIMD2(Float(place.x), Float(place.y) - 3.2), isNote: true, end: clock + 2 + Double(text.count) / 18) }
    }

    private func say(_ words: TownTalk.Words, by villager: Villager) {
        let length = 2 + Double(words.text.count) / 18
        spokeAt = villager.person
        speech = Speech(text: words.text, place: SIMD2<Float>(villager.speechPoint), isNote: false, end: clock + length)
        cast.speak(villager.person, for: min(length - 1, 3.5))
        sound?.play("villager_\(villager.person.voice)_\(words.tone)", varied: true, volume: 0.8)
    }

    /// Where the words belong on the screen, in points. The game view sets it, because it knows the camera.
    func moveWords(_ convert: (SIMD2<Float>) -> CGPoint) {
        if !streetSigns.isEmpty {
            let place = convert(.zero)
            if abs(place.x - streetPlace.x) > 0.25 || abs(place.y - streetPlace.y) > 0.25 { streetPlace = place }
        }
        if !offers.isEmpty || !pickups.pickups.isEmpty {
            // A button at a door keeps still when she jumps.
            let feet = game.player.position
            let head = convert(SIMD2(Float(feet.x), (offers.isEmpty || !game.isAtSurface ? Float(feet.y) : 0) - Float(Overlay.head)))
            if abs(head.x - headPlace.x) > 0.25 || abs(head.y - headPlace.y) > 0.25 { headPlace = head }
        }
        if let signpost {
            let point = convert(SIMD2(Float(signpost.column), -Overlay.signHeight))
            if abs(point.x - signPlace.x) > 0.25 || abs(point.y - signPlace.y) > 0.25 { signPlace = point }
        }
        if let call {
            let point = convert(SIMD2<Float>(call.place))
            if abs(point.x - call.point.x) > 0.5 || abs(point.y - call.point.y) > 0.5 { self.call?.point = point }
        }
        guard let speech else { return }
        let place = SpeechPlace(point: convert(speech.place), feet: convert(SIMD2<Float>(game.player.position)), ground: convert(SIMD2(speech.place.x, 0)).y)
        if !place.isNear(speechPlace) { speechPlace = place }
    }

    /// The shrine can be mended now, so the Seam should be ready to draw.
    var isEndingNear: Bool { game.isAtSurface && game.progress.isAvailable(.shrine) && game.progress.gold >= Repair.shrine.gold }
    /// Everything that has to be loaded for what is on screen and what comes next.
    func neededSets(near row: Float) -> Set<SceneName> {
        let repairs = game.progress.repairs
        // The eye travels, but it always comes back to her, and nothing may have to load at that moment.
        if isStoryNear, screen != .play {
            return storySets.union(scenery.sets(near: row, repairs: repairs)).union(scenery.sets(near: Float(game.player.position.y), repairs: repairs))
        }
        var sets = scenery.sets(near: row, column: Float(game.player.position.x), isEndingNear: isEndingNear, repairs: repairs)
        // The seal of a layer is pressed on when it is reached for the first time.
        let next = LiftStop.allCases.contains { $0 != .village && !game.progress.reached.contains($0) && !$0.isHalfway && abs(Float($0.row) - row) < 24 }
        if next || moment != nil || (screen == .title && !hasGame) { sets.insert(.story) }
        return sets
    }

    /// The player's feet between the last two steps, in tiles.
    func playerPosition(blend: Double) -> SIMD2<Float> {
        let (from, to) = (previous.position, game.player.position)
        // A lift ride or a faint is a jump cut, not a slide.
        let far = abs(to.x - from.x) + abs(to.y - from.y) > 1
        let blend = far || isPaused ? 1 : blend
        return SIMD2(Float(from.x + (to.x - from.x) * blend), Float(from.y + (to.y - from.y) * blend))
    }

    private func handle(_ event: Event, isDigging: Bool, isSilent: Bool) {
        recent.append(event)
        if case .broke(let cell, _) = event { cuts.add(cell, at: clock) }
        scenery.handle(event, player: SIMD2(game.player.position), time: clock)
        // While she digs, the rock is heard and not the air.
        if !isSilent, !(event == .swung && isDigging) {
            var cues = sounds.cues(for: event, ground: ground(of: event), in: game.world)
            if case .collected(let ore) = event, firsts.take(ore) {
                cues = [(SoundTable.Cue(name: "first_\(ore)"), 0)]
                saveFirsts()
            }
            for (cue, delay) in cues {
                play(cue, after: delay, varied: Self.isVaried(event), volume: volume(of: event))
            }
        }
        if settings.vibration { haptics.feel(event) }
        if case .found(let find) = event {
            if finds.isEmpty { findEnd = clock + Self.findTime }
            finds.append(find)
            if finds.count == 1 { hearFind() }
        }
        switch event {
        case .reached(let stop) where stop.isHalfway:
            say(for: 4, "Halfway through \(stop.title). " + (game.progress.repairs.contains(.lift) ? "The lift stops here now" : "Mend the lift, and it stops here"))
        case .reached(let stop): moment = StoryMoment(.arrival(stop.layer))
        case .collected(let ore): pickups.add(ore, worth: ore == .gold ? 0 : game.progress.value(of: ore), at: clock)
        case .found(.elara), .found(.finn): moment = StoryMoment(.meeting(at: SIMD2(game.player.position) - SIMD2(0, 0.2)))
        case .handedPebble(let number): say(for: 3.5, Pebble.words(for: number))
        case .nurseryOpened:
            opensNursery = true
            remember(.nursery)
            // Or the scene could come back without the wall that fell.
            keep()
        case .earned(let achievement): untold.append(achievement)
        default: break
        }
        // The prompt about a full pack says more.
        if case .packFull = event, lesson == .full { return }
        if let text = Self.message(for: event) { say(text) }
    }

    /// A line that passes.
    private func say(for seconds: Double = 2.5, _ text: String) {
        toast = text
        toastEnd = game.time + seconds
    }

    private func ground(of event: Event) -> String? {
        switch event {
        case .hit(let cell, let material), .broke(let cell, let material): GroundMap.name(of: material, at: cell.x, cell.y)
        case .landed: groundName(under: SIMD2(game.player.position.x, game.player.position.y))
        default: nil
        }
    }

    private func groundName(under foot: SIMD2<Double>) -> String? {
        let cell = Cell(Int(foot.x.rounded(.down)), Int((foot.y + 0.1).rounded(.down)))
        guard game.world.isSolid(cell.x, cell.y), foot.y > 0.5 else { return nil }
        return GroundMap.name(of: game.world[cell.x, cell.y].material, at: cell.x, cell.y)
    }

    /// Animals grow quiet with distance. Everything else happens to the miner herself.
    /// A treasure is heard when its card comes up, which may be after another card.
    private func hearFind() {
        if case .treasure(let treasure) = finds.first { play(SoundTable.mending(treasure)) }
    }

    private func volume(of event: Event) -> Float {
        if event == .swung { return 0.6 }
        // The hall sings softly, and her own knocks are clear.
        if case .rang(_, _, isHers: false) = event { return 0.6 }
        guard case .creature(_, _, let place) = event else { return 1 }
        let away = hypot(place.x - game.player.position.x, place.y - game.player.position.y)
        return Float(max(0, 1 - away / 12)) * 0.8
    }

    private func play(_ cue: SoundTable.Cue, after lead: Double = 0, varied: Bool = false, volume: Float = 1) {
        guard cue.delay + lead > 0 else {
            sound?.play(cue.name, varied: varied, volume: volume)
            return
        }
        Task {
            try? await Task.sleep(for: .seconds(cue.delay + lead))
            sound?.play(cue.name)
        }
    }

    private static func isVaried(_ event: Event) -> Bool {
        switch event {
        case .hit, .broke, .smashed, .tooHard, .jumped, .landed, .poured, .swam, .swung, .struck: true
        default: false
        }
    }

    private static func message(for event: Event) -> String? {
        switch event {
        case .packFull: "Your pack is full"
        case .tooHard: "Too hard for this pickaxe"
        case .fainted: "You wake up in the village"
        case .lampOut: "Your lamp has gone out"
        case .rose: "The daruma got you up again"
        default: nil
        }
    }

    /// The fiddler in the street plays along with whatever the village plays, louder as she comes near.
    private var fiddle: [String: Float] {
        guard game.isAtSurface, screen != .village, let fiddler = cast.villagers.villagers.first(where: { $0.person == .neighbour(.fiddler) }) else { return [:] }
        let near = 1 - Float(abs(fiddler.speechPoint.x - game.player.position.x)) / 9
        return near > 0 ? ["music_town_fiddler": near * Float(fiddler.opacity)] : [:]
    }

    private func updateSound(_ elapsed: Double) {
        guard let sound else { return }
        let isBelow = game.player.position.y > 0.5
        if isBelow != wasBelow, screen == .play, abs(game.player.position.x - 12) < 1.5 { sound.play("hatch") }
        wasBelow = isBelow
        // What everything around her should sound like is worked out 30 times a second. The volumes move there in every frame.
        soundWait -= elapsed
        if soundWait <= 0 {
            soundWait = 1 / 30
            listen(sound)
        }
        sound.update(elapsed: Float(elapsed))
    }

    private func listen(_ sound: SoundPlayer) {
        if isAtTitle {
            sound.setMusic(["music_title": 1], fade: 2)
        } else if isStoryNear {
            sound.setMusic(storyMusic, fade: storyFade)
        } else {
            sound.setMusic(SoundMix.volumes(for: game, round: sound.musicRound, sky: scenery.skyName, isInShop: screen == .village).merging(fiddle) { $1 }, fade: 3)
        }
        sounds.isFinePickaxe = game.progress.level(.pickaxe) >= 3
        let feet = game.player.position
        func distance(_ cell: Cell) -> Double {
            let (dx, dy) = (Double(cell.x) + 0.5 - feet.x, Double(cell.y) + 1 - feet.y)
            return (dx * dx + dy * dy).squareRoot()
        }
        let nearVents = game.world.vents.filter { distance($0.cell) < 9 && $0.isBlowing(at: game.time) }
        let nowBlowing = Set(nearVents.map(\.cell))
        if !nowBlowing.subtracting(blowing).isEmpty { sound.play("steam") }
        blowing = nowBlowing

        let elara = game.world.hidden.filter { if case .elara = $0.find { true } else { false } }
        let nearest = elara.map { distance($0.cell) }.min() ?? .infinity
        sound.setAmbience(.purr, Float(min(max((6 - nearest) / 4, 0), 1)))
        let bathhouse = game.isAtSurface && game.progress.repairs.contains(.bathhouse) && !isStoryNear
        sound.setAmbience(.steam, bathhouse ? 0.5 : 0)
        sound.setAmbience(.water, game.isUnderWater && !isPaused ? 0.8 : 0)
        sound.setAmbience(.umbrella, game.gear.isDrifting && !isPaused ? 0.6 : 0)
        sound.setAmbience(.rocket, game.gear.isFlying && !isPaused ? 0.9 : 0)
        sound.setAmbience(.reel, game.player.line != nil && !isPaused && game.player.velocity.y < -1 ? 0.6 : 0)
        let slide = !isPaused && !isAtTitle && !game.player.grounded && game.player.wall != 0 ? game.player.velocity.y / 3 : 0
        sound.setAmbience(.slide, Float(min(max(slide, 0), 1)))
        sound.setSpace(isPaused || isAtTitle || isStoryNear ? nil : SoundMix.space(for: game))
        let isShort = game.isUnderWater && !game.breathesFreely && game.player.breathShare < 0.3
        if isShort, !wasShort { sound.play("breath_low") }
        wasShort = isShort
    }

    // MARK: Title, pause and settings

    func start() {
        guard screen == .title else { return }
        sound?.play("game_start")
        if settings.vibration { haptics.prepare() }
        if let scene = unfinishedScene { tell(scene) } else if hasGame { screen = .play } else { tell(.opening) }
    }

    func pause() {
        guard screen == .play else { return }
        sound?.play("menu_open")
        screen = .pause
    }

    /// The map, the stamps, the achievements or the settings. Closing them leads back to where they were opened.
    func open(_ page: Screen) {
        guard screen == .pause || screen == .title, [.map, .stamps, .achievements, .settings, .help, .assist, .slots, .goTo].contains(page) else { return }
        if page == .map { updateMap() }
        // So that the page tells how things stand now.
        if page == .slots, screen == .pause { save() }
        behind = screen
        sound?.play(Self.opening(page))
        screen = page
    }

    // MARK: Assist

    func setAssist(_ assist: Assist) {
        game.setAssist(assist)
        status = Status(game)
        sound?.play("menu_tap")
    }

    /// From the card that tells of it. Closing the page leads back to the game.
    func openAssist() {
        isOfferingAssist = false
        guard screen == .play else { return }
        behind = .play
        sound?.play("menu_open")
        screen = .assist
    }

    func declineAssist() {
        isOfferingAssist = false
        sound?.play("menu_close")
        keep()
    }

    func askToGoHome() {
        guard !game.isAtSurface, screen == .play || screen == .pause else { return }
        sound?.play("menu_open")
        screen = .play
        isAskingToGoHome = true
    }

    /// On the title, or in one of the pages that were opened from it.
    var isAtTitle: Bool { screen == .title || ([.settings, .slots].contains(screen) && behind == .title) }
    var liftStop: LiftStop? { game.liftStop }
    var catsLeft: Int { Layer.allCases.count { !game.progress.finds.contains(.elara($0)) } }

    /// Only on their own page, not as they are read at the start. The sliders click ten times from end to end, as loud as they then are.
    private func hearSettings(_ old: ScreenSettings) {
        guard screen == .settings, let sound else { return }
        func notch(_ value: Double) -> Int { Int((value * 10).rounded()) }
        if notch(old.music) != notch(settings.music) || notch(old.sounds) != notch(settings.sounds) { return sound.play("menu_slide") }
        var others = old
        (others.music, others.sounds) = (settings.music, settings.sounds)
        guard others != settings else { return }
        let isOff = old.vibration && !settings.vibration || old.jumpOnLeft && !settings.jumpOnLeft
        let isOn = !old.vibration && settings.vibration || !old.jumpOnLeft && settings.jumpOnLeft
        sound.play(isOff ? "menu_off" : isOn ? "menu_on" : "menu_tap")
    }

    private func settingsChanged() {
        sound?.musicLevel = Float(settings.music)
        sound?.soundLevel = Float(settings.sounds)
        if settings.turn != ScreenTurn.current { settings.turn.apply() }
        if let data = try? JSONEncoder().encode(settings) { defaults?.set(data, forKey: Self.settingsKey) }
    }

    /// The prompts begin again, as in a new game.
    func forgetLessons() {
        sound?.play("menu_tap")
        lessons.forget()
        lesson = nil
        saveLessons()
    }

    private func saveFirsts() {
        if let firstsKey, let data = try? JSONEncoder().encode(firsts) { defaults?.set(data, forKey: firstsKey) }
    }

    private func saveLessons() {
        if let lessonsKey, let data = try? JSONEncoder().encode(lessons) { defaults?.set(data, forKey: lessonsKey) }
    }

    // MARK: Village

    /// What a button at a door does.
    func use(_ kind: Pads.Kind) {
        guard hands != kind else { return }
        (hands, signs) = (kind, Pads.signs(for: kind))
    }

    /// Whether the keys move over a page instead of moving her.
    var isOnPage: Bool { screen != .play || isAsking }

    /// What the button for doors does: whatever can be done here.
    func actHere() {
        if let offer = offers.first(where: \.isOpen) { return act(offer.act) }
        openLift()
    }

    /// One page back.
    func back() {
        if isAskingToGoHome {
            isAskingToGoHome = false
            sound?.play("menu_close")
        } else if isOfferingAssist { declineAssist() } else if screen == .message { closeMessage() } else { close() }
    }

    func act(_ act: DoorOffer.Act) {
        guard screen == .play, offers.contains(where: { $0.act == act && $0.isOpen }) else { return }
        switch act {
        case .shop: openVillage()
        case .lift: openLift()
        case .footBath: visitFootBath()
        case .message: readMessage()
        case .credits: showCredits()
        case .mend(let repair): make(repair)
        case .enter(let doorway): go(through: doorway)
        }
    }

    private func go(through doorway: Doorway) {
        sound?.play(game.sidePlace == nil ? "doorway_in" : "doorway_out")
        goThroughDark(to: row(behind: doorway)) { $0.enter() }
    }

    func openPack() {
        guard screen == .play else { return }
        sound?.play("menu_open")
        screen = .pack
    }

    func openVillage() {
        guard screen == .play, game.isAtSurface else { return }
        sound?.play("shop_open")
        villageTab = .shop
        screen = .village
    }

    func openLift() {
        guard screen == .play, !game.liftDestinations.isEmpty else { return }
        sound?.play("menu_open")
        screen = .lift
    }

    /// The book of stamps opens like a book, and what is printed on one sheet is turned over.
    private static func opening(_ page: Screen) -> String {
        switch page {
        case .stamps: "book_open"
        case .map, .achievements: "page_turn_\(Int.random(in: 1...3))"
        default: "menu_open"
        }
    }

    func close() {
        let sign = switch screen {
        case .stamps: "book_close"
        case .village: "shop_close"
        default: "menu_close"
        }
        switch screen {
        case .village, .lift, .pause, .pack: screen = .play
        case .map, .stamps, .achievements, .settings, .help, .slots, .goTo: screen = behind
        case .assist:
            screen = behind
            keep()
        default: return
        }
        sound?.play(sign)
    }

    func rest() {
        // The sale is heard while it is counted.
        if game.rest() == 0 { sound?.play("menu_tap") }
        changedInVillage()
    }

    /// The counting on the sale's page.
    func hear(_ step: Sale.Step) {
        switch step {
        case .piece(let ore): sound?.play("count_\(ore)_\(Int.random(in: 1...3))")
        case .total(let coins):
            sound?.play(firsts.sell(for: coins) ? "sale_total_big" : "sale_total")
            saveFirsts()
        }
    }

    func buy(_ tool: Tool) {
        guard game.buy(tool) else { return }
        cast.cheer()
        sound?.play("made_\(tool)")
        sound?.play("level_\(game.progress.level(tool) + 1)")
        changedInVillage()
    }

    func buyRope() {
        guard game.buyRope() else { return }
        sound?.play("made_rope")
        changedInVillage()
    }

    func buyCracker() {
        guard game.buyCracker() else { return }
        sound?.play("made_crackers")
        changedInVillage()
    }

    func buyLeaf() {
        guard game.buyLeaf() else { return }
        sound?.play("count_gold_\(Int.random(in: 1...3))")
        changedInVillage()
    }

    func buyRocket() {
        guard game.buyRocket() else { return }
        cast.cheer()
        sound?.play("made_rocket")
        changedInVillage()
    }

    func lightCracker() {
        guard screen == .play, !isAskingToGoHome, game.lightCracker() else { return }
        sound?.play("cracker_lit")
        status = Status(game)
    }

    func blowWhistle() {
        guard screen == .play, game.canBlowWhistle else { return }
        let earned = game.blowWhistle()
        sound?.play("station_whistle")
        say(earned > 0 ? "Sold for \(earned.formatted()) coins, and rested" : "Rested")
        changedInVillage()
    }

    func toggle(_ charm: Place) {
        game.toggleCharm(charm)
        sound?.play(game.progress.wears(charm) ? "charm_\(charm)".lowercased() : "charm_off")
        changedInVillage()
    }

    func sendPack() {
        guard screen == .play, game.sendPack() > 0 else { return }
        sound?.play("pack_sent")
        say("The storehouse took your pack home")
    }

    func giveUp() {
        isAskingToGoHome = false
        guard screen == .play, !game.isAtSurface else { return }
        sound?.play("gave_up")
        goThroughDark { $0.giveUp() }
    }

    func climbRope() {
        guard screen == .play, game.canClimbRope else { return }
        sound?.play("rope_home")
        goThroughDark(after: Self.ropeBell) { $0.climbRope() }
    }

    /// It grows dark, she is somewhere else, and it grows light again.
    private func goThroughDark(to row: Float = 0, after wait: Double = GameSession.blink, _ change: @escaping (inout Game) -> Void) {
        screen = .riding
        liftGoal = row
        Task {
            try? await Task.sleep(for: .seconds(wait))
            for _ in 0..<80 where !arePicturesReady { try? await Task.sleep(for: .milliseconds(50)) }
            liftGoal = nil
            change(&game)
            previous = game.player
            screen = .play
            changedInVillage()
            showFamily()
        }
    }

    func make(_ repair: Repair) {
        guard game.make(repair) else { return }
        speech = nil
        cast.cheer()
        scenery.mend(repair)
        changedInVillage()
        if repair == .shrine { return tell(.ending) }
        sound?.play("repair")
        play(SoundTable.mended(repair))
        newNeighbour = repair
    }

    private func changedInVillage() {
        status = Status(game)
        keep()
    }

    func ride(to stop: LiftStop) {
        guard screen == .lift, game.liftDestinations.contains(stop) else { return }
        screen = .riding
        sound?.play("lift_ride")
        liftGoal = Float(stop.floor)
        Task {
            try? await Task.sleep(for: .seconds(Self.liftBell))
            // It stays dark until everything down there can be drawn.
            for _ in 0..<80 where !arePicturesReady { try? await Task.sleep(for: .milliseconds(50)) }
            liftGoal = nil
            game.rideLift(to: stop)
            previous = game.player
            screen = .play
            keep()
        }
    }

    // MARK: Story

    /// Plays a scene that tells itself. `cut` goes through the dark, for scenes that start somewhere else.
    private func tell(_ scene: StoryScene, cut: Bool = true) {
        isStoryNear = true
        remember(scene)
        // The mountain that the opening belongs to is the one she comes back to.
        keep()
        speech = nil
        (storyMusic, storyFade) = ([:], 1)
        screen = cut ? .riding : .story
        let player = StoryPlayer(scene, game, scenery, sheets: sheets, carriesElara: cast.miner.carriesElara)
        storySets = player.sets.union(leaving?.sets ?? [])
        Task {
            if cut { try? await Task.sleep(for: .seconds(Self.blink)) }
            // The pictures take a moment to load, and nothing may be missing from the first frame.
            for _ in 0..<80 where !arePicturesReady { try? await Task.sleep(for: .milliseconds(50)) }
            (story, leaving, storySets) = (player, nil, player.sets)
            screen = .story
        }
    }

    #if DEBUG || MEASURE
    /// Plays a scene now, for measuring.
    func perform(_ scene: StoryScene) { tell(scene) }
    func changeSky() { scenery.show(Self.skyNow) }

    /// Only the label, for `-flood`.
    func pretendFind(_ ore: Ore) { pickups.add(ore, worth: ore == .gold ? 0 : ore.value, at: clock) }
    #endif

    /// Nobody touches the screen during a scene, so the phone must not lock by itself. While the message waits to be closed it may,
    /// after its usual time.
    var needsLight: Bool { isStoryNear && !isStoryWaiting }

    private func updateStory(_ elapsed: Double) {
        guard story != nil else { return }
        run(story!.update(elapsed))
        if canSkipStory != story!.canSkip { canSkipStory = story!.canSkip }
        if isStoryWaiting != story!.isWaiting { isStoryWaiting = story!.isWaiting }
        if story!.isFinished { endStory() }
    }

    private func run(_ cues: [StoryCue]) {
        for cue in cues {
            switch cue {
            case .play(let name): sound?.play(name)
            case .music(let name): if sound?.hasLoop(name) == true { (storyMusic, storyFade) = ([name: 1], 1) } else { sound?.play(name) }
            case .quiet(let seconds):
                (storyMusic, storyFade) = ([:], Float(max(seconds, 0.05)))
                sound?.hush(seconds)
            }
        }
    }

    private func endStory() {
        let scene = story?.scene
        remember(nil)
        if scene == .opening { return endOpening() }
        leaving = story
        defer { if !isStoryNear { leaving = nil } }
        (story, storySets, isStoryNear) = (nil, [], false)
        (canSkipStory, isStoryWaiting, storyVeil, storyMessage) = (false, false, 0, nil)
        (storyCard, storyCardStrength) = (nil, 0)
        screen = .play
        if scene == .ending {
            // It leaves the village in their own evening, and the hour outside comes back slowly.
            scenery.show(SkyState(), atOnce: true)
            scenery.show(Self.skyNow)
        }
        if scene == .ending { return showCredits() }
        if scene == .credits { showFamily() }
    }

    /// The scene ends in another part of the street than play begins, so the dark lies between them.
    private func endOpening() {
        (leaving, story) = (story, nil)
        (canSkipStory, isStoryWaiting, storyVeil, storyMessage) = (false, false, 0, nil)
        (storyCard, storyCardStrength) = (nil, 0)
        screen = .riding
        Task {
            try? await Task.sleep(for: .seconds(Self.blink))
            for _ in 0..<80 where !arePicturesReady { try? await Task.sleep(for: .milliseconds(50)) }
            (leaving, storySets, isStoryNear) = (nil, [], false)
            scenery.show(Self.skyNow, atOnce: true)
            screen = .play
        }
    }

    func skipStory() { if story != nil { run(story!.skip()) } }
    func closeStory() { if story != nil { run(story!.close()) } }

    /// The frame to draw while a scene plays, for a play area of this size in points.
    func storyFrame(_ size: SIMD2<Float>) -> StoryFrame? {
        guard let story else { return leaving?.frame(size) }
        let frame = story.frame(size)
        if storyVeil != frame.veil { storyVeil = frame.veil }
        if storyCard != frame.card { storyCard = frame.card }
        if storyCardStrength != frame.cardStrength { storyCardStrength = frame.cardStrength }
        let message = frame.message.map { CGRect(x: CGFloat($0.low.x), y: CGFloat($0.low.y), width: CGFloat($0.high.x - $0.low.x), height: CGFloat($0.high.y - $0.low.y)) }
        if storyMessage != message { storyMessage = message }
        return frame
    }

    /// The last scene comes by itself once, when everything has been found and she is in the village.
    private func showFamily() {
        guard game.isAtSurface, game.progress.isFamilyTogether, screen == .play, story == nil else { return }
        let key = "family \(game.world.seed)"
        guard let defaults, !defaults.bool(forKey: key) else { return }
        defaults.set(true, forKey: key)
        tell(.family)
    }

    /// And as often as she likes after that.
    func visitFootBath() {
        guard screen == .play, game.isAtSurface, game.progress.isFamilyTogether else { return }
        tell(.family)
    }

    /// After the message, and at the shrine as often as she likes.
    func showCredits() {
        guard screen == .play || screen == .pause, game.isAtSurface, game.progress.isFinished else { return }
        // The dark hides the change, and the scene ends under the same sky as the game.
        scenery.show(Self.skyNow, atOnce: true)
        tell(.credits)
    }

    /// The message can be read again at the shrine once the story is over.
    func readMessage() {
        guard screen == .play || screen == .pause, game.isAtSurface, game.progress.isFinished else { return }
        sound?.play("menu_tap")
        screen = .message
    }

    func closeMessage() { if screen == .message { screen = .play } }

    /// Kept out of the repository. Until it is written, the scroll is blank.
    static let message: String = Bundle.main.url(forResource: "message", withExtension: "txt").flatMap { try? String(contentsOf: $0, encoding: .utf8) }?
        .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

    // MARK: Saving

    /// Returns once it is on the disk, for when the game is about to be left. In play it would cost a frame: see `keep`.
    func save() {
        keep()
        finishSaving()
        if let error = keeper?.error { log.error("Could not save: \(error)") }
    }

    func finishSaving() { keeper?.finish() }

    /// Saves beside the game, which goes on without waiting.
    func keep() {
        // A new game begins with its opening. Were it kept before that, the title would find a game to go on with, and nobody would see the opening.
        guard hasGame || !isAtTitle || isStoryNear else { return }
        saveLessons()
        keeper?.keep(game)
        nextSave = clock + Self.saveEvery
    }

    /// Whatever happens to the phone, she loses no more than a moment. A save takes one or two thousandths of a second of
    /// some other core, and writes 50 kB.
    private static let saveEvery = 2.0
    @ObservationIgnored private var wasPaused = false

    /// Runs once a frame. Behind a page nothing changes that is not saved at once.
    private func keepSafe() {
        guard let keeper else { return }
        // Once more when a page opens or a ride begins, because she may put the phone away there.
        let hasStopped = isPaused && !wasPaused
        wasPaused = isPaused
        guard hasStopped || clock > nextSave && !isPaused else { return }
        if let error = keeper.error {
            if !hasToldOfFailure {
                log.error("Could not save: \(error)")
                say(for: 8, "The game can't be saved. Is the phone's storage full?")
            }
            hasToldOfFailure = true
        } else {
            hasToldOfFailure = false
        }
        keep()
    }

    /// A scene that was left in the middle begins again the next time.
    private func remember(_ scene: StoryScene?) {
        guard let sceneKey else { return }
        if let scene { defaults?.set("\(scene)", forKey: sceneKey) } else { defaults?.removeObject(forKey: sceneKey) }
    }

    private var unfinishedScene: StoryScene? {
        guard let name = sceneKey.flatMap({ defaults?.string(forKey: $0) }) else { return nil }
        return StoryScene.allCases.first { "\($0)" == name }
    }

    func becameActive() {
        isAway = false
        sound?.resume()
    }

    /// The list of apps, a call or the lock button. The game may be thrown out from here without another word, so she stands still
    /// from the moment that is saved.
    func resignedActive() {
        isAway = true
        keep()
    }

    /// How much is drawn. The game view chooses it, because it knows the screen.
    func draw(_ level: GraphicsLevel) {
        guard scenery.flourishes != level.flourishes else { return }
        scenery.flourishes = level.flourishes
    }
}

private extension SIMD2<Float> {
    init(_ v: Vec2) { self.init(Float(v.x), Float(v.y)) }
}

extension Place {
    var title: String { self == .rapaNui ? "Rapa Nui" : rawValue.capitalized }
}

extension Ability {
    var title: String {
        switch self {
        case .springBoots: "Spring boots"
        case .grapple: "Grapple line"
        case .mirrorLamp: "Mirror lamp"
        case .divingBell: "Diving bell"
        case .umbrella: "Paper umbrella"
        }
    }

    var use: String {
        switch self {
        case .springBoots: "jump again in mid-air"
        case .grapple: "aim, then hold its button to be pulled along"
        case .mirrorLamp: "shine it at blue-tiled vaults to open them"
        case .divingBell: "stay under water as long as you like"
        case .umbrella: "hold jump in the air to sink slowly, and to ride steam higher"
        }
    }
}

extension Repair {
    var title: String {
        switch self {
        case .lanterns: "Street lanterns"
        case .workshop: "Workshop"
        case .lift: "Lift"
        case .teahouse: "Teahouse"
        case .bathhouse: "Bathhouse"
        case .forge: "Forge"
        case .stampOffice: "Stamp office"
        case .assayOffice: "Assay office"
        case .storehouse: "Storehouse"
        case .carpenter: "Carpenter"
        case .toolmaker: "Toolmaker"
        case .herbGarden: "Herb garden"
        case .observatory: "Observatory"
        case .glassworks: "Glassworks"
        case .pottery: "Pottery"
        case .windmill: "Windmill"
        case .fishMarket: "Fish market"
        case .boathouse: "Boathouse"
        case .pagoda: "Pagoda"
        case .festivalHall: "Festival hall"
        case .shrine: "Shrine"
        }
    }

    var use: String {
        switch self {
        case .lanterns: "The lamp burns longer"
        case .workshop: "Makes level 3 tools"
        case .forge: "Makes level 4 tools"
        case .toolmaker: "Makes level 5 tools"
        case .glassworks: "Makes the best tools"
        case .lift: "Rides to every layer you have reached"
        case .teahouse, .bathhouse, .herbGarden, .pagoda: "One more heart"
        case .stampOffice, .pottery: "Wear one more charm"
        case .assayOffice: "Ore sells for more, and coins buy gold leaf"
        case .fishMarket: "Ore sells for more"
        case .storehouse: "Takes one load home on each trip"
        case .carpenter, .boathouse: "More room in the pack"
        case .observatory: "Shows where hidden things are"
        case .windmill: "A spare wick on each trip"
        case .festivalHall: "Fainting loses nothing"
        case .shrine: "The last repair"
        }
    }
}

extension LiftStop {
    /// The place, which a stop halfway shares with the one above it.
    var title: String {
        if self == .village { return "Village" }
        return MapBand.names[layer?.rawValue ?? MapBand.names.count - 1]
    }
}
