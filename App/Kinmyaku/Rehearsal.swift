#if DEBUG || MEASURE
import Foundation
import GameCore

/// A game at any point of the way, and a first trip that plays itself, for looking at things in the simulator:
/// `-seed 7 -x 23 -gold 4 -coins 60 -mended 3 -reached 6,1 -ropes 2 -pack copper,5,gold,1` and `-trip 1`,
/// which needs a mountain without a cave under the hatch. `-warp finn` goes to where he can be heard, `-warp ended` has
/// everything found, `-faints 3` has the village offer help, `-hold left` keeps
/// the stick there, `-hold door` with `-warp finns_doors` goes in, to the end and back out, `-hold bells` with `-warp bell_hall` listens and rings, and `-dig 90` begins after so many seconds of digging with the best tools.
@MainActor
final class Rehearsal {
    private(set) static var current: Rehearsal?

    /// Changes a new game as the launch arguments ask.
    static func game(_ game: Game) -> Game {
        let asked = UserDefaults.standard
        if asked.bool(forKey: "trip") || asked.object(forKey: "hold") != nil { current = Rehearsal() }
        let warps = ["finn": Warp.beforeFinn, "jars": .finnsJars, "ended": .afterTheEnding]
        // A place under the street goes by the name of its file: `-warp tide_cave`.
        let game = asked.string(forKey: "warp").flatMap { name in (warps[name] ?? SidePlace(rawValue: name).map(Warp.place))?.game(seed: game.world.seed) } ?? game
        func words(_ key: String) -> [String] { asked.string(forKey: key)?.split(separator: ",").map(String.init) ?? [] }
        let data = try! JSONEncoder().encode(game)
        var text = try! JSONSerialization.jsonObject(with: data) as! [String: Any]
        var progress = text["progress"] as! [String: Any], player = text["player"] as! [String: Any]
        for key in ["gold", "coins", "ropes"] where asked.object(forKey: key) != nil { progress[key] = asked.integer(forKey: key) }
        if asked.object(forKey: "mended") != nil { progress["repairs"] = Repair.allCases.prefix(asked.integer(forKey: "mended")).map(\.rawValue) }
        if asked.object(forKey: "reached") != nil { progress["reached"] = [0] + words("reached").compactMap(Int.init) }
        if asked.object(forKey: "pack") != nil { progress["pack"] = words("pack").map { Int($0).map { $0 as Any } ?? $0 } }
        if asked.object(forKey: "faints") != nil { progress["savedAssist"] = ["faints": asked.integer(forKey: "faints")] }
        var spot = player["position"] as! [String: Any]
        for key in ["x", "y"] where asked.object(forKey: key) != nil { spot[key] = asked.double(forKey: key) }
        // A launch argument cannot be negative, so `-west 36` is 36 to the left of the mountain.
        if asked.object(forKey: "west") != nil { spot["x"] = -asked.double(forKey: "west") }
        player["position"] = spot
        let digTime = asked.double(forKey: "dig")
        if digTime > 0 { progress["levels"] = Tool.allCases.flatMap { [$0.rawValue, $0.prices.count] as [Any] } }
        (text["progress"], text["player"]) = (progress, player)
        var new = try! JSONDecoder().decode(Game.self, from: JSONSerialization.data(withJSONObject: text))
        for step in 0..<Int(digTime / Game.step) {
            let time = Double(step) * Game.step, side = time.truncatingRemainder(dividingBy: 14) < 7 ? 1.0 : -1
            _ = new.advance(time.truncatingRemainder(dividingBy: 3) < 1.4 ? Input(move: Vec2(0, 1)) : Input(move: Vec2(side, 0), swing: true))
        }
        return new
    }

    // MARK: The first trip

    enum Leg: Int, CaseIterable { case look, hatch, down, right, left, back, up, shop, sell, door, mend, end }
    private(set) var leg = Leg.look
    private var age = 0.0, tour = DoorTour(), ringer = BellRinger()

    private func goOn() {
        (leg, age) = (Leg(rawValue: leg.rawValue + 1)!, 0)
        print("trip: \(leg)")
    }

    private func walk(_ game: Game, to x: Double) -> Input? {
        let away = x - game.player.position.x
        return abs(away) < 0.12 ? nil : Input(move: Vec2((away < 0 ? -1 : 1) * min(1, 0.45 + abs(away)), 0))
    }

    /// What her hands do in a step: down through the hatch to the first three gold, up again, sell, and mend the lanterns.
    func input(_ session: GameSession) -> Input {
        age += Game.step
        if UserDefaults.standard.string(forKey: "hold") == "door" { return tour.input(session) }
        if UserDefaults.standard.string(forKey: "hold") == "bells" { return ringer.input(session) }
        if let held = UserDefaults.standard.string(forKey: "hold") { return age < 3 ? Input() : Input(move: Vec2(held == "left" ? -1 : 1, 0)) }
        let game = session.game, player = game.player
        switch leg {
        case .look: if age > 6 { goOn() }
        case .hatch: if let step = walk(game, to: 12.5) { return step } else { goOn() }
        case .down: if player.position.y > 6.9 { goOn() } else { return Input(move: Vec2(0, 1)) }
        case .right: if player.position.x > 13.4 { goOn() } else { return Input(move: Vec2(1, 0)) }
        case .left: if player.position.x < 10.6 { goOn() } else { return Input(move: Vec2(-1, 0)) }
        case .back: if let step = walk(game, to: 12.5) { return step } else { goOn() }
        case .up:
            if game.isAtSurface, player.grounded { goOn() } else { return Input(move: Vec2(player.position.y < 0.3 ? -0.8 : 0.8, 0), jump: age.truncatingRemainder(dividingBy: 0.42) < 0.3) }
        case .shop: if let step = walk(game, to: World.shop) { return step } else if age > 5 { session.act(.shop); goOn() }
        case .sell: break
        case .door:
            if session.offers.contains(where: { $0.act == .mend(.lanterns) }) { if age > 5 { session.act(.mend(.lanterns)); goOn() } } else { age = 0; return Input(move: Vec2(0.6, 0)) }
        case .mend: if age > 6 { goOn() }
        case .end: break
        }
        return Input()
    }

    /// Once a frame. A menu stops the steps, but not the clock.
    func look(at session: GameSession, elapsed: Double) {
        guard leg == .sell else { return }
        age += elapsed
        if age > 6 { session.close(); goOn() }
    }
}

/// From the hall through Finn's Door to what lies at its end, and back.
@MainActor
struct DoorTour {
    private var time = 0.0, since: Double?

    mutating func input(_ session: GameSession) -> Input {
        guard session.screen == .play else { return Input() }
        time += Game.step
        let isDone = session.game.progress.finds.contains(.pebble), isInside = session.game.sidePlace == .finnsDoors
        let door = session.offers.first { if case .enter(let doorway) = $0.act { isInside || doorway == .into(.finnsDoors) } else { false } }
        // Long enough to read what the door says.
        if let door, isInside == isDone {
            let start = since ?? time
            since = start
            if time - start > 2 {
                since = nil
                session.act(door.act)
            }
            return Input()
        }
        since = nil
        if isDone, !isInside { return Input() }
        // The door opens behind her when she runs past.
        if !isInside, session.game.isFinnsWayOpen {
            let away = Double(Game.finnsWay.x) + 0.5 - session.game.player.position.x
            return abs(away) < 0.2 ? Input() : Input(move: Vec2((away < 0 ? -1 : 1) * min(1, 0.4 + abs(away) / 3), 0))
        }
        if isDone {
            let away = Double(SidePlace.finnsDoors.doorways[0].x) + 0.5 - session.game.player.position.x
            return abs(away) < 0.2 ? Input() : Input(move: Vec2((away < 0 ? -1 : 1) * min(1, 0.4 + abs(away) / 3), 0))
        }
        return time < 2 ? Input() : Input(move: Vec2(1, 0))
    }
}

/// Listens in each of the three halls, knocks the bells in the same order, and drops through the floor that opens.
@MainActor
struct BellRinger {
    private var time = 0.0, since: Double?, hall = 0, listensUntil = 5.0, knockedAt = -9.0

    mutating func input(_ session: GameSession) -> Input {
        guard session.screen == .play else { return Input() }
        time += Game.step
        let game = session.game, place = SidePlace.bellHall, songs = place.songs, sung = game.sung(in: place), player = game.player
        if sung != hall { (hall, listensUntil) = (sung, .infinity) }
        // Down through the floor of the hall that is done.
        if sung > 0, sung < songs.count, player.position.y < Double(songs[sung - 1].stone.y) + 1.5 {
            return walk(to: Double(songs[sung - 1].floor[0].x) + 1, player)
        }
        guard sung < songs.count else { return Input() }
        if listensUntil == .infinity { if player.grounded { listensUntil = time + 6 } }
        guard time > listensUntil else { return Input() }
        let song = songs[sung], bell = song.bells[song.phrase[game.songNote(in: place)]]
        if game.nearBell == bell, abs(player.position.x - Double(bell.x) - 0.5) < 0.5 {
            // One knock, and then a moment for the note.
            if time - knockedAt > 0.7 { knockedAt = time; return Input(swing: true) }
            return Input()
        }
        return walk(to: Double(bell.x) + 0.5, player)
    }

    /// With a jump wherever something is in the way.
    private mutating func walk(to x: Double, _ player: Player) -> Input {
        let away = x - player.position.x
        guard abs(away) > 0.15 else { since = nil; return Input() }
        let isStuck = abs(player.velocity.x) < 0.3
        since = isStuck ? since ?? time : player.grounded ? nil : since
        return Input(move: Vec2((away < 0 ? -1 : 1) * min(1, 0.45 + abs(away)), 0), jump: since.map { (time - $0).truncatingRemainder(dividingBy: 0.8) > 0.2 } ?? false)
    }
}
#endif
