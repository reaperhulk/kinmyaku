import GameCore
import OSLog
import Puppets
import Scenery
import SwiftUI

/// What the HUD shows. Only changes when something in it does.
struct Status: Equatable {
    var health = 0, maxHealth = 0
    /// Whole percent, so the HUD is not redrawn on every step.
    var lampPercent = 0
    var pack: [Ore: Int] = [:]
    var packCount = 0, packCapacity = 0
    var coins = 0, gold = 0
    var depth = 0
    var isAtSurface = true
    var liftDestinations: [LiftStop] = []
    var canSendPack = false
    var charms: [Place] = []
    /// The grapple line has been found, so its button shows.
    var hasLine = false
    /// Bubbles of air left, or nil when there is no need to count them.
    var bubbles: Int?

    static let mostBubbles = 8

    init(_ game: Game) {
        health = game.player.health
        maxHealth = game.progress.maxHealth
        lampPercent = Int((game.player.lampLeft / game.progress.lampSeconds * 100).rounded(.up))
        pack = game.progress.pack
        packCount = game.progress.packCount
        packCapacity = game.progress.packCapacity
        coins = game.progress.coins
        gold = game.progress.gold
        depth = max(0, Int(game.player.position.y))
        isAtSurface = game.isAtSurface
        liftDestinations = game.liftDestinations
        canSendPack = game.canSendPack
        charms = game.progress.charms
        hasLine = game.progress.has(.grapple)
        if game.isUnderWater, !game.progress.has(.divingBell) { bubbles = max(0, Int((game.player.breathShare * Double(Self.mostBubbles)).rounded(.up))) }
    }
}

/// Joins the rules to the screen, sound and saved game.
@MainActor @Observable
final class GameSession {
    enum Screen: Equatable {
        case play, village, lift, riding
        case ending(messageShown: Bool)
    }

    private static let liftBell = 1.65
    /// The screen goes dark for this long on the way to the Seam and back.
    private static let blink = 0.4
    private static let finaleLength = 18.6

    private(set) var screen = Screen.play
    private(set) var status: Status
    private(set) var toast: String?
    var layout = ScreenLayout(size: .zero)

    @ObservationIgnored private(set) var game: Game
    @ObservationIgnored private(set) var clock = 0.0
    @ObservationIgnored private(set) var cuts = FreshCuts()
    @ObservationIgnored private(set) var scenery: Scenery
    @ObservationIgnored private(set) var cast = Cast()
    /// The miner and Elara before the great bowl, while the ending is shown.
    @ObservationIgnored private var finaleCast = Cast()
    /// What happened since the last drawn frame, for the cast.
    @ObservationIgnored private var recent: [Event] = []
    @ObservationIgnored private var previous: Player
    @ObservationIgnored private let store: SaveStore?
    @ObservationIgnored private let sound: SoundPlayer?
    @ObservationIgnored private var sounds = SoundTable()
    @ObservationIgnored private var toastEnd = 0.0
    @ObservationIgnored private var blowing: Set<Cell> = []
    @ObservationIgnored private var wasShort = false
    @ObservationIgnored private var isFinalePlaying = false
    @ObservationIgnored private let log = Logger(subsystem: "com.reaperhulk.kinmyaku", category: "session")

    init(store: SaveStore?, seed: UInt64 = .random(in: 1 ... .max), sound: SoundPlayer?) {
        let game = store?.load() ?? Game(world: World(seed: seed))
        self.game = game
        self.store = store
        self.sound = sound
        previous = game.player
        status = Status(game)
        scenery = Scenery(game.world, sheets: Dictionary(uniqueKeysWithValues: SceneName.allCases.map { ($0, PartPages.sheet($0)) }))
    }

    /// The game people play. In debug builds `-seed 7` starts a fresh mountain that is never saved.
    static func standard() -> GameSession {
        #if DEBUG
        if let text = UserDefaults.standard.string(forKey: "seed"), let seed = UInt64(text) {
            return GameSession(store: nil, seed: seed, sound: SoundPlayer())
        }
        #endif
        let folder = URL.applicationSupportDirectory
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return GameSession(store: SaveStore(directory: folder), sound: SoundPlayer())
    }

    // MARK: Steps

    /// True while the question about going home is open.
    var isAskingToGoHome = false
    var isPaused: Bool { screen != .play || isAskingToGoHome }

    func step(_ input: Input) {
        guard !isPaused else { return }
        let wasAtSurface = game.isAtSurface
        previous = game.player
        for event in game.advance(input) { handle(event) }
        if game.isAtSurface, !wasAtSurface { save() }
    }

    /// Runs once a frame, whether or not the game is paused.
    func frame(elapsed: Double) {
        clock += elapsed
        let player = game.player
        scenery.update(game.world, player: SIMD2(player.position), speed: Float(player.velocity.x), elapsed: Float(elapsed))
        if let toast, !toast.isEmpty, game.time > toastEnd { self.toast = nil }
        let new = Status(game)
        if new != status { status = new }
        updateSound(elapsed)
    }

    /// Moves everyone to where they are in the frame about to be drawn.
    /// - Parameter reach: how many tiles can be seen from the player to each side and up or down.
    func pose(at feet: SIMD2<Float>, input: Input, elapsed: Double, reach: SIMD2<Float>) {
        let position = Vec2(Double(feet.x), Double(feet.y)), reach = Vec2(Double(reach.x), Double(reach.y))
        if isFinaleShown {
            finaleCast.update(elapsed, game, position: position, input: Input(), events: [], reach: reach)
            return
        }
        cast.update(elapsed, game, position: position, input: isPaused ? Input() : input, events: recent, reach: reach)
        recent.removeAll(keepingCapacity: true)
        for foot in cast.footfalls {
            scenery.footfall(at: SIMD2<Float>(foot))
            sound?.play(sounds.footstep().name, varied: true)
        }
    }

    var isFinaleShown: Bool { scenery.finale != nil }
    /// The shrine can be mended now, so the Seam should be ready to draw. It has to stay ready through the dark before the ending.
    var isEndingNear: Bool { isFinalePlaying || screen == .village && game.progress.isAvailable(.shrine) }
    var shownCast: Cast { isFinaleShown ? finaleCast : cast }

    /// The player's feet between the last two steps, in tiles.
    func playerPosition(blend: Double) -> SIMD2<Float> {
        let (from, to) = (previous.position, game.player.position)
        // A lift ride or a faint is a jump cut, not a slide.
        let far = abs(to.x - from.x) + abs(to.y - from.y) > 1
        let blend = far || isPaused ? 1 : blend
        return SIMD2(Float(from.x + (to.x - from.x) * blend), Float(from.y + (to.y - from.y) * blend))
    }

    private func handle(_ event: Event) {
        recent.append(event)
        if case .broke(let cell, _) = event { cuts.add(cell, at: clock) }
        scenery.handle(event, player: SIMD2(game.player.position), time: clock)
        if let cue = sounds.cue(for: event) { play(cue, varied: Self.isVaried(event), volume: volume(of: event)) }
        if let cue = SoundTable.echo(of: event) { play(cue) }
        if let text = Self.message(for: event) {
            toast = text
            toastEnd = game.time + 2.5
        }
    }

    /// Animals grow quiet with distance. Everything else happens to the miner herself.
    private func volume(of event: Event) -> Float {
        guard case .creature(_, _, let place) = event else { return 1 }
        let away = hypot(place.x - game.player.position.x, place.y - game.player.position.y)
        return Float(max(0, 1 - away / 12)) * 0.8
    }

    private func play(_ cue: SoundTable.Cue, varied: Bool = false, volume: Float = 1) {
        guard cue.delay > 0 else {
            sound?.play(cue.name, varied: varied, volume: volume)
            return
        }
        Task {
            try? await Task.sleep(for: .seconds(cue.delay))
            sound?.play(cue.name)
        }
    }

    private static func isVaried(_ event: Event) -> Bool {
        switch event {
        case .hit, .broke, .tooHard, .jumped, .poured, .swam: true
        default: false
        }
    }

    private static func message(for event: Event) -> String? {
        switch event {
        case .packFull: "Your pack is full"
        case .tooHard: "Too hard for this pickaxe"
        case .found(.elara): "You found Elara"
        case .found(.stamp(let place)): "Travel stamp: \(place.title)"
        case .found(.finn): "You found Finn"
        case .found(.ability(let ability)): "\(ability.title): \(ability.use)"
        case .nurseryOpened: "Somewhere above, a door has opened"
        case .reached(let stop): stop.title
        case .fainted: "You wake up in the village"
        case .lampOut: "Your lamp has gone out"
        default: nil
        }
    }

    private func updateSound(_ elapsed: Double) {
        guard let sound else { return }
        if !isFinalePlaying { sound.setMusic(SoundMix.volumes(for: game, round: sound.musicRound), fade: 3) }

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
        let bathhouse = game.isAtSurface && game.progress.repairs.contains(.bathhouse) && !isFinalePlaying
        sound.setAmbience(.steam, bathhouse ? 0.5 : 0)
        sound.setAmbience(.water, game.isUnderWater && !isPaused ? 0.8 : 0)
        sound.setAmbience(.reel, game.player.line != nil && !isPaused && game.player.velocity.y < -1 ? 0.6 : 0)
        let isShort = game.isUnderWater && !game.progress.has(.divingBell) && game.player.breathShare < 0.3
        if isShort, !wasShort { sound.play("breath_low") }
        wasShort = isShort
        sound.update(elapsed: Float(elapsed))
    }

    // MARK: Village

    func openVillage() {
        guard screen == .play, game.isAtSurface else { return }
        sound?.play("menu_open")
        screen = .village
    }

    func openLift() {
        guard screen == .play, !game.liftDestinations.isEmpty else { return }
        sound?.play("menu_open")
        screen = .lift
    }

    func close() {
        guard screen == .village || screen == .lift else { return }
        sound?.play("menu_close")
        screen = .play
    }

    func rest() {
        sound?.play(game.rest() > 0 ? "coins" : "menu_tap")
        changedInVillage()
    }

    func buy(_ tool: Tool) {
        guard game.buy(tool) else { return }
        cast.cheer()
        sound?.play("tool_made")
        changedInVillage()
    }

    func toggle(_ charm: Place) {
        game.toggleCharm(charm)
        sound?.play(game.progress.wears(charm) ? "charm_\(charm)".lowercased() : "charm_off")
        changedInVillage()
    }

    func sendPack() {
        guard screen == .play, game.sendPack() > 0 else { return }
        sound?.play("coins")
        toast = "The storehouse took your pack home"
        toastEnd = game.time + 2.5
    }

    func giveUp() {
        isAskingToGoHome = false
        guard screen == .play, !game.isAtSurface else { return }
        game.giveUp()
        previous = game.player
        sound?.play("menu_tap")
        changedInVillage()
    }

    func make(_ repair: Repair) {
        guard game.make(repair) else { return }
        cast.cheer()
        scenery.mend(repair)
        changedInVillage()
        if repair == .shrine { return playEnding() }
        sound?.play("repair")
        play(SoundTable.mended(repair))
    }

    private func changedInVillage() {
        status = Status(game)
        save()
    }

    func ride(to stop: LiftStop) {
        guard screen == .lift, game.liftDestinations.contains(stop) else { return }
        screen = .riding
        sound?.play("lift_ride")
        Task {
            try? await Task.sleep(for: .seconds(Self.liftBell))
            game.rideLift(to: stop)
            previous = game.player
            screen = .play
            save()
        }
    }

    // MARK: Ending

    private func playEnding() {
        isFinalePlaying = true
        screen = .riding
        sound?.setMusic([:], fade: 1)
        sound?.play("finale")
        Task {
            try? await Task.sleep(for: .seconds(Self.blink))
            finaleCast = Cast(seat: Vec2(Double(Finale.cat.x), Double(Finale.cat.y)))
            scenery.startFinale()
            screen = .ending(messageShown: false)
            // The last chord lands as the light has risen.
            try? await Task.sleep(for: .seconds(Double(Finale.end)))
            finaleCast.cheer()
            screen = .ending(messageShown: true)
            try? await Task.sleep(for: .seconds(Self.finaleLength - Double(Finale.end) - Self.blink))
            isFinalePlaying = false
        }
    }

    /// The message can be read again from the village once the story is over.
    func readMessage() {
        guard screen == .village, game.progress.isFinished else { return }
        sound?.play("menu_tap")
        screen = .ending(messageShown: true)
    }

    func closeMessage() {
        guard screen == .ending(messageShown: true) else { return }
        guard isFinaleShown else { return screen = .play }
        screen = .riding
        Task {
            try? await Task.sleep(for: .seconds(Self.blink))
            scenery.endFinale()
            screen = .play
        }
    }

    // MARK: Saving

    func save() {
        do {
            try store?.save(game)
        } catch {
            log.error("Could not save: \(error)")
        }
    }

    func becameActive() { sound?.resume() }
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
        }
    }

    var use: String {
        switch self {
        case .springBoots: "jump again in mid-air"
        case .grapple: "aim, then hold its button to be pulled along"
        case .mirrorLamp: "shine it at blue-tiled vaults to open them"
        case .divingBell: "stay under water as long as you like"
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
        case .assayOffice, .fishMarket: "Ore sells for more"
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
    var title: String {
        switch self {
        case .village: "Village"
        case .fireAndIce: "Fire and Ice"
        case .roseCity: "Rose City"
        case .redEarth: "Red Earth"
        case .edgeOfTheSea: "Edge of the Sea"
        case .seam: "The Seam"
        }
    }
}
