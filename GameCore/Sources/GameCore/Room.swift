import Foundation

/// A room made by hand. Each is a file in `Rooms/`, described in `Rooms.md`.
public struct Room: Codable, Sendable {
    public enum Kind: String, Codable, Sendable, CaseIterable {
        /// The big room of a place, with its stamp.
        case landmark
        /// Where an ability is found.
        case tool
        case puzzle, challenge
        /// Nothing to solve.
        case quiet
        case secret
    }

    /// Something from `Art/parts`, in tiles from the room's top left corner. The words are those of `parts.json`.
    public struct Prop: Codable, Sendable, Equatable {
        /// The folder of the part.
        public var set: String
        public var part: String
        public var x: Double
        public var y: Double
        public var scale: Double?
        public var flip: Bool?
        public var depth: Double?
        /// When its motion begins, 0 to 1. Pieces that move together share it.
        public var phase: Double?
        public var parent: String?
        public var tag: String?
    }

    /// The same as the file's name.
    public var name: String
    public var kind: Kind
    public var layer: Int
    /// Abilities that the prize asks for. Nobody needs any of them to get out again.
    public var needs: [Ability]
    /// Lowest pickaxe level that opens the way, or that of the layer when nil.
    public var pickaxe: Int?
    /// What lies at the `*`.
    public var stamp: Place?
    public var tool: Ability?
    /// One character for each tile, all rows equally long. `Room.legend` says what they mean, and `?` leaves the mountain as it was.
    public var rows: [String]
    public var scenery: [Prop]

    public var width: Int { rows.first?.count ?? 0 }
    public var height: Int { rows.count }
    public var home: Layer { Layer(rawValue: layer)! }
    public var pickaxeLevel: Int { pickaxe ?? [0, 1, 1, 2, 3][layer] }

    /// Everything that a tile can be.
    static let legend: [Character: Tile] = [
        ".": Tile(.air), "#": Tile(.bedrock),
        "s": Tile(.soil), "c": Tile(.clay), "t": Tile(.stone), "h": Tile(.hardRock), "n": Tile(.denseRock), "N": Tile(.ancientRock),
        "O": Tile(.boulder), ":": Tile(.sand), "S": Tile(.seal), "~": Tile(.air),
        // A way in: open, or behind a plug of clay.
        "d": Tile(.air), "%": Tile(.clay),
        // The prize, a place where Elara may sleep, and a crack that blows steam.
        "*": Tile(.air), "e": Tile(.air), "^": Tile(.air),
        // Only in the places beside the mountain: the doorway home, a stone lantern, a painting to look at, and a gate that opens when
        // every lantern burns.
        "D": Tile(.air), "L": Tile(.air), "P": Tile(.air), "B": Tile(.bedrock),
        // At the hot spring, and in the doors of the kiln: clay that holds the water back, the spring itself, and the bath that it fills.
        "k": Tile(.clay), "W": Tile(.air), "T": Tile(.air),
        // In the walled garden: the crack that lets the daylight in, mirrors that lean either way, seeds in the order in which they wake,
        // stone lattice that light falls through, and the hatches that the roots of the first three seeds push open.
        "U": Tile(.air), "/": Tile(.air), "\\": Tile(.air), "6": Tile(.air), "7": Tile(.air), "8": Tile(.air), "9": Tile(.air),
        "=": Tile(.bedrock), "x": Tile(.bedrock), "y": Tile(.bedrock), "z": Tile(.bedrock),
        // In the bell hall: the stone that listens, bells from the lowest to the highest, and the floors that open for a phrase.
        "A": Tile(.air), "i": Tile(.air), "j": Tile(.air), "l": Tile(.air), "m": Tile(.air), "o": Tile(.air),
        "u": Tile(.bedrock), "v": Tile(.bedrock),
        // On the windy peak: a vane that turns the wind. There `L` is a tree with a kite in it.
        "V": Tile(.air),
        // The doors that open when Finn says so.
        "X": Tile(.bedrock), "Y": Tile(.bedrock), "Z": Tile(.bedrock),
        "1": Tile(.clay, ore: .copper), "2": Tile(.clay, ore: .silver), "3": Tile(.clay, ore: .amethyst),
        "4": Tile(.clay, ore: .opal), "5": Tile(.clay, ore: .pearl), "g": Tile(.clay, ore: .gold), "G": Tile(.stone, ore: .gold),
    ]

    /// Every tile with the given characters, row by row.
    public func cells(_ marks: Set<Character>) -> [Cell] {
        rows.enumerated().flatMap { y, row in row.enumerated().filter { marks.contains($0.element) }.map { Cell($0.offset, y) } }
    }

    func mark(at cell: Cell) -> Character? {
        rows.indices.contains(cell.y) && cell.x >= 0 ? rows[cell.y].dropFirst(cell.x).first : nil
    }

    public var doors: [Cell] { cells(["d", "%"]) }
    public var prize: Find? { stamp.map(Find.stamp) ?? tool.map(Find.ability) }

    /// The step out of the room through a door, which is always on an edge.
    func wayOut(of door: Cell) -> Cell {
        door.x == 0 ? Cell(-1, 0) : door.x == width - 1 ? Cell(1, 0) : door.y == 0 ? Cell(0, -1) : Cell(0, 1)
    }

    /// Every room, in the order of the file names, so that a seed always builds the same mountain.
    public static let all: [Room] = {
        guard let folder = Bundle.module.url(forResource: "Rooms", withExtension: nil),
              let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) else { return [] }
        return files.filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent < $1.lastPathComponent }.compactMap { file in
            // A file that cannot be read is left out of the mountain. The tests read each one strictly.
            (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Room.self, from: $0) }
        }
    }()

    public static func named(_ name: String) -> Room? { all.first { $0.name == name } ?? SidePlace(rawValue: name)?.room }
}

/// A room in the mountain.
public struct PlacedRoom: Codable, Sendable, Equatable {
    public var name: String
    /// The room's top left tile.
    public var corner: Cell
    public var width: Int
    public var height: Int

    public func contains(_ x: Int, _ y: Int, margin: Int = 0) -> Bool {
        x >= corner.x - margin && x < corner.x + width + margin && y >= corner.y - margin && y < corner.y + height + margin
    }

    /// True when there are fewer than `gap` tiles between two rooms.
    func touches(_ other: PlacedRoom, gap: Int) -> Bool {
        let across = other.corner.x < corner.x + width + gap && corner.x < other.corner.x + other.width + gap
        return across && other.corner.y < corner.y + height + gap && corner.y < other.corner.y + other.height + gap
    }
}

extension World {
    public func room(at x: Int, _ y: Int) -> PlacedRoom? { rooms.first { $0.contains(x, y) } }
    func isInRoom(_ x: Int, _ y: Int, margin: Int = 0) -> Bool {
        rooms.contains { $0.contains(x, y, margin: margin) } || seamCave?.contains(x, y, margin: margin) == true
    }

    /// Puts a room into the ground, with its water, its vents and its prize.
    mutating func build(_ room: Room, at corner: Cell) {
        for (y, row) in room.rows.enumerated() { for (x, mark) in row.enumerated() {
            let (column, line) = (corner.x + x, corner.y + y)
            if let tile = Room.legend[mark] { self[column, line] = tile }
            // Something hidden under water has water round it too.
            let isSunk = "*e".contains(mark) && [Cell(x, y - 1), Cell(x - 1, y), Cell(x + 1, y)].contains { room.mark(at: $0) == "~" }
            if mark == "~" || isSunk { setWater(column, line, Self.fullWater) }
            if mark == "^" { vents.append(Vent(cell: Cell(column, line), offset: Double(vents.count % 4) * Vent.period / 4)) }
        } }
        if let find = room.prize, let place = room.cells(["*"]).first {
            hidden.append(HiddenFind(find: find, cell: Cell(corner.x + place.x, corner.y + place.y)))
        }
        rooms.append(PlacedRoom(name: room.name, corner: corner, width: room.width, height: room.height))
    }

    /// Spreads the hand-made rooms over the layers, clear of the lift, the vaults and Finn's room.
    /// Hidden things go into them first, and `hideFinds` hides what is left.
    mutating func placeRooms(_ random: inout SplitMix64) {
        for layer in Layer.allCases {
            let layout = layOut(layer, &random)
            if plan >= 3, layer == .edgeOfTheSea { openTheSeam(besides: layout) }
            for (room, corner) in layout {
                build(room, at: corner)
                openDoors(of: room, at: corner)
            }
            hideElara(in: layer, &random)
        }
        openWayDown()
    }

    /// Rooms are walled with rock that nothing digs, and together with hard stone they can cut the first layer in two.
    /// The first pickaxe has to reach the second layer, so where it cannot, the fewest tiles that open a way become clay.
    private mutating func openWayDown() {
        func isInTheWay(_ cell: Cell) -> Bool { self[cell.x, cell.y].material.requiredPickaxe > 0 }
        var cameFrom: [Cell: Cell] = [:], seen: Set<Cell> = []
        // Tiles that can be dug now come before those that would have to change.
        var near = (0..<width).map { (cell: Cell($0, 0), from: Cell?.none) }, far = near
        far.removeAll()
        while !near.isEmpty || !far.isEmpty {
            if near.isEmpty { swap(&near, &far) }
            let (cell, from) = near.removeLast()
            guard seen.insert(cell).inserted else { continue }
            cameFrom[cell] = from
            if cell.y == Layer.rows {
                var step: Cell? = cell
                while let here = step {
                    if isInTheWay(here) { self[here.x, here.y] = Tile(.clay, ore: self[here.x, here.y].ore) }
                    step = cameFrom[here]
                }
                return
            }
            for next in [Cell(cell.x - 1, cell.y), Cell(cell.x + 1, cell.y), Cell(cell.x, cell.y - 1), Cell(cell.x, cell.y + 1)] {
                guard (0..<width).contains(next.x), next.y >= 0, !seen.contains(next) else { continue }
                let material = self[next.x, next.y].material
                guard material == .air || material.toughness != nil else { continue }
                if isInTheWay(next) {
                    if !isInRoom(next.x, next.y) { far.append((next, cell)) }
                } else {
                    near.append((next, cell))
                }
            }
        }
    }

    /// Every tile of the vaults and landings.
    func solidBoxes(in rows: Range<Int>) -> [PlacedRoom] {
        rows.flatMap { y in (0..<width).filter { [.seal, .bedrock].contains(self[$0, y].material) }.map { PlacedRoom(name: "", corner: Cell($0, y), width: 1, height: 1) } }
    }

    /// The best of a few ways to lay out a layer. Rooms with a stamp or a tool go in first, then the largest.
    private func layOut(_ layer: Layer, _ random: inout SplitMix64) -> [(Room, Cell)] {
        let all = Room.all.filter { $0.home == layer }.sorted {
            ($0.prize == nil ? 0 : 1000) + $0.width * $0.height > ($1.prize == nil ? 0 : 1000) + $1.width * $1.height
        }
        // Counted once, because counting characters is slow.
        let sizes = all.map { (width: $0.width, height: $0.height) }
        let top = layer.rawValue * Layer.rows + (layer == .cedarRoots ? 9 : 4), bottom = (layer.rawValue + 1) * Layer.rows - 2
        // Vaults, landings, and the places where Finn's room may open.
        var taken = layer == .cedarRoots ? [3, width - 10].map { PlacedRoom(name: "", corner: Cell($0, 20), width: 7, height: 6) } : []
        taken += solidBoxes(in: top..<bottom)
        // Tiles in a row count as one box where only touching matters, which is several times as quick.
        let walls = taken.reduce(into: [PlacedRoom]()) { runs, box in
            if let last = runs.last, last.corner.y == box.corner.y, last.corner.x + last.width == box.corner.x, last.height == 1, box.height == 1 {
                runs[runs.count - 1].width += box.width
            } else { runs.append(box) }
        }
        let hasSeamCave = plan >= 3 && layer == .edgeOfTheSea
        let cavesBesideWalls = hasSeamCave ? seamCaves(clearOf: walls) : []
        var best: [(Room, Cell)] = [], attempt = -1
        let prizes = all.count { $0.prize != nil }
        while best.count < all.count {
            attempt += 1
            // It is a tight fit beside the way into the Seam, but no room with a prize may be missing.
            guard attempt < (hasSeamCave ? 400 : 120) || hasSeamCave && attempt < 4000 && best.count(where: { $0.0.prize != nil }) < prizes else { break }
            // When scattering them freely leaves some out, they are set closer together.
            let isTight = attempt >= 8, gap = attempt < 30 ? 2 : 1
            var boxes = taken, layout: [(Room, Cell)] = []
            // The way into the Seam comes before any room. Every other time it has its place first, else it takes one that is left.
            let isCaveFirst = hasSeamCave && attempt % 2 == 1
            if isCaveFirst, let place = cavesBesideWalls.randomElement(using: &random) { boxes.append(place.cave) }
            for (room, size) in zip(all, sizes) {
                let right = width - 1 - size.width, floor = bottom - size.height
                for _ in 0..<50 {
                    var corner = Cell(Int.random(in: 1...right, using: &random), Int.random(in: top...floor, using: &random))
                    if isTight, let beside = boxes.randomElement(using: &random) {
                        let columns = [1, right, beside.corner.x + beside.width + gap, beside.corner.x - gap - size.width]
                        let rows = [top, floor, beside.corner.y + beside.height + gap, beside.corner.y - gap - size.height]
                        if Bool.random(using: &random) { corner.x = columns.randomElement(using: &random)! } else { corner.y = rows.randomElement(using: &random)! }
                        guard (1...right).contains(corner.x), (top...floor).contains(corner.y) else { continue }
                    }
                    let box = PlacedRoom(name: room.name, corner: corner, width: size.width, height: size.height)
                    guard !walls.contains(where: { box.touches($0, gap: gap) }), !boxes[taken.count...].contains(where: { box.touches($0, gap: gap) }) else { continue }
                    boxes.append(box)
                    layout.append((room, corner))
                    break
                }
            }
            if hasSeamCave, !isCaveFirst, seamCaves(clearOf: walls + boxes[taken.count...]).isEmpty { continue }
            func worth(_ layout: [(Room, Cell)]) -> Int { layout.reduce(0) { $0 + ($1.0.prize == nil ? 1 : 100) } }
            if worth(layout) > worth(best) { best = layout }
        }
        return best
    }

    /// The first steps outside every door are ground that anyone who gets this deep can dig.
    private mutating func openDoors(of room: Room, at corner: Cell) {
        for door in room.doors {
            let step = room.wayOut(of: door)
            for far in 1...2 {
                let cell = Cell(corner.x + door.x + step.x * far, corner.y + door.y + step.y * far)
                let tile = self[cell.x, cell.y]
                guard !isInRoom(cell.x, cell.y), tile.material == .boulder || tile.material.requiredPickaxe > 0 else { continue }
                self[cell.x, cell.y] = Tile(.clay, ore: tile.ore)
            }
        }
    }

    /// Elara sleeps in one of the places marked for it, which is a different one in each mountain.
    private mutating func hideElara(in layer: Layer, _ random: inout SplitMix64) {
        let spots = rooms.compactMap { placed in Room.named(placed.name).map { (placed, $0) } }
            .filter { $0.1.home == layer }
            .flatMap { placed, room in room.cells(["e"]).map { Cell(placed.corner.x + $0.x, placed.corner.y + $0.y) } }
        if let spot = spots.randomElement(using: &random) { hidden.append(HiddenFind(find: .elara(layer), cell: spot)) }
    }
}
