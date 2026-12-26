#if DEBUG || MEASURE
import GameCore
import Metal
import Scenery
import Story
import UIKit

/// Plays the game by itself: the opening, the ending and the credits, then the village, every layer and the Seam, again and again. It uses the real frame loop, lift, sound
/// and display, so it shows what a phone does when it gets warm. Start the app with `-soak 10` for ten minutes.
/// Prints a line each minute and a summary at the end, then quits. The mountain is its own and never touches a saved game.
@MainActor
final class Soak {
    static let minutes = UserDefaults.standard.double(forKey: "soak")
    private(set) static var current: Soak?
    /// With `-bare 1` nothing lies over the world, to see what the display costs.
    static let isBare = UserDefaults.standard.bool(forKey: "bare")
    /// `-hide labels` leaves out a part of the display, to see what it costs: labels, buttons, voices, page, or of the page plates, actions or cards.
    static let hidden = Set((UserDefaults.standard.string(forKey: "hide") ?? "").split(separator: ",").map(String.init))

    /// `-flood 0.7` has her find something every so many seconds, one ore after the other, so that new labels come all the time.
    private static let flood = UserDefaults.standard.double(forKey: "flood")
    private var nextFind = 0.0, foundCount = 0
    /// `-spot "The last gate"` stays in one of the places of the page "Go to", by how its title begins.
    static let spot = UserDefaults.standard.string(forKey: "spot").flatMap { title in Warp.all.first { $0.title.hasPrefix(title) } }

    /// `-hiccup 5` holds the app up for 20 ms every five seconds, to see how soon the display is smooth again.
    private static let hiccups = UserDefaults.standard.double(forKey: "hiccup")
    private var nextHiccup = 0.0

    private func hiccup() {
        let now = CACurrentMediaTime()
        guard Self.hiccups > 0, now > nextHiccup else { return }
        nextHiccup = now + Self.hiccups
        Thread.sleep(forTimeInterval: 0.02)
    }

    private func find(_ session: GameSession) {
        let now = CACurrentMediaTime()
        guard Self.flood > 0, now > nextFind else { return }
        nextFind = now + Self.flood
        session.pretendFind(Ore.allCases[foundCount % Ore.allCases.count])
        foundCount += 1
    }

    /// Everything mended and every tool the best, as at the end of the game, when the most is on screen. `-tools 0` begins with the first ones.
    static func session() -> GameSession {
        current = Soak()
        let folder = URL.temporaryDirectory.appending(path: "soak")
        try? FileManager.default.removeItem(at: folder)
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let store = SaveStore(directory: folder)
        try! store.save((spot ?? side.map(Warp.place)).flatMap { $0.game() } ?? Measurement.game(World(seed: 7), at: Vec2(10.5, 0), hasTools: UserDefaults.standard.object(forKey: "tools") == nil, isParty: isParty))
        return GameSession(store: store, sound: SoundPlayer(), opensWithTitle: true)
    }

    /// `-place tide_cave` stays in one of the places under the street. In the Bell Hall she rings the bells.
    static let side = UserDefaults.standard.string(forKey: "place").flatMap(SidePlace.init)
    private var ringer = BellRinger(), tour = DoorTour(), hall = 0, goesHome = false

    /// `-party 1` has Finn on her back, and she lights a cracker every five seconds.
    static let isParty = UserDefaults.standard.bool(forKey: "party")
    private var nextCracker = 0.0
    /// To ask it how much its pictures take.
    weak var renderer: Renderer?

    private init() {
        UIApplication.shared.isIdleTimerDisabled = true
        UIDevice.current.isBatteryMonitoringEnabled = true
        Meters.watchRests()
    }

    // MARK: The route

    private struct Leg {
        let name: String
        /// Where the lift goes first.
        var stop: LiftStop?
        /// A scene, with those that follow it by themselves.
        var story: StoryScene?
        var seconds = 0.0
    }
    /// About three minutes of scenes, and then five and a half of play that repeat, once in the snow and once in the evening.
    /// Cedar Roots has no lift, so she digs down to it from the village.
    private static let scenes = [Leg(name: "opening", story: .opening), Leg(name: "ending", story: .ending)]
    private static let route = [Leg(name: "village", seconds: 40), Leg(name: "Cedar Roots", seconds: 45)]
        + [("Fire and Ice", LiftStop.fireAndIce), ("Rose City", .roseCity), ("Red Earth", .redEarth), ("Edge of the Sea", .edgeOfTheSea), ("the Seam", .seam)]
        .map { Leg(name: $0.0, stop: $0.1, seconds: 45) }

    /// `-scenes 0` goes straight to the play.
    /// `-leg 5` begins at the Edge of the Sea.
    private var index = UserDefaults.standard.object(forKey: "scenes") == nil ? 0 : scenes.count + UserDefaults.standard.integer(forKey: "leg"), legTime = 0.0, isThere = UserDefaults.standard.object(forKey: "scenes") == nil, isTold = false, scene: StoryScene?
    private var leg: Leg { index < Self.scenes.count ? Self.scenes[index] : Self.route[(index - Self.scenes.count) % Self.route.count] }
    private var place: String { Self.spot.map { $0.title + (sky.map { ", \($0)" } ?? "") } ?? Self.side.map { $0.songs.isEmpty ? $0.title : "\($0.title), \(hall) done" } ?? scene.map { "\($0)" } ?? (leg.name == "village" ? "village, \(sky!)" : leg.name) }
    /// `-sky rain` begins with another one.
    private(set) var sky: SkyName? = UserDefaults.standard.string(forKey: "sky").flatMap(SkyName.init) ?? .snow

    private func goOn(_ session: GameSession) {
        (index, legTime, isThere, isTold) = (index + 1, 0, leg.story != nil, false)
        let lap = (index - Self.scenes.count) / Self.route.count, next: SkyName = lap % 2 == 0 ? .snow : .evening
        if next != sky {
            sky = next
            session.changeSky()
        }
    }

    /// What her hands do now. Called once a frame, with the steps that the frame makes.
    func input(_ session: GameSession, steps: Int) -> Input {
        guard !Measurement.isRunning else { return Input() }
        if session.screen == .title { session.start() }
        scene = session.story?.scene
        if session.isStoryWaiting { session.closeStory() }
        guard session.screen == .play, !session.isAskingToGoHome else { return Input() }
        find(session)
        hiccup()
        if Self.spot != nil {
            legTime += Double(steps) / 120
            return Input(move: Vec2(legTime.truncatingRemainder(dividingBy: 2) < 1 ? 1 : -1, 0), jump: legTime.truncatingRemainder(dividingBy: 2.5) < 0.35)
        }
        if let side = Self.side {
            legTime += Double(steps) / 120
            if side == .finnsDoors { return (0..<steps).map { _ in tour.input(session) }.last ?? Input() }
            if side.songs.isEmpty {
                // Back and forth near the door, where nothing can happen to her.
                let away = session.game.player.position.x - Double(side.doorways[0].x) - 0.5
                if away > 5 { goesHome = true } else if away < 0 { goesHome = false }
                return Input(move: Vec2(goesHome ? -1 : 1, 0))
            }
            hall = session.game.sung(in: side)
            return (0..<steps).map { _ in ringer.input(session) }.last ?? Input()
        }
        if let story = leg.story {
            if isTold { goOn(session) } else {
                isTold = true
                session.perform(story)
            }
            return Input()
        }
        if !isThere {
            // Home first, as the lift only goes from there.
            if !session.game.isAtSurface {
                // Somebody reads the question first, and the village is loaded meanwhile.
                session.isAskingToGoHome = true
                Task {
                    try? await Task.sleep(for: .seconds(1.5))
                    session.giveUp()
                }
                return Input()
            }
            // Once, because it waits for the disk.
            if legTime == 0 { session.rest() }
            legTime += Double(steps) / 120
            guard legTime > 1.5 else { return Input() }
            legTime = 0
            if let stop = leg.stop {
                session.openLift()
                session.ride(to: stop)
            }
            isThere = true
            return Input()
        }
        legTime += Double(steps) / 120
        if legTime > leg.seconds {
            goOn(session)
            return Input()
        }
        let isJumping = legTime.truncatingRemainder(dividingBy: 2.5) < 0.35
        if leg.name == "village" {
            // Along the whole street and back.
            return Input(move: Vec2(sin(legTime / 40 * 4 * .pi) < 0 ? -1 : 1, 0), jump: isJumping)
        }
        // The way down is under the red gate.
        if session.game.isAtSurface {
            let away = 12 - session.game.player.position.x
            return abs(away) > 0.3 ? Input(move: Vec2(away < 0 ? -1 : 1, 0)) : Input(move: Vec2(0, 1))
        }
        if Self.isParty, legTime > nextCracker || legTime < nextCracker - 5 {
            nextCracker = legTime + 5
            session.lightCracker()
            changes["with cracker"] = CACurrentMediaTime() + 3
        }
        // Now and then she swings the pickaxe. Stairs down through the rock, to the right and then to the left.
        let side = legTime.truncatingRemainder(dividingBy: 24) < 12 ? 1.0 : -1
        return switch legTime.truncatingRemainder(dividingBy: 4) {
        case ..<1.7: Input(move: Vec2(0, 1))
        case ..<3.4: Input(move: Vec2(side, 0), jump: isJumping, swing: legTime.truncatingRemainder(dividingBy: 6) < 1)
        default: Input()
        }
    }

    // MARK: Numbers

    private struct Numbers {
        /// Between two frames, the main thread's own work in one, its wait for the display and the graphics chip, and what it did
        /// outside the frame, most of it for the display over the world.
        var between: [Double] = [], work: [Double] = [], waits: [Double] = [], outside: [Double] = [], graphics: [Double] = []
        var missed = 0

        mutating func add(_ other: Numbers) {
            between += other.between
            work += other.work
            waits += other.waits
            outside += other.outside
            graphics += other.graphics
            missed += other.missed
        }

        var text: String {
            "\(between.count) frames, \(missed) missed; between frames \(Self.summary(between)), main thread \(Self.summary(work)), "
                + "waiting \(Self.summary(waits)), outside \(Self.summary(outside)), graphics \(Self.summary(graphics))"
        }

        private static func summary(_ seconds: [Double]) -> String {
            guard !seconds.isEmpty else { return "none" }
            let sorted = seconds.sorted()
            return [0.5, 0.95, 0.99, 1].map { String(format: "%.2f", sorted[min(Int(Double(sorted.count) * $0), sorted.count - 1)] * 1000) }.joined(separator: " / ")
        }
    }

    private var numbers = Numbers(), places: [String: Numbers] = [:], began: Double?, last = 0.0, minute = 0, lastWork = Meters.work, lastEnd = 0.0
    private var order: [String] = []
    /// For each thing that the display showed, or that changed in it within the last tenth of a second: in how many frames, and how many came late.
    private var shown: [String: (frames: Int, missed: Int)] = [:], changes: [String: Double] = [:]

    func changed(from old: Status, to new: Status) {
        let now = CACurrentMediaTime()
        for (one, other) in zip(Mirror(reflecting: old).children, Mirror(reflecting: new).children) where "\(one.value)" != "\(other.value)" {
            changes["new " + (one.label ?? "")] = now
        }
    }

    private var comings: [String] = [], lastCard = ""

    func isShowing(_ session: GameSession) {
        let now = CACurrentMediaTime()
        let card = !session.finds.isEmpty ? "find" : session.lesson != nil ? "lesson" : session.achievement != nil ? "achievement" : session.toast != nil ? "toast" : "none"
        if card != lastCard {
            lastCard = card
            comings.append(String(format: "%.2f:\(card)", last - (began ?? last)))
        }
        for (name, isThere) in [("lesson", session.lesson != nil), ("toast", session.toast != nil), ("find card", !session.finds.isEmpty), ("achievement", session.achievement != nil),
                                ("labels", !session.pickups.pickups.isEmpty), ("doors", !session.offers.isEmpty), ("speech", session.speech != nil), ("call", session.call != nil),
                                ("low lamp", session.status.lampPercent < 20), ("one heart", session.status.health == 1), ("in the cave", !session.status.isAtSurface)] where isThere {
            changes["with " + name] = now
        }
    }
    private var hitches: [(seconds: Double, at: Double, place: String, story: String)] = []
    /// Frames that took the main thread longest, late or not.
    private var slow: [(seconds: Double, at: Double, place: String, story: String)] = []

    /// Hears about every frame when it is done. `time` is when the display showed the last one, and `began` when work on this one started.
    func frameEnded(_ link: CADisplayLink, began start: Double, rate: Int) {
        let time = link.timestamp
        let (waited, graphics) = (Meters.takeWaits(), Meters.takeGraphics()), end = CACurrentMediaTime()
        let outside = max(start - lastEnd - Meters.takeIdle(), 0)
        lastEnd = end
        guard !Measurement.isRunning else { return }
        guard let began else {
            // The first second loads things.
            if last == 0 { last = time + 1 }
            if time >= last {
                (self.began, last, lastWork) = (time, time, Meters.work)
                Meters.say("frames of the display each second: \(rate). Milliseconds are the middle / slowest 5% / slowest 1% / slowest.")
            }
            return
        }
        var new = Numbers()
        new.between = [time - last]
        new.work = [end - start - waited]
        new.waits = [waited]
        new.outside = [outside]
        new.graphics = graphics
        new.missed = max(Int(((time - last) * Double(rate)).rounded()) - 1, 0)
        if new.missed > 0 { hitches.append((time - last, time - began, place, String(format: "main thread %.1f, waiting %.1f, outside %.1f, ", new.work[0] * 1000, waited * 1000, outside * 1000)
            + String(format: "link %.1f, heat \(ProcessInfo.processInfo.thermalState.rawValue), ", link.duration * 1000)
            + Meters.story + " | " + changes.filter { CACurrentMediaTime() - $0.value < 0.1 }.map(\.key).sorted().joined(separator: ", "))) }
        if new.work[0] > 0.005 { slow.append((new.work[0], time - began, place, Meters.story)) }
        last = time
        let now = CACurrentMediaTime(), recent = changes.filter { now - $0.value < 0.1 }.map(\.key)
        for name in recent.isEmpty ? ["nothing"] : recent {
            shown[name, default: (0, 0)].frames += 1
            shown[name, default: (0, 0)].missed += new.missed
        }
        numbers.add(new)
        if places[place] == nil { order.append(place) }
        places[place, default: Numbers()].add(new)

        guard time - began >= min(Double(minute + 1), Self.minutes) * 60 else { return }
        minute += 1
        report()
        if Double(minute) >= Self.minutes { finish() }
        // Writing this down is not part of the game.
        last = CACurrentMediaTime()
    }

    private func report() {
        let work = Meters.work, count = Double(numbers.between.count) * 1_000_000, footprint = Meters.footprint, info = ProcessInfo.processInfo
        let heat = switch info.thermalState { case .nominal: "nominal"; case .fair: "fair"; case .serious: "serious"; case .critical: "critical"; @unknown default: "unknown" }
        let battery = UIDevice.current.batteryLevel
        if let renderer {
            let pictures = renderer.pictureMemory
            Meters.say(String(format: "pictures %.0f MB, of them parts %.0f MB, in %@: ", pictures.all, pictures.parts, place) + renderer.partNames.joined(separator: ", "))
        }
        Meters.say("minute \(minute): \(numbers.text), "
            + String(format: "%.1f million instructions and %.1f million cycles a frame, footprint %.0f MB, at most %.0f MB, graphics %.0f MB, ",
                     (work.instructions - lastWork.instructions) / count, (work.cycles - lastWork.cycles) / count, footprint.now, footprint.peak, Meters.graphicsMemory)
            + "heat \(heat)" + (battery < 0 ? "" : String(format: ", battery %.0f%%", battery * 100)) + (info.isLowPowerModeEnabled ? ", LOW POWER MODE" : ""))
        (numbers, lastWork) = (Numbers(), work)
    }

    private func finish() -> Never {
        for place in order { Meters.say("\(place): \(places[place]!.text)") }
        for (title, list) in [("longest waits for a frame", hitches), ("longest work on the main thread", slow)] {
            Meters.say("\(title), \(list.count) in all:")
            for one in list.sorted(by: { $0.seconds > $1.seconds }).prefix(40) {
                Meters.say(String(format: "  %.1f ms at %.1f s in \(one.place): ", one.seconds * 1000, one.at) + one.story)
            }
        }
        // In order of time, to see what they gather around.
        Meters.say("all: " + hitches.map { String(format: "%.2f:%.0f", $0.at, $0.seconds * 1000) }.joined(separator: " "))
        // Several late ones in a row, which is when somebody sees it.
        var bursts: [[Double]] = []
        for one in hitches where one.seconds < 0.03 {
            if let last = bursts.last?.last, one.at - last < 0.06 { bursts[bursts.count - 1].append(one.at) } else { bursts.append([one.at]) }
        }
        Meters.say("pictures left out: \(Meters.skips)")
        Meters.say(Meters.screenReport(rate: 120))
        Meters.say("bursts: " + bursts.filter { $0.count >= 5 }.map { String(format: "%.2f:\($0.count)", $0[0]) }.joined(separator: " "))
        Meters.say("cards: " + comings.joined(separator: " "))
        for (name, count) in shown.sorted(by: { $0.key < $1.key }) { Meters.say("\(name): \(count.missed) late of \(count.frames)") }
        Meters.say("soak finished")
        exit(0)
    }
}
#endif
