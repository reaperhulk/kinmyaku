/// Somewhere to begin when a part of the game is being tried out, with what somebody would have by then.
/// Only the versions for trying things out offer it, in a saved game of its own.
public enum Warp: Hashable, Sendable, Identifiable {
    case newVillage, halfMended, beforeTheShrine, afterTheEnding
    /// Within hearing of Finn, before he has called.
    case beforeFinn, finnsJars
    case stop(LiftStop)
    /// By the name of its file.
    case room(String)
    case place(SidePlace)
    case lastGate

    public enum Group: String, CaseIterable, Sendable { case village = "Village", stops = "Lift stops", rooms = "Hidden rooms", places = "Under the street", end = "The end" }

    public var id: Self { self }

    public static let all: [Warp] = [.newVillage, .beforeFinn, .finnsJars, .halfMended] + LiftStop.allCases.filter { $0 != .village && $0 != .seam }.sorted { $0.row < $1.row }.map(Warp.stop)
        + Room.all.sorted { ($0.layer, $0.name) < ($1.layer, $1.name) }.map { .room($0.name) }
        + SidePlace.allCases.map(Warp.place)
        + [.lastGate, .stop(.seam), .beforeTheShrine, .afterTheEnding]

    public var group: Group {
        switch self {
        case .newVillage, .beforeFinn, .finnsJars, .halfMended: .village
        case .stop(.seam), .lastGate, .beforeTheShrine, .afterTheEnding: .end
        case .stop: .stops
        case .room: .rooms
        case .place: .places
        }
    }

    public var title: String {
        switch self {
        case .newVillage: return "A new mountain, without the opening"
        case .beforeFinn: return "Just before the first \"Obey!\""
        case .finnsJars: return "Finn found, near the first of his jars"
        case .halfMended: return "Half of the village mended"
        case .beforeTheShrine: return "The shrine, ready to be mended"
        case .afterTheEnding: return "After the ending, with everything found"
        case .lastGate: return "The last gate"
        case .place(let place): return place.title
        case .stop(let stop):
            guard let layer = stop.layer else { return "The Seam" }
            return Self.name(layer) + (stop.isHalfway ? ", halfway" : "")
        case .room(let name):
            let words = name.split(separator: "_").joined(separator: " ")
            return words.prefix(1).uppercased() + words.dropFirst() + (Room.named(name).map { ", in " + Self.name($0.home) } ?? "")
        }
    }

    private static func name(_ layer: Layer) -> String {
        switch layer {
        case .cedarRoots: "Cedar Roots"
        case .fireAndIce: "Fire and Ice"
        case .roseCity: "Rose City"
        case .redEarth: "Red Earth"
        case .edgeOfTheSea: "Edge of the Sea"
        }
    }

    /// How far down it is: 0 for Cedar Roots and 5 for the end.
    private var depth: Int {
        switch self {
        case .newVillage, .beforeFinn: 0
        case .halfMended, .finnsJars: 2
        case .stop(let stop): stop.layer?.rawValue ?? Layer.allCases.count
        case .room(let name): Room.named(name)?.layer ?? 0
        case .place(let place): place.isInStreet ? place.opener.layer?.rawValue ?? 0 : Layer.allCases.count
        case .lastGate, .beforeTheShrine, .afterTheEnding: Layer.allCases.count
        }
    }

    /// A game that stands there. Nil only if no mountain near this seed has room for it.
    public func game(seed: UInt64 = 7) -> Game? {
        if self == .beforeFinn { return (seed..<(seed + 60)).lazy.compactMap { prepared(World(seed: $0)) }.first }
        guard case .room(let name) = self else { return prepared(World(seed: seed)) }
        for seed in seed..<(seed + 60) {
            let world = World(seed: seed)
            if world.rooms.contains(where: { $0.name == name }) { return prepared(world) }
        }
        return nil
    }

    private func prepared(_ world: World) -> Game? {
        var game = Game(world: world)
        guard self != .newVillage else { return game }
        let depth = depth
        var room: Room?
        if case .room(let name) = self { room = Room.named(name) }

        for tool in Tool.allCases { game.progress.levels[tool] = min(depth, tool.prices.count) }
        game.progress.levels[.pickaxe] = max(depth, room?.pickaxeLevel ?? 0)
        game.progress.repairs = [.lanterns, .lift]
        game.progress.repairs.formUnion(Repair.allCases.filter { ($0.layer?.rawValue ?? Layer.allCases.count) < depth })
        game.progress.reached = Set(LiftStop.allCases.filter { stop in
            if case .stop(let own) = self { return stop.row <= own.row }
            return (stop.layer?.rawValue ?? Layer.allCases.count) <= depth && stop.row <= max(0, depth * Layer.rows)
        })
        let abilities = Ability.allCases.filter { $0.layer.rawValue < depth } + (room?.needs ?? [])
        game.progress.finds = Set(abilities.map(Find.ability)).union(Treasure.allCases.filter { $0 != .mendedCup && $0.layer.rawValue < depth }.map(Find.treasure))
        game.progress.coins = [100, 300, 900, 2500, 5000, 5000][depth]
        game.progress.gold = 20
        game.progress.ropes = Progress.ropeLimit
        game.progress.crackers = Progress.crackerLimit
        // Every fine thing of the last layer, so that the rocket can be tried.
        game.progress.hasRocket = depth == Layer.allCases.count

        switch self {
        case .beforeTheShrine: game.progress.gold = Repair.shrine.gold + 5
        case .afterTheEnding:
            game.progress.repairs = Set(Repair.allCases)
            game.world.openNursery()
            game.progress.finds = Set(world.hidden.map(\.find)).union([.finn])
        case .finnsJars:
            game.world.openNursery()
            game.progress.finds.insert(.finn)
        default: break
        }
        game.hideFinnsJars()
        game.world.hidden.removeAll { game.progress.finds.contains($0.find) }

        switch self {
        case .stop(.village), .newVillage, .halfMended, .beforeTheShrine, .afterTheEnding: break
        case .stop(let stop):
            guard world.hasLanding(stop) else { return nil }
            game.player.position = Vec2(Double(World.landing.lowerBound) + 1.5, Double(stop.floor))
        case .beforeFinn:
            // In a small hollow beside him, where the first pickaxe gets through all that lies between.
            guard let voice = world.voice else { return nil }
            let side = voice.x * 2 < world.width ? 1 : -1
            func isOpen(_ row: Int, _ far: Int) -> Bool {
                (3...far + 1).allSatisfy { away in
                    let x = voice.x + side * away
                    return [row, row + 1].allSatisfy { world.isSolid(x, $0) && world[x, $0].material.requiredPickaxe == 0 && world[x, $0].material.toughness != nil && world[x, $0].material != .sand }
                }
            }
            let rows = Array(((voice.y - 3)...voice.y).reversed())
            guard let (far, row) = (6...12).reversed().lazy.compactMap({ far in rows.first { isOpen($0, far) }.map { (far, $0) } }).first else { return nil }
            for away in [far, far + 1] { for y in [row - 1, row] { game.world[voice.x + side * away, y] = Tile(.air) } }
            game.player.position = Vec2(Double(voice.x + side * far) + 0.5, Double(row + 1))
        case .finnsJars:
            // A few steps away on its own ledge, which is made longer where it has to be.
            guard let jar = game.world.stashes.first(where: \.isFinns)?.cell else { return nil }
            let side = jar.x * 2 < world.width ? 1 : -1
            for x in (1...4).map({ jar.x + side * $0 }) {
                for y in [jar.y - 1, jar.y] { game.world[x, y] = Tile(.air) }
                for y in [jar.y - 2, jar.y + 1] where !game.world.isSolid(x, y) || game.world[x, y].material == .sand { game.world[x, y] = Tile(.clay) }
            }
            game.player.position = Vec2(Double(jar.x + side * 3) + 0.5, Double(jar.y + 1))
        case .lastGate:
            guard let cave = world.seamCave else { return nil }
            // The end without the shaft is where one walks in.
            let floor = cave.corner.y + cave.height - 2, ends = [cave.corner.x, cave.corner.x + cave.width - 1]
            guard let column = ends.first(where: { world.isSolid($0, floor) }) else { return nil }
            game.player.position = Vec2(Double(column) + 0.5, Double(floor))
        case .place(let place):
            game.progress.repairs.insert(place.opener)
            if place == .finnsDoors {
                game.world.openNursery()
                game.world.hidden.removeAll { $0.find == .finn }
                game.progress.finds.insert(.finn)
                game.hideFinnsJars()
                game.player.position = Vec2(place.home.x - 7, place.home.y)
                break
            }
            game.stand(in: place)
        case .room(let name):
            guard let room, let placed = world.rooms.first(where: { $0.name == name }), let door = game.world.openDoor(of: room, at: placed.corner) else { return nil }
            game.player.position = Vec2(Double(door.x) + 0.5, Double(door.y + 1))
        }
        game.player.health = game.progress.maxHealth
        game.player.lampLeft = game.progress.lampSeconds
        // What she has by now was earned long ago.
        game.earnAchievements()
        return game
    }
}

private extension World {
    /// Clears a way in of its clay, and gives the lowest cell of it: one with a floor if there is any.
    mutating func openDoor(of room: Room, at corner: Cell) -> Cell? {
        let doors = room.doors.map { Cell(corner.x + $0.x, corner.y + $0.y) }
        let choice = doors.first { isSolid($0.x, $0.y + 1) && doors.contains(Cell($0.x, $0.y - 1)) && !doors.contains(Cell($0.x, $0.y + 1)) } ?? doors.first
        guard let choice else { return nil }
        for cell in doors where abs(cell.x - choice.x) + abs(cell.y - choice.y) <= 2 { self[cell.x, cell.y] = Tile(.air) }
        // Room for her head where the way in is a hole in the roof.
        if isSolid(choice.x, choice.y - 1), !isInRoom(choice.x, choice.y - 1) { self[choice.x, choice.y - 1] = Tile(.air) }
        return choice
    }
}
