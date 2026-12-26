@testable import GameCore

/// Plays the whole climb from the first swing to the shrine, to learn when everything arrives. It walks the real mountain with the real
/// prices, tools and lamp, but a tile at a time. It knows only what its lamp has shown it.
struct PacePlayer {
    /// The numbers are guesses about people, and everything in minutes depends on them. What comes before what depends on them far less.
    struct Style: Sendable {
        /// How much longer everything takes than for somebody who never hesitates.
        var hands: Double
        /// Seconds for a stop in the village, a purchase, a repair with its scene, something found or reached, and a hand-made room.
        var visit: Double, purchase: Double, mending: Double, card: Double, puzzle: Double
        /// How far the choice of where to dig can be from the best one, from 0 to 1, and the light that is left when they turn back.
        var whim: Double, caution: Double

        /// Somebody who has played before, and a new player who looks around, reads everything and gets lost at times.
        static let sure = Style(hands: 1.5, visit: 20, purchase: 8, mending: 20, card: 8, puzzle: 60, whim: 0, caution: 0)
        static let new = Style(hands: 2.2, visit: 50, purchase: 15, mending: 30, card: 15, puzzle: 150, whim: 0.7, caution: 0.2)
    }
    static let opening = 90.0

    /// Something new, and when it came, in seconds of play.
    struct News { let time: Double, what: String }

    private(set) var world: World
    private(set) var progress = Progress()
    private(set) var time = Self.opening
    private(set) var news: [News] = []
    /// Coins in hand after each stop in the village, with the time.
    private(set) var purse: [(time: Double, coins: Int, gold: Int, depth: Int)] = []
    private(set) var leaves = 0, trips = 0, longestClimb = 0.0, earned = 0
    /// Tools that this player leaves in the shop, to see who would miss them.
    var refused: Set<Tool> = [], mostLevels = 9
    private var seen: [Bool], deepestSeen = 0
    private var place = Cell(9, -1), lamp = 0.0, hasSent = false
    private let style: Style
    private var random: SplitMix64
    private var climbs: [Int: Double] = [:]

    init(seed: UInt64, style: Style = .sure) {
        self.style = style
        random = SplitMix64(seed: seed)
        world = World(seed: seed)
        seen = Array(repeating: false, count: world.width * World.mountainHeight)
    }

    private func hasSeen(_ x: Int, _ y: Int) -> Bool { y < 0 || y >= World.mountainHeight || seen[y * world.width + x] }

    mutating func play(hours: Double) {
        while !progress.isFinished, time < hours * 3600 { trip() }
    }

    // MARK: A trip

    private mutating func trip() {
        shop()
        trips += 1
        (lamp, hasSent) = (progress.lampSeconds, false)
        let stop = bestStop()
        place = stop == .village ? Cell(9, -1) : Cell(World.landing.lowerBound + 1, stop.floor - 1)
        time += stop == .village ? 3 : 8
        look()
        let start = time
        while lamp > max(wayHome() * 1.3 + 8, style.caution * progress.lampSeconds), time - start < 1500 {
            if progress.isPackFull {
                guard progress.repairs.contains(.storehouse), !hasSent else { break }
                hasSent = true
                earned += progress.unloadPack()
            }
            guard step() else { break }
        }
        goHome()
    }

    private mutating func shop() {
        time += style.visit
        earned += progress.unloadPack()
        // Everything that can be paid for, in the order that the village asks for it.
        while true {
            let game = { var game = Game(world: World(width: 3, height: 3)); game.progress = progress; return game }()
            let goals = game.goals
            var isDone = true
            for goal in goals {
                switch goal {
                case .mend(let repair, _):
                    if progress.make(repair) { time += style.mending; tell("mended \(repair)"); isDone = false }
                case .tool(let tool, _):
                    guard !refused.contains(tool), progress.level(tool) < mostLevels else { continue }
                    if progress.buy(tool) { time += style.purchase; tell("\(tool) \(progress.level(tool))"); isDone = false }
                }
            }
            for tool in refused where goals.contains(where: { if case .tool(tool, _) = $0 { true } else { false } }) {
                // Something else may still be worth having.
                for other in Tool.allCases where !refused.contains(other) && progress.buy(other) { time += style.purchase; tell("\(other) \(progress.level(other))"); isDone = false }
            }
            if isDone { break }
        }
        if progress.isRocketForSale, progress.buyRocket() {
            time += style.purchase
            tell("rocket")
            // Up to what glitters over the village.
            world.hidden.removeAll { $0.find == .treasure(.mendedCup) }
            progress.finds.insert(.treasure(.mendedCup))
            time += style.puzzle / 2 + style.card
            tell("found \(Find.treasure(.mendedCup))")
        }
        // Coins that nothing else is waiting for.
        while progress.hasRocket || progress.coins > 9000, Tool.allCases.allSatisfy({ progress.price($0) == nil || refused.contains($0) }), progress.buyLeaf() {
            leaves += 1
            for repair in Repair.allCases where progress.make(repair) { time += style.mending; tell("mended \(repair)") }
        }
        purse.append((time, progress.coins, progress.gold, deepest))
        // A rope, once it costs little beside what is next.
        let next = Tool.allCases.compactMap(progress.price).min() ?? 500
        if progress.ropes == 0, next >= 150, progress.coins >= Progress.ropePrice { progress.buyRope() }
    }

    /// Where there is most left that this pickaxe can dig.
    private func bestStop() -> LiftStop {
        guard progress.repairs.contains(.lift) else { return .village }
        return progress.reached.filter { $0 != .seam && world.hasLanding($0) }.max { promise(of: $0) < promise(of: $1) } ?? .village
    }

    private func promise(of stop: LiftStop) -> Double {
        let rows = stop.row..<min(stop.row + 32, Layer.rows * Layer.allCases.count)
        // The deeper dark calls most.
        let dark = rows.reduce(0) { sum, y in sum + (0..<world.width).count { !hasSeen($0, y) } }
        var worth = stop.row >= deepest - 32 ? Double(dark) / Double(rows.count * world.width) * (200 + Double(stop.row) * 4) : 0
        for y in rows { for x in 0..<world.width {
            let tile = world[x, y]
            guard let ore = tile.ore, tile.material.requiredPickaxe <= progress.level(.pickaxe) else { continue }
            worth += value(ore, y) * 0.3
        } }
        return worth
    }

    private var deepest: Int { progress.reached.map(\.row).max()! }

    /// Goes to the best thing in sight, or on into the dark.
    private mutating func step() -> Bool {
        let paths = paths(rows: max(-1, place.y - 16)...(place.y + 18))
        let finds = world.hidden.filter(canHave)
        var best = (score: 0.0, cell: place)
        for (index, cost) in paths.cost.enumerated() where cost < lamp {
            let cell = paths.cell(index)
            var gain = 0.0
            if hasSeen(cell.x, cell.y), let ore = world[cell.x, cell.y].ore { gain = value(ore, cell.y) }
            for find in finds where find.cell == cell && hasSeen(cell.x, cell.y) { gain += 8 * worth(cell.y) }
            for stash in world.stashes where stash.cell == cell && hasSeen(cell.x, cell.y) { gain += 3 * worth(cell.y) }
            var spent = cost
            if gain == 0, (cell.x + cell.y) % 3 == 0 {
                let dark = darkTiles(around: cell)
                gain = Double(dark) * 0.07 * worth(cell.y) * (cell.y > deepestSeen ? 1.6 : 1)
                spent += Double(dark) * 0.07 * 3
            }
            guard gain > 0 else { continue }
            let score = gain / (spent + 1.5) * (1 - style.whim * random.unit())
            if score > best.score { best = (score, cell) }
        }
        guard best.cell != place else { return false }
        walk(to: best.cell, paths)
        return true
    }

    private func canHave(_ find: HiddenFind) -> Bool { world.isWithinReach(find, of: progress) }

    /// What one piece is worth to somebody who digs in this row, and what a certain piece is.
    private func worth(_ y: Int) -> Double { [9.0, 17, 30, 70, 130][Layer.at(depth: y).rawValue] }
    private func value(_ ore: Ore, _ y: Int) -> Double {
        if ore == .gold {
            let missing = Repair.allCases.filter { !progress.repairs.contains($0) }.reduce(0) { $0 + $1.gold }
            let isWanted = progress.gold + progress.pack[.gold, default: 0] < missing
            return isWanted ? worth(y) * 1.6 : 0.1
        }
        let isRich = Tool.allCases.allSatisfy { progress.price($0) == nil || refused.contains($0) || progress.level($0) >= mostLevels } && progress.hasRocket
        return progress.isPackFull ? 0 : Double(progress.value(of: ore)) * (isRich ? 0.1 : 1)
    }

    private func darkTiles(around cell: Cell) -> Int {
        let reach = Int(progress.lampRadius)
        var count = 0
        for y in (cell.y - reach)...(cell.y + reach) where y > 0 && y < Layer.rows * Layer.allCases.count {
            for x in max(0, cell.x - reach)...min(world.width - 1, cell.x + reach) where !hasSeen(x, y) { count += 1 }
        }
        return count
    }

    private mutating func look() {
        let reach = Int(progress.lampRadius)
        deepestSeen = max(deepestSeen, place.y + reach)
        for y in max(0, place.y - reach)...min(World.mountainHeight - 1, max(0, place.y + reach)) {
            for x in max(0, place.x - reach)...min(world.width - 1, place.x + reach) { seen[y * world.width + x] = true }
        }
    }

    // MARK: Moving

    private mutating func pass(_ seconds: Double) { time += seconds; lamp -= seconds }

    /// Tiles a second up a shaft, from the real game.
    private mutating func climbSpeed() -> Double {
        let key = progress.level(.boots)
        if let known = climbs[key] { return known }
        var shaft = World(width: 9, height: 90, fill: .soil)
        for y in 0..<80 { shaft[4, y] = Tile(.air) }
        var game = Game(world: shaft)
        game.progress = progress
        game.player.position = Vec2(4.5, 80)
        for index in 0..<Int(4 / Game.step) { _ = game.advance(Input(move: Vec2(0.4, 0), jump: index % 40 < 30)) }
        let speed = max(1, (80 - game.player.position.y) / 4)
        climbs[key] = speed
        return speed
    }

    private var climb: Double { climbs[progress.level(.boots)]! * (progress.has(.springBoots) ? 1.1 : 1) * (progress.has(.grapple) ? 1.15 : 1) }

    /// Seconds to step into a tile next to this one, or nil when there is no way in.
    private func cost(into cell: Cell, up: Bool, down: Bool) -> Double? {
        guard cell.x >= 0, cell.x < world.width, cell.y >= -1, cell.y < World.mountainHeight else { return nil }
        var seconds = 0.0
        if world.isSolid(cell.x, cell.y) {
            guard world.canBeDug(cell), let blows = progress.blows(toBreak: world[cell.x, cell.y].material) else { return nil }
            seconds = Double(blows) * progress.digInterval / (progress.strikesThrough ? 1.5 : 1)
        }
        if up {
            // Without a wall beside her she has to find another way round.
            let hasWall = world.isSolid(cell.x - 1, cell.y) || world.isSolid(cell.x + 1, cell.y)
            seconds += (hasWall ? 1 : 2.5) / climb
        } else { seconds += down ? 1 / 10.0 : 1 / progress.runSpeed }
        return seconds * style.hands
    }

    /// The quickest way to every tile within these rows, or to the first that is an end.
    private struct Paths {
        let top: Int, width: Int
        var cost: [Double], from: [Int], end: Cell? = nil
        func index(_ cell: Cell) -> Int { (cell.y - top) * width + cell.x }
        func cell(_ index: Int) -> Cell { Cell(index % width, index / width + top) }
    }

    private func paths(rows: ClosedRange<Int>, until isEnd: ((Cell) -> Bool)? = nil) -> Paths {
        let count = rows.count * world.width
        var paths = Paths(top: rows.lowerBound, width: world.width, cost: Array(repeating: .infinity, count: count), from: Array(repeating: -1, count: count))
        var done = Array(repeating: false, count: count), heap = Heap()
        paths.cost[paths.index(place)] = 0
        heap.push(0, paths.index(place))
        while let (spent, here) = heap.pop() {
            guard !done[here] else { continue }
            done[here] = true
            let cell = paths.cell(here)
            if isEnd?(cell) == true { paths.end = cell; break }
            for (x, y) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                let next = Cell(cell.x + x, cell.y + y)
                guard rows.contains(next.y), let step = self.cost(into: next, up: y < 0, down: y > 0) else { continue }
                let index = paths.index(next)
                if spent + step < paths.cost[index] { (paths.cost[index], paths.from[index]) = (spent + step, here); heap.push(spent + step, index) }
            }
        }
        return paths
    }

    private mutating func walk(to end: Cell, _ paths: Paths) {
        var way = [end]
        while case let last = paths.from[paths.index(way.last!)], last >= 0, paths.cell(last) != place { way.append(paths.cell(last)) }
        for cell in way.reversed() {
            pass(cost(into: cell, up: cell.y < place.y, down: cell.y > place.y) ?? 0.2)
            place = cell
            if let ore = world[cell.x, cell.y].ore, world.isSolid(cell.x, cell.y) {
                guard take(ore) || progress.isPackFull else { continue }
                world[cell.x, cell.y] = Tile(.air)
            } else if world.isSolid(cell.x, cell.y) { world[cell.x, cell.y] = Tile(.air) }
            look()
            pickUp()
            arrive()
        }
    }

    @discardableResult
    private mutating func take(_ ore: Ore) -> Bool {
        if let cheap = progress.hasRoom(for: ore) ? nil : progress.swap(for: ore) { progress.pack[cheap] = progress.pack[cheap]! > 1 ? progress.pack[cheap]! - 1 : nil }
        guard progress.hasRoom(for: ore) else { return false }
        progress.pack[ore, default: 0] += 1
        return true
    }

    private mutating func pickUp() {
        if let index = world.stashes.firstIndex(where: { $0.cell == place }) {
            for ore in world.stashes.remove(at: index).ores { take(ore) }
            pass(1)
        }
        guard let index = world.hidden.firstIndex(where: { $0.cell == place && canHave($0) }) else { return }
        let find = world.hidden.remove(at: index)
        if world.isInRoom(place.x, place.y) { pass(style.puzzle) }
        time += style.card
        progress.finds.insert(find.find)
        tell("found \(find.find)")
    }

    private mutating func arrive() {
        for stop in LiftStop.allCases where place.y >= stop.row && place.y < World.mountainHeight && !progress.reached.contains(stop) {
            progress.reached.insert(stop)
            time += style.card
            tell("reached \(stop)")
        }
    }

    // MARK: Home

    private func homes(_ cell: Cell) -> Bool {
        if cell.y < 0 { return true }
        guard progress.repairs.contains(.lift) else { return cell.y >= World.mountainHeight - World.seamHeight }
        return LiftStop.allCases.contains { progress.reached.contains($0) && $0 != .village && cell.y == $0.floor - 1 && World.landing.contains(cell.x) }
            || cell.y >= World.mountainHeight - World.seamHeight
    }

    /// Seconds home, near enough to decide when to turn round.
    private mutating func wayHome() -> Double {
        _ = climbSpeed()
        if progress.ropes > 0 || progress.has(.caravanKnot) { return 5 }
        let up = Double(place.y) / climb
        guard progress.repairs.contains(.lift) else { return up * style.hands }
        let stops = progress.reached.filter { $0 != .village }.map { stop in
            Double(abs(place.x - 2)) * 0.35 + (stop.row < place.y ? Double(place.y - stop.row) / climb : Double(stop.row - place.y) * 0.4)
        }
        return min(up, stops.min() ?? up) * style.hands
    }

    private mutating func goHome() {
        let start = time
        _ = climbSpeed()
        let paths = paths(rows: -1...(World.mountainHeight - 1), until: homes)
        let seconds = paths.end.map { paths.cost[paths.index($0)] } ?? .infinity
        if seconds > 25, progress.has(.caravanKnot) || progress.ropes > 0 {
            if !progress.has(.caravanKnot) { progress.ropes -= 1 }
            time += 3
        } else if let end = paths.end { walk(to: end, paths) } else { time += 20; progress.pack = [:] }
        let climb = time - start
        longestClimb = max(longestClimb, climb)
        time += 4
    }

    private mutating func tell(_ what: String) { news.append(News(time: time, what: what)) }

    /// The nearest first.
    private struct Heap {
        var items: [(Double, Int)] = []
        mutating func push(_ cost: Double, _ index: Int) {
            items.append((cost, index))
            var at = items.count - 1
            while at > 0, items[(at - 1) / 2].0 > items[at].0 { items.swapAt(at, (at - 1) / 2); at = (at - 1) / 2 }
        }
        mutating func pop() -> (Double, Int)? {
            guard let first = items.first else { return nil }
            let last = items.removeLast()
            guard !items.isEmpty else { return first }
            items[0] = last
            var at = 0
            while true {
                var least = at
                for child in [2 * at + 1, 2 * at + 2] where child < items.count && items[child].0 < items[least].0 { least = child }
                if least == at { return first }
                items.swapAt(at, least)
                at = least
            }
        }
    }
}
