#if DEBUG || MEASURE
import CryptoKit
import Foundation
import GameCore

/// Ends the game as the system does, without a word, in the middle of something, and tells what came back at the next start:
/// `-leave dig`, and then `-leave back`. The saved game is in a folder of its own, which no slot uses. `-leave home` only
/// plays on, so that the app can be sent to the background first.
@MainActor
final class Leaving {
    enum Moment: String { case dig, fall, lift, scene, page, spring, kiln, tide, door, bells, home, back }
    private(set) static var current: Leaving?
    static let slot = 5

    private let moment: Moment
    private var age = 0.0, since: Double?, isDone = false, tour = DoorTour(), ringer = BellRinger()

    private init(_ moment: Moment) { self.moment = moment }

    static func session() -> GameSession? {
        guard let moment = UserDefaults.standard.string(forKey: "leave").flatMap(Moment.init) else { return nil }
        current = Leaving(moment)
        let slots = GameSession.slots
        if moment != .back {
            try? FileManager.default.removeItem(at: slots.folder(of: slot))
            slots.defaults?.removeObject(forKey: GameSession.sceneKey(slot: slot))
            let start: Game = switch moment {
            case .spring: Warp.place(.hotSpring).game()!
            case .kiln: Warp.place(.climbingKiln).game()!
            case .tide: Warp.place(.tideCave).game()!
            case .bells: Warp.place(.bellHall).game()!
            case .door: Warp.place(.finnsDoors).game()!
            case .lift: Measurement.game(World(seed: 7), at: Vec2(10.5, 0), hasTools: true)
            default: Warp.stop(.roseCity).game()!
            }
            try! slots.store(slot).save(start)
        }
        return GameSession.session(slot: slot, sound: SoundPlayer())
    }

    func input(_ session: GameSession) -> Input {
        guard session.screen == .play, moment != .back else { return Input() }
        if moment == .door { return tour.input(session) }
        if moment == .bells { return ringer.input(session) }
        let time = age.truncatingRemainder(dividingBy: 4)
        // Down and to the side, and now and then a jump.
        return time < 1.6 ? Input(move: Vec2(0, 1)) : Input(move: Vec2(age.truncatingRemainder(dividingBy: 16) < 8 ? 1 : -1, 0), jump: time > 3, swing: time < 3)
    }

    /// Once a frame.
    func look(at session: GameSession, elapsed: Double) {
        guard !isDone else { return }
        if session.screen == .title, age == 0 {
            if moment == .back {
                isDone = true
                session.start()
                Meters.say("back:  " + Self.state(session))
                Meters.say("leaving finished")
                exit(0)
            }
            session.start()
        }
        age += elapsed
        let player = session.game.player
        // What has to be so when it ends, and for how long.
        let (isSo, seconds): (Bool, Double) = switch moment {
        case .dig: (session.screen == .play && age > 10.1 && player.grounded && session.game.digTarget(input(session)) != nil, 0)
        case .spring, .kiln, .tide: (session.screen == .play && age > 9.3, 0)
        case .fall: (session.screen == .play && age > 9.3 && !player.grounded && player.velocity.y > 8, 0)
        case .lift: (session.screen == .riding, 0.6)
        case .scene: (session.story != nil && age > 5, 3)
        case .page: (session.screen == .map, 3)
        case .door: (session.screen == .play && session.game.sidePlace == .finnsDoors, 4.7)
        // In the middle of the second phrase.
        case .bells: (session.game.sung(in: .bellHall) == 1 && session.game.songNote(in: .bellHall) == 2, 0.3)
        case .home, .back: (false, 0)
        }
        if age > 5, !isSo, session.screen == .play {
            if moment == .lift, session.game.isAtSurface { session.openLift(); session.ride(to: .redEarth) }
            if moment == .scene { session.perform(.nursery) }
            if moment == .page { session.pause(); session.open(.map) }
        }
        if moment == .home, Int(age * 4) != Int((age - elapsed) * 4) { Meters.say("home:  " + Self.state(session)) }
        since = isSo ? since ?? age : nil
        if let since, age - since >= seconds {
            Meters.say("left:  \(moment), " + Self.state(session))
            kill(getpid(), SIGKILL)
        }
    }

    func phase(_ name: String, _ session: GameSession) { Meters.say("phase: \(name), " + Self.state(session)) }

    /// Everything that somebody would miss.
    private static func state(_ session: GameSession) -> String {
        let game = session.game, coder = JSONEncoder()
        coder.outputFormatting = .sortedKeys
        func short(_ value: some Encodable) -> String {
            SHA256.hash(data: (try? coder.encode(value)) ?? Data()).prefix(3).map { String(format: "%02x", $0) }.joined()
        }
        let pack = game.progress.pack.map { "\($0.key) \($0.value)" }.sorted().joined(separator: " ")
        return String(format: "time %.2f, at %.2f %.2f, lamp %.1f, hearts \(game.player.health), coins \(game.progress.coins), gold \(game.progress.gold), pack [\(pack)], mountain \(short(game.world)), screen \(session.screen) \(session.story.map { "\($0.scene)" } ?? "")",
                      game.time, game.player.position.x, game.player.position.y, game.player.lampLeft)
    }
}
#endif
