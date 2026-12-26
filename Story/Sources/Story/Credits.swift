import Foundation
import GameCore
import Puppets
import Scenery

/// A few words over a scene, for the app to set in its own letters.
public struct StoryCard: Sendable, Equatable {
    public var title: String
    public var lines: [String]
}

/// After the message: a spark of gold goes down through her own mountain, past everything that she dug, to the bowl that is whole again.
/// Then the village, with everyone who came home.
struct Credits: Act {
    /// The music changes hands every 15 seconds on the way down, and everyone joins in at the bowl.
    private static let leaves = 3.0, arrives = 60.5, rises = 78.0, home = 119.0
    /// The rest of the mountain is loaded on the way, from where the eye is.
    let sets: Set<SceneName> = [.common, .extras, .village]
    let end: Double? = Self.home
    let skip: Double? = Self.home - 0.6
    let cues: [(time: Double, cue: StoryCue)] = [(0.1, .music("music_credits")), (117, .quiet(2))]

    private var backdrop: Backdrop
    /// Its animals live on as the eye passes them.
    private var game: Game
    private var cast = Cast()
    private var watcher: Lead
    private var cat: Hopper?
    private let feet: Vec2
    /// The column in each row, for the eye and for the spark.
    private let path, way: [Float]
    private var now = 0.0

    init(_ game: Game, _ scenery: Scenery, _ sheets: [SceneName: PartSheet]) {
        backdrop = Backdrop(game, scenery, sheets, sets: Set(SceneName.allCases))
        self.game = game
        feet = game.player.position
        let steps = Self.way(through: game.world)
        (path, way) = (Self.smooth(steps, 9), Self.smooth(steps, 1))
        watcher = Lead(game.player, x: Double(Finale.watcher.x), y: Double(Finale.watcher.y))
        if Layer.allCases.contains(where: { game.progress.finds.contains(.elara($0)) }) { cat = Hopper(at: Double(Finale.cat.x), y: Double(Finale.cat.y)) }
    }

    // MARK: The way down

    /// The column the spark takes in each row: through what she dug and through the caves, and through rock only where it must.
    static func way(through world: World) -> [Float] {
        let fresh = world.asNew, columns = 2..<(world.width - 2), far = 4
        var cost = [Float](repeating: 0, count: world.width), from: [[Int]] = []
        for y in 0..<min(world.height, World.mountainHeight) {
            var next = cost, back = Array(0..<world.width)
            for x in columns {
                var best = Float.infinity
                for old in max(columns.lowerBound, x - far)...min(columns.upperBound - 1, x + far) {
                    let sum = cost[old] + 0.5 * Float(abs(old - x))
                    if sum < best { (best, back[x]) = (sum, old) }
                }
                next[x] = best + (world.isSolid(x, y) ? 3 : fresh.isSolid(x, y) ? 0 : 0.5)
                    // Near the sides the rest of the picture is hidden behind the edge of the mountain.
                    + 0.1 * max(0, abs(Float(x) - 19.5) - 8)
            }
            cost = next
            from.append(back)
        }
        var x = columns.min { cost[$0] < cost[$1] }!
        return from.reversed().map { back in
            defer { x = back[x] }
            return Float(x) + 0.5
        }.reversed()
    }

    /// The same way with its turns rounded off, `width` rows to each side. Twice, so that it has no corners.
    static func smooth(_ way: [Float], _ width: Int) -> [Float] {
        (0..<2).reduce(way) { way, _ in
            way.indices.map { y in
                let near = way[max(0, y - width)...min(way.count - 1, y + width)]
                return near.reduce(0, +) / Float(near.count)
            }
        }
    }

    private static let stops: [(time: Double, row: Double)] = [(leaves, -2.6), (15, 58), (30, 128), (45, 206), (57, 286), (arrives, Double(Finale.heart.y) - 0.9)]

    /// The row the eye is at. It goes through the stops without ever stopping at one.
    static func row(at time: Double) -> Float {
        guard time > stops[0].time else { return Float(stops[0].row) }
        guard let next = stops.firstIndex(where: { $0.time > time }) else { return Float(stops.last!.row) }
        func slope(_ i: Int) -> Double { i == 0 || i == stops.count - 1 ? 0 : (stops[i + 1].row - stops[i - 1].row) / (stops[i + 1].time - stops[i - 1].time) }
        let (a, b) = (stops[next - 1], stops[next]), length = b.time - a.time, t = (time - a.time) / length
        let (s, u) = (slope(next - 1) * length, slope(next) * length)
        return Float(a.row + t * (s + t * (3 * (b.row - a.row) - 2 * s - u + t * (2 * (a.row - b.row) + s + u))))
    }

    private func column(_ path: [Float], _ row: Float) -> Float {
        let y = min(max(row, 0), Float(path.count - 2)), i = Int(y)
        return mix(path[i], path[i + 1], y - Float(i))
    }

    func eye(at t: Double) -> SIMD2<Float> {
        let row = Self.row(at: t)
        return SIMD2(mix(column(path, row), Finale.heart.x, ease(t, 54, Self.arrives)), row)
    }

    /// The spark flies a little ahead, and never quite straight.
    func spark(at t: Double) -> SIMD2<Float> {
        let row = Self.row(at: t) + 0.8 + 0.6 * sin(Float(t) * 1.3), above = ease(t, Self.leaves, Self.leaves + 2)
        // On a tight turn it stays where the eye can follow.
        let middle = eye(at: t).x, off = column(way, row + 0.5) - middle
        let goal = SIMD2(middle + 3 * tanh(off / 3) + 0.2 * sin(Float(t) * 2.3) + (1 - above) * 1.4 * sin(Float(t) * 1.7), row)
        return mix(goal, Finale.heart, ease(t, 58.5, 61.5))
    }

    // MARK: Each moment

    mutating func update(_ dt: Double, at time: Double) {
        now = time
        if time < Self.rises {
            let eye = eye(at: time), place = Vec2(Double(eye.x), Double(max(eye.y, 0)))
            backdrop.scenery.update(game.world, player: SIMD2(eye.x, max(eye.y, 0)), speed: 0, elapsed: Float(dt))
            game.passAnimals(around: place, dt)
            cast.update(dt, game, position: place, input: Input(), events: [], reach: Vec2(5, 12))
            if time > 50 {
                watcher.update(dt, x: Double(Finale.watcher.x), y: Double(Finale.watcher.y), look: -1, facing: 1)
                cat?.update(dt, looksAt: Finale.watcher)
            }
        } else {
            let x = Double(shot(at: time, SIMD2(440, 956)).middle.x)
            backdrop.scenery.update(game.world, player: SIMD2(Float(x), 0), speed: 0, elapsed: Float(dt))
            cast.update(dt, game, position: feet, input: Input(), events: [], reach: Vec2(40, 14), seen: (x - 12)...(x + 12))
        }
    }

    mutating func close(at time: Double) {}

    /// Nothing on the way has to have happened, so a skip can go straight home.
    mutating func jump(to time: Double) -> Bool {
        cast = Cast()
        update(1.0 / 60, at: time)
        return true
    }

    /// The village, from when the eye rests on the bowl, or as soon as she skips.
    func nextRow(at time: Double) -> Float? { time > 64 ? Float(feet.y) : nil }

    func shot(at t: Double, _ screen: SIMD2<Float>) -> Shot {
        guard t >= Self.rises else {
            let eye = eye(at: t)
            let ride = Shot(eye.x, eye.y, 8.8, 10), hall = Shot(Finale.heart.x, Finale.heart.y - 0.9, 13, 10)
            return ride.to(hall, ease(t, 57, 64)).to(Shot(Finale.heart.x, Finale.heart.y - 0.6, 9.5, 8), ease(t, 65, Self.rises))
        }
        // Along the whole street, and it ends where she stands.
        let far: Float = feet.x < 20 ? 70 : -32
        let start = Shot(far, -2.7, 9.6, 8, up: 0.4), rest = Shot(Float(feet.x), -2.7, 9.6, 8, up: 0.4)
        return start.to(rest, ease(t, Self.rises - 6, 113)).to(.play(feet, screen), ease(t, 112, Self.home - 1))
    }

    func frame(at t: Double, _ screen: SIMD2<Float>) -> StoryFrame {
        let (view, tile) = shot(at: t, screen).camera(screen)
        var frame = StoryFrame(view: view, tile: tile, map: backdrop.map(view, t), lamps: [], scenery: backdrop.mountain(game, view, t), figures: cast.figures, time: t)
        var own: [Lamp] = []
        if t < Self.rises {
            // Only the animals: she is not in the caves.
            if !frame.figures.isEmpty { frame.figures.removeLast() }
            if t > 50 {
                if let cat = cat?.figure(at: t) { frame.figures.append(cat) }
                frame.figures.append(watcher.figure)
                own.append(watcher.lamp)
            }
            let shines = 1 - ease(t, 61, 62.5)
            if shines > 0 {
                own.insert(Lamp(position: spark(at: t), radius: 15, strength: shines), at: 0)
                frame.scenery.batch(.common, inFront: true) { addSpark(t, shines, to: &$0) }
            }
            own.append(Lamp(position: Finale.heart, radius: 8, strength: 0.8 * ease(t, 55, 62)))
        } else {
            own.append(Lamp(position: SIMD2<Float>(cast.miner.lamp), radius: 5.4, strength: Float(cast.miner.lampBrightness)))
        }
        frame.lamps = Backdrop.lamps(own, frame.scenery, view)
        frame.veil = max(1 - ease(t, 0, 0.8), blink(t, at: Self.rises, 0.6))
        if let (card, strength) = card(at: t) { (frame.card, frame.cardStrength) = (card, strength) }
        return frame
    }

    private func addSpark(_ t: Double, _ strength: Float, to list: inout [PartInstance]) {
        guard let glint = backdrop.common.parts["glint"] else { return }
        for i in (0..<14).reversed() {
            let age = Double(i) * 0.055, along = Float(i) / 14
            var place = spark(at: t - age)
            // What it loses on the way drifts off to the sides.
            place += SIMD2((roll(i, 3) - 0.5) * 0.7 * along, (roll(i, 4) - 0.5) * 0.4 * along)
            var part = PartInstance(glint, backdrop.common, at: place, scale: (i == 0 ? 1.1 : 0.55) * (1 - along) * (0.85 + 0.15 * sin(Float(t) * 9 + Float(i))), angle: Float(t) * 1.4 + Float(i))
            part.opacity = strength * (1 - along)
            list.append(part)
        }
    }

    // MARK: The words

    /// Whoever has not found Finn is not told about him, not even here.
    static func cards(withFinn: Bool) -> [(start: Double, end: Double, card: StoryCard)] {
        let ride = zip(Layer.allCases, [(7.5, 14.0), (17.0, 24.5), (32, 39.5), (43.5, 49), (50.5, 56)]).map { layer, time in
            (time.0, time.1, StoryCard(title: layer.name, lines: Place.allCases.filter { $0.layer == layer }.map(\.name)))
        }
        let names = Repair.allCases.map(\.signature), groups = stride(from: 0, to: names.count, by: 7).map { Array(names[$0..<min($0 + 7, names.count)]) }
        let village = groups.enumerated().map { i, names in
            (80.5 + 10 * Double(i), 89 + 10 * Double(i), StoryCard(title: i == 0 ? "Home again" : "And with them", lines: names))
        }
        let elara = StoryCard(title: "Elara", lines: ["who was always one cave ahead"])
        let small = withFinn ? [(63, 69, elara), (70.5, 76.5, StoryCard(title: "Finn", lines: ["who is still too small to help"]))] : [(65, 74, elara)]
        return [(1.0, 6.0, StoryCard(title: "Kinmyaku", lines: ["A vein of gold"]))] + ride + small + village + [(112, 117.5, StoryCard(title: "Thank you", lines: ["for bringing the light home"]))]
    }

    private func card(at t: Double) -> (StoryCard, Float)? {
        guard let now = Self.cards(withFinn: game.progress.finds.contains(.finn)).first(where: { t > $0.start && t < $0.end }) else { return nil }
        return (now.card, ease(t, now.start, now.start + 0.7) * (1 - ease(t, now.end - 0.7, now.end)))
    }
}

extension Layer {
    var name: String {
        switch self {
        case .cedarRoots: "Cedar Roots"
        case .fireAndIce: "Fire and Ice"
        case .roseCity: "Rose City"
        case .redEarth: "Red Earth"
        case .edgeOfTheSea: "Edge of the Sea"
        }
    }
}

extension Place {
    var name: String { self == .rapaNui ? "Rapa Nui" : rawValue.capitalized }
}

extension Repair {
    /// They all sign the notes on their doors.
    var signature: String { String(lines.note.split(separator: " ").last ?? "") }
}
