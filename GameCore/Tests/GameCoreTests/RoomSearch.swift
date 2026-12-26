import Foundation
@testable import GameCore

/// A room on its own in solid rock, with two open tiles outside every door.
struct RoomStage {
    static let margin = 3, top = 6
    let room: Room
    var world: World
    /// The open tiles outside each door.
    var porches: [[Cell]] = []

    init(_ room: Room) {
        self.room = room
        world = World(width: room.width + 2 * Self.margin, height: room.height + Self.top + Self.margin, fill: .bedrock)
        for (y, row) in room.rows.enumerated() { for (x, mark) in row.enumerated() where mark == "?" {
            world[x + Self.margin, y + Self.top] = Tile(.clay)
        } }
        world.build(room, at: Cell(Self.margin, Self.top))
        for door in room.doors {
            let step = room.wayOut(of: door)
            let porch = (1...2).map { Cell(door.x + Self.margin + step.x * $0, door.y + Self.top + step.y * $0) }
            for cell in porch { world[cell.x, cell.y] = Tile(.air) }
            porches.append(porch)
        }
    }

    /// Somebody standing outside a door, with the tools given and none of the bought ones that would help.
    func visitor(at door: Int, _ abilities: Set<Ability>, pickaxe: Int, boots: Int = 0) -> Game {
        var game = Game(world: world)
        game.progress.repairs = [.workshop, .forge, .toolmaker, .glassworks]
        game.progress.coins = 1_000_000
        for _ in 0..<pickaxe { game.progress.buy(.pickaxe) }
        for _ in 0..<boots { game.progress.buy(.boots) }
        game.progress.coins = 0
        game.progress.finds = Set(abilities.map(Find.ability))
        game.player.lampLeft = 100_000
        let cell = porches[door][0]
        game.player.position = Vec2(Double(cell.x) + 0.5, Double(cell.y + 1))
        return game
    }
}

/// One thing that a thumb can do for a twelfth of a second.
struct Move: Hashable {
    var x = 0, y = 0
    var jump = false, tool = false, swing = false
    static let ticks = 10

    /// Letters for a recording: a to z and on, one for each way of holding the controls.
    var letter: Character { Character(UnicodeScalar(UInt8(48 + (x + 1) + 3 * (y + 1) + (jump ? 9 : 0) + (tool ? 18 : 0) + (swing ? 36 : 0)))) }
    init(x: Int = 0, y: Int = 0, jump: Bool = false, tool: Bool = false, swing: Bool = false) {
        (self.x, self.y, self.jump, self.tool, self.swing) = (x, y, jump, tool, swing)
    }
    init(letter: Character) {
        let number = Int(letter.asciiValue!) - 48
        self.init(x: number % 3 - 1, y: number / 3 % 3 - 1, jump: number / 9 % 2 == 1, tool: number / 18 % 2 == 1, swing: number / 36 == 1)
    }

    var input: Input {
        let size = x != 0 && y != 0 ? 0.7071 : 1
        return Input(move: Vec2(Double(x) * size, Double(y) * size), jump: jump, tool: tool, swing: swing)
    }
}

/// Tries every way of moving through a room with the game's own rules. Digging is kept apart, because it changes the room.
struct RoomSearch {
    struct Dig { var node: Int; var move: Move; var cell: Cell; var isAbove = false }
    enum Goal { case prize, out, everything }

    private struct Key: Hashable { var x, y: Int16; var vx, vy: Int8; var flags: UInt8; var phase: UInt8; var heat, breath: UInt8; var line: Int32; var ground: Int }
    private struct Node { var game: Game; var parent: Int32; var move: Move; var sprung: Bool; var depth: Int32; var ground: Int }

    let goal: Goal
    let exits: Set<Cell>
    let limit: Int
    /// Whether to look for a way without minding the air.
    var hasAir = false
    private var nodes: [Node] = []
    private var known: [Key: Int32] = [:]
    /// From each state to the ones after it.
    private(set) var links: [(from: Int32, to: Int32)] = []
    private(set) var digs: [Dig] = []
    private(set) var isExhausted = false
    private var digCells: Set<Cell> = []
    private var distance: [Int: Int] = [:]

    init(goal: Goal, exits: Set<Cell>, limit: Int = 250_000) { (self.goal, self.exits, self.limit) = (goal, exits, limit) }

    var count: Int { nodes.count }
    func game(_ node: Int) -> Game { nodes[node].game }
    func moves(to node: Int) -> [Move] {
        var list: [Move] = [], at = node
        while nodes[at].parent >= 0 { list.append(nodes[at].move); at = Int(nodes[at].parent) }
        return list.reversed()
    }

    static func cell(_ game: Game) -> Cell {
        Cell(Int(game.player.position.x.rounded(.down)), Int((game.player.position.y - Player.height / 2).rounded(.down)))
    }

    private static func groundHash(_ world: World) -> Int {
        var hash = 5381
        for y in 0..<world.height { for x in 0..<world.width {
            hash = hash &* 33 &+ Int(world[x, y].material.rawValue)
        } }
        return hash
    }

    private func key(_ node: Node) -> Key {
        let game = node.game, p = game.player
        var flags: UInt8 = p.grounded ? 1 : 0
        if node.sprung { flags |= 2 }
        if p.wall != 0 { flags |= 4 }
        if node.move.jump { flags |= 8 }
        if node.move.tool { flags |= 16 }
        if p.isSwimming { flags |= 32 }
        if p.facing > 0, game.progress.has(.mirrorLamp) { flags |= 64 }
        let phase = game.world.vents.isEmpty ? 0 : UInt8(game.time.truncatingRemainder(dividingBy: Vent.period) / Vent.period * 8)
        return Key(x: Int16(p.position.x * 4), y: Int16((p.position.y * 4).rounded()), vx: Int8((p.velocity.x / 2.5).rounded()),
                   vy: Int8((p.velocity.y / 3.5).rounded()), flags: flags, phase: phase, heat: UInt8(game.mirrorHeat * 10),
                   // Getting somewhere with more air left is worth more.
                   breath: p.isSwimming ? UInt8(max(0, p.breath) / 1.5) : 0,
                   line: p.line.map { Int32($0.cell.x * 1000 + $0.cell.y) } ?? -1, ground: node.ground)
    }

    private func choices(_ node: Node) -> [Move] {
        let game = node.game
        if game.player.line != nil {
            return [-1, 0, 1].map { Move(x: $0, tool: true) } + [Move(), Move(x: 1, jump: true, tool: true), Move(x: -1, jump: true, tool: true)]
        }
        var list = [-1, 1, 0].flatMap { [Move(x: $0), Move(x: $0, jump: true)] }
        if game.progress.has(.grapple), !node.move.tool {
            list += [Move(y: -1, tool: true), Move(x: 1, y: -1, tool: true), Move(x: -1, y: -1, tool: true), Move(x: 1, tool: true), Move(x: -1, tool: true)]
        }
        if game.progress.has(.mirrorLamp) { list += [Move(y: -1), Move(y: 1)] }
        return list
    }

    /// Steps from every tile to the goal, where rock that can be dug counts for more than air.
    private func distances(_ game: Game, to targets: [Cell]) -> [Int: Int] {
        let world = game.world
        var steps: [Int: Int] = [:], rings: [Int: [Cell]] = [0: targets], cost = 0, last = 0
        while cost <= last {
            for cell in rings[cost] ?? [] {
                guard (0..<world.width).contains(cell.x), (0..<world.height).contains(cell.y), steps[cell.y * 1000 + cell.x] == nil else { continue }
                let tile = world[cell.x, cell.y]
                var more = 1
                if tile.material == .seal { guard game.progress.has(.mirrorLamp) else { continue }; more = 3 }
                else if tile.material == .boulder { more = 12 }
                else if tile.material != .air {
                    guard let toughness = tile.material.toughness, tile.material.requiredPickaxe <= game.progress.level(.pickaxe) else { continue }
                    more = 3 + Int(toughness / game.progress.pickPower)
                }
                steps[cell.y * 1000 + cell.x] = cost
                for side in [Cell(1, 0), Cell(-1, 0), Cell(0, 1), Cell(0, -1)] { rings[cost + more, default: []].append(Cell(cell.x + side.x, cell.y + side.y)) }
                last = max(last, cost + more)
            }
            rings[cost] = nil
            cost += 1
        }
        return steps
    }

    private func isDone(_ game: Game) -> Bool {
        switch goal {
        case .prize: game.world.hidden.isEmpty
        case .out: exits.contains(Self.cell(game))
        case .everything: false
        }
    }

    /// Returns the state that meets the goal, or nil when there is none without digging.
    /// `digs` then holds the tiles that could be dug, the most promising first.
    mutating func run(from start: Game) -> Int? {
        let targets = goal == .prize ? start.world.hidden.map(\.cell) : Array(exits)
        distance = goal == .everything ? [:] : distances(start, to: targets)
        func far(_ game: Game) -> Int { let c = Self.cell(game); return distance[c.y * 1000 + c.x] ?? 60 }
        var start = start
        if goal == .everything { start.player.breath = Feel.breath }
        let first = Node(game: start, parent: -1, move: Move(), sprung: false, depth: 0, ground: Self.groundHash(start.world))
        nodes = [first]
        known = [key(first): 0]
        // A list of states for each rank, which is quicker than a heap.
        var queue: [[Int32]] = [[0]], rank = 0
        while rank < queue.count {
            guard let index = queue[rank].popLast() else { rank += 1; continue }
            let node = nodes[Int(index)]
            if nodes.count == 1, isDone(node.game) { return 0 }
            noteDigs(node, Int(index))
            for move in choices(node) {
                guard let next = step(node, move, from: index) else { continue }
                let key = key(next)
                if let old = known[key] { if goal == .everything { links.append((index, old)) }; continue }
                let number = Int32(nodes.count)
                known[key] = number
                nodes.append(next)
                if goal == .everything { links.append((index, number)) }
                if isDone(next.game) { return Int(number) }
                if nodes.count >= limit { return nil }
                let place = goal == .everything ? Int(next.depth) : Int(next.depth) / 2 + far(next.game)
                while queue.count <= place { queue.append([]) }
                queue[place].append(number)
                rank = min(rank, place)
            }
        }
        isExhausted = true
        digs.sort { a, b in
            let (p, q) = (distance[a.cell.y * 1000 + a.cell.x] ?? 999, distance[b.cell.y * 1000 + b.cell.x] ?? 999)
            return p != q ? p < q : nodes[a.node].depth < nodes[b.node].depth
        }
        return nil
    }

    private func step(_ node: Node, _ move: Move, from index: Int32) -> Node? {
        var game = node.game, sprung = node.sprung, isChanged = false, air = 0
        for _ in 0..<Move.ticks {
            let before = game.player
            air = before.grounded ? 0 : air + 1
            for event in game.advance(move.input) {
                switch event {
                // Digging is a choice of its own, and getting hurt is never part of the way.
                case .broke(_, let material) where material != .boulder: return nil
                case .hurt, .fainted: return nil
                case .jumped where !before.grounded && before.wall == 0 && before.line == nil && !before.isSwimming: sprung = true
                case .boulderLoosened, .boulderLanded, .poured, .sealBroken, .gateOpened: isChanged = true
                default: break
                }
            }
            if game.player.grounded || game.player.wall != 0 || game.player.line != nil { sprung = false }
        }
        guard !game.isAtSurface else { return nil }
        // Running out of air ends in the village, so it never shuts anyone in.
        if goal == .everything || hasAir { game.player.breath = Feel.breath }
        let ground = isChanged || !game.falling.isEmpty ? Self.groundHash(game.world) &+ game.falling.count : node.ground
        return Node(game: game, parent: index, move: move, sprung: sprung, depth: node.depth + 1, ground: ground)
    }

    private mutating func noteDigs(_ node: Node, _ index: Int) {
        let game = node.game
        guard game.player.grounded || game.player.wall != 0 else { return }
        // From a wall it takes the pickaxe button.
        let hangs = !game.player.grounded && !game.player.isSwimming
        for move in [Move(x: 1, swing: hangs), Move(x: -1, swing: hangs), Move(y: 1), Move(y: -1)] {
            guard let cell = game.digTarget(move.input), !digCells.contains(cell),
                  game.world[cell.x, cell.y].material.requiredPickaxe <= game.progress.level(.pickaxe),
                  game.player.grounded || move.x != 0 else { continue }
            digCells.insert(cell)
            digs.append(Dig(node: index, move: move, cell: cell))
        }
        // A ceiling two tiles up is dug by jumping at it.
        let head = Self.cell(game), roof = Cell(head.x, head.y - 2), tile = game.world[roof.x, roof.y].material
        guard game.player.grounded, !game.world.isSolid(head.x, head.y - 1), !digCells.contains(roof),
              tile.toughness != nil, tile.requiredPickaxe <= game.progress.level(.pickaxe) else { return }
        digCells.insert(roof)
        digs.append(Dig(node: index, move: Move(y: -1), cell: roof, isAbove: true))
    }

    /// The states from which no exit can be reached without digging. Only for `everything`.
    func strays() -> [Int] {
        var before = [[Int32]](repeating: [], count: nodes.count)
        for link in links { before[Int(link.to)].append(link.from) }
        var isFine = [Bool](repeating: false, count: nodes.count), edge: [Int32] = []
        for index in nodes.indices where exits.contains(Self.cell(nodes[index].game)) { isFine[index] = true; edge.append(Int32(index)) }
        while let index = edge.popLast() { for from in before[Int(index)] where !isFine[Int(from)] { isFine[Int(from)] = true; edge.append(from) } }
        return nodes.indices.filter { !isFine[$0] }
    }
}

/// Finds its way through a room like a player who knows it: walks, jumps and swings, and digs when that leads nowhere.
struct RoomPlayer {
    /// Everything done so far, for the recording.
    var moves: [Move] = []
    var game: Game
    /// Whether a search had to stop early, so that finding nothing proves less.
    private(set) var isCutShort = false

    init(_ game: Game, after moves: [Move] = []) { (self.game, self.moves) = (game, moves) }

    /// Stands still for one move.
    mutating func wait() {
        moves.append(Move())
        for _ in 0..<Move.ticks { _ = game.advance(Input()) }
    }

    /// False when no way was found.
    mutating func reach(_ goal: RoomSearch.Goal, exits: Set<Cell>, limit: Int = 150_000, digs: Int = 60, hasAir: Bool = false) -> Bool {
        var trail: [(game: Game, moves: [Move], choices: [(Game, [Move])])] = []
        var tried = 0
        while true {
            var search = RoomSearch(goal: goal, exits: exits, limit: limit)
            search.hasAir = hasAir
            if let node = search.run(from: game) {
                moves += search.moves(to: node)
                game = search.game(node)
                return true
            }
            if !search.isExhausted { isCutShort = true }
            var choices: [(Game, [Move])] = []
            // The two most promising digs are kept, the better one last.
            for dig in search.digs.prefix(40) where choices.count < 2 {
                if let done = Self.dig(dig, search) { choices.append(done) }
            }
            trail.append((game, moves, choices.reversed()))
            tried += 1
            guard tried < digs else { return false }
            while let last = trail.last, last.choices.isEmpty { trail.removeLast() }
            guard !trail.isEmpty else { return false }
            let next = trail[trail.count - 1].choices.removeLast()
            moves = trail[trail.count - 1].moves + next.1
            game = next.0
        }
    }

    private static func dig(_ dig: RoomSearch.Dig, _ search: RoomSearch) -> (Game, [Move])? {
        var game = search.game(dig.node), moves = search.moves(to: dig.node)
        for count in 0..<60 {
            var move = dig.move
            if dig.isAbove { move.jump = count % 8 < 5 }
            moves.append(move)
            var isOpen = false
            for _ in 0..<Move.ticks {
                for event in game.advance(move.input) {
                    if case .broke = event { isOpen = true }
                    if event == .hurt || event == .fainted { return nil }
                }
            }
            guard isOpen else { continue }
            // Wait for sand and water to come to rest.
            // A rock that is about to fall is no time to stand still.
            for _ in 0..<90 where !game.world.restless.isEmpty && game.falling.isEmpty {
                moves.append(Move())
                for _ in 0..<Move.ticks { for event in game.advance(Input()) where event == .hurt || event == .fainted { return nil } }
            }
            return (game, moves)
        }
        return nil
    }
}
