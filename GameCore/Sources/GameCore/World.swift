import Foundation

public enum Material: UInt8, Codable, Sendable, CaseIterable {
    case air, soil, clay, stone, hardRock, boulder, bedrock, denseRock, ancientRock
    /// Pours when the ground beside it goes.
    case sand
    /// The shell of a vault, which only the mirror lamp opens.
    case seal

    /// Damage needed to break the tile, or nil when it cannot be dug.
    public var toughness: Double? {
        switch self {
        case .air, .bedrock, .boulder, .seal: nil
        case .sand: 1
        case .soil: 2
        case .clay: 3
        case .stone: 6
        case .hardRock: 12
        case .denseRock: 20
        case .ancientRock: 32
        }
    }

    /// Lowest pickaxe level that can damage the tile.
    public var requiredPickaxe: Int {
        switch self {
        case .ancientRock: 4
        case .denseRock: 3
        case .hardRock: 2
        case .stone: 1
        default: 0
        }
    }
}

public enum Ore: UInt8, Codable, Sendable, CaseIterable, Hashable {
    case copper, silver, amethyst, gold, opal, pearl

    /// Coins earned when sold. Gold is never sold: it repairs the village.
    public var value: Int {
        switch self {
        case .copper: 5
        case .silver: 14
        case .amethyst: 40
        case .opal: 100
        case .pearl: 220
        case .gold: 0
        }
    }

    public var isGem: Bool { self == .amethyst || self == .opal || self == .pearl }
}

public struct Tile: Codable, Equatable, Sendable {
    public var material: Material
    public var ore: Ore?
    public var damage: Double = 0
    public init(_ material: Material, ore: Ore? = nil) {
        self.material = material
        self.ore = ore
    }
}

public enum Layer: Int, Codable, Sendable, CaseIterable {
    case cedarRoots, fireAndIce, roseCity, redEarth, edgeOfTheSea

    public static let rows = 60

    /// The layer that a row is in, or the one that a place beside the mountain looks like.
    public static func at(depth y: Int) -> Layer {
        if let place = SidePlace.around(row: y) { return place.look }
        return inMountain(depth: y)
    }

    /// Kept, because layers are looked up for every tile, and `allCases` makes a new list each time.
    private static let all = allCases

    static func inMountain(depth y: Int) -> Layer {
        all[min(max(y, 0) / rows, all.count - 1)]
    }
}

public struct World: Codable, Sendable {
    public let width: Int
    public private(set) var height: Int
    public let seed: UInt64
    /// Which way of laying out a mountain this one was made with, so that `asNew` can make the same one again.
    /// Raise `newestPlan` whenever a seed starts to give another mountain, and keep what the older plans did.
    let plan: Int
    /// 1 has no hand-made rooms, 2 has them, 3 has a passage into the Seam too, 4 has lift stops halfway down each layer,
    /// 5 has whole ground under the first ore, and 6 has the umbrella and the treasures, with enough ore at the bottom to pay for the rocket.
    static let newestPlan = 6
    private var tiles: [Tile]
    public internal(set) var hidden: [HiddenFind] = []
    public internal(set) var vents: [Vent] = []
    /// What waits to be broken open, and where the broken ones stood. See Stashes.swift.
    public internal(set) var stashes: [Stash] = []
    public internal(set) var opened: [Cell] = []
    /// Water in each tile. See Flow.swift.
    var waterLevels: [UInt8]
    /// Sand and water that may be about to move.
    var restless: Set<Cell> = []
    /// Where Finn plays, once his room is open.
    public internal(set) var nursery: Cell?
    /// Where he calls from until then. See Voice.swift.
    public internal(set) var voice: Cell?
    /// Where the hand-made rooms are. See Room.swift.
    public internal(set) var rooms: [PlacedRoom] = []

    /// The cave with the last gate, which is kept clear like a hand-made room. Only a new mountain knows it: see `asNew`.
    var seamCave: PlacedRoom?

    /// An empty world with solid borders, for tests and hand-made rooms.
    public init(width: Int, height: Int, fill: Material = .air) {
        self.width = width
        self.height = height
        seed = 0
        plan = Self.newestPlan
        tiles = Array(repeating: Tile(fill), count: width * height)
        waterLevels = Array(repeating: 0, count: width * height)
    }

    /// Row 0 is the first row of ground. Negative rows are open sky above the village.
    public subscript(x: Int, y: Int) -> Tile {
        get {
            // The street goes on beside a real mountain. One made by hand has walls there.
            if y < 0, seed != 0 { return Tile(.air) }
            if x < 0 || x >= width || y >= height { return Tile(.bedrock) }
            if y < 0 { return Tile(.air) }
            return tiles[y * width + x]
        }
        set {
            guard x >= 0, x < width, y >= 0, y < height else { return }
            tiles[y * width + x] = newValue
        }
    }

    public func isSolid(_ x: Int, _ y: Int) -> Bool { self[x, y].material != .air }

    /// Every tile and the water in it, row after row, for work that goes through whole rows of them for each picture.
    public func withTiles<T>(_ read: (UnsafeBufferPointer<Tile>, _ water: UnsafeBufferPointer<UInt8>) -> T) -> T {
        tiles.withUnsafeBufferPointer { tiles in waterLevels.withUnsafeBufferPointer { read(tiles, $0) } }
    }

    public init(seed: UInt64, width: Int = 40) { self.init(seed: seed, width: width, plan: Self.newestPlan) }

    /// The mountain as it was before anybody dug in it. One made by hand is as it is.
    public var asNew: World { seed == 0 ? self : World(seed: seed, width: width, plan: plan) }

    init(seed: UInt64, width: Int = 40, plan: Int) {
        self.width = width
        self.seed = seed
        self.plan = plan
        let depth = Layer.rows * Layer.allCases.count
        height = Self.fullHeight
        tiles = []
        waterLevels = Array(repeating: 0, count: width * height)
        tiles.reserveCapacity(width * height)
        var random = SplitMix64(seed: seed)

        for y in 0..<depth {
            let layer = Layer.at(depth: y)
            let within = Double(y % Layer.rows) / Double(Layer.rows)
            for _ in 0..<width {
                tiles.append(Self.ground(y: y, layer: layer, within: within, random: &random))
            }
        }
        tiles += Array(repeating: Tile(.air), count: width * Self.seamHeight)
        tiles += Array(repeating: Tile(.bedrock), count: width * (height - Self.mountainHeight))
        carveCaves(above: depth, &random)
        placeVeins(above: depth, &random)
        placeSand(&random)
        sealVaults(&random)
        carveLandings()
        if plan >= 2 { placeRooms(&random) }
        topUpOre(&random)
        placeBoulders(above: depth, &random)
        for x in Self.shrineGround { self[x, 0] = Tile(.bedrock) }
        // Before anything is hidden in the caves.
        if plan >= 5 { closeFirstSteps() }
        hideFinds(&random)
        placeVents(&random)
        placePools(&random)
        placeStashes(&random)
        // Last, so that a seed still gives the same mountain below.
        layStreet()
        if plan >= 4 { layFirstSteps() }
        if plan >= 6 {
            enrichTheSea()
            hideTreasures()
        }
        layPlaces()
        voice = quietSpot()
    }

    /// About half as much again as the repairs that open with each layer, and the shrine, will need.
    static let minimumGold = [45, 62, 75, 90, 100]

    /// Coins of ore each layer holds at the least: all together a third more than every tool costs.
    static let minimumWorth = [1300, 2900, 5000, 11000, 24000]

    private mutating func topUpOre(_ random: inout SplitMix64) {
        for layer in Layer.allCases {
            let rows = (layer.rawValue * Layer.rows + 4)..<((layer.rawValue + 1) * Layer.rows)
            var (gold, worth) = (0, 0)
            for y in rows { for x in 0..<width {
                guard let ore = self[x, y].ore, !isInVault(x, y), !isInRoom(x, y) else { continue }
                if ore == .gold { gold += 1 }
                worth += ore.value
            } }
            while gold < Self.minimumGold[layer.rawValue] || worth < Self.minimumWorth[layer.rawValue] {
                let x = Int(random.unit() * Double(width))
                let y = rows.lowerBound + Int(random.unit() * Double(rows.count))
                guard self[x, y].material.toughness != nil, self[x, y].material != .sand, self[x, y].ore == nil, !isInRoom(x, y) else { continue }
                let ore = gold < Self.minimumGold[layer.rawValue] ? .gold : Self.pickOre(layer: layer, roll: random.unit())
                self[x, y].ore = ore
                if ore == .gold { gold += 1 }
                worth += ore.value
            }
        }
    }

    /// True inside the shell of a vault, which is two tiles from side to side at most.
    func isInVault(_ x: Int, _ y: Int) -> Bool {
        self[x, y].material == .clay && (self[x, y - 1].material == .seal || self[x, y + 1].material == .seal)
            && (1...4).contains { self[x - $0, y].material == .seal } && (1...4).contains { self[x + $0, y].material == .seal }
    }

    private static func ground(
        y: Int, layer: Layer, within: Double, random: inout SplitMix64
    ) -> Tile {
        if y == 0 { return Tile(.soil) }
        let roll = random.unit()
        // Each layer gets harder toward its floor, then eases off at the top of the next.
        switch layer {
        case .cedarRoots:
            if y > 6, roll < 0.05 + 0.15 * within { return Tile(.stone) }
            return Tile(roll < 0.35 + 0.35 * within ? .clay : .soil)
        case .fireAndIce:
            if roll < 0.02 + 0.10 * within { return Tile(.hardRock) }
            return Tile(roll < 0.35 + 0.25 * within ? .stone : .clay)
        case .roseCity:
            if roll < 0.10 + 0.20 * within { return Tile(.hardRock) }
            return Tile(roll < 0.65 ? .stone : .clay)
        case .redEarth:
            if roll < 0.04 + 0.14 * within { return Tile(.denseRock) }
            return Tile(roll < 0.32 ? .hardRock : roll < 0.65 ? .stone : .clay)
        case .edgeOfTheSea:
            if roll < 0.04 + 0.12 * within { return Tile(.ancientRock) }
            return Tile(roll < 0.22 ? .denseRock : roll < 0.45 ? .hardRock : roll < 0.72 ? .stone : .clay)
        }
    }

    private mutating func carveCaves(above depth: Int, _ random: inout SplitMix64) {
        var y = 9
        while y < depth - 6 {
            let center = 5 + Int(random.unit() * Double(width - 10))
            let radius = 3 + Int(random.unit() * 4)
            for cy in (y - 2)...(y + 2) {
                for cx in (center - radius)...(center + radius) {
                    let dx = Double(cx - center) / Double(radius)
                    let dy = Double(cy - y) / 2.2
                    if dx * dx + dy * dy < 0.8 + random.unit() * 0.3 { self[cx, cy] = Tile(.air) }
                }
            }
            y += 6 + Int(random.unit() * 6)
        }
    }

    private mutating func placeVeins(above depth: Int, _ random: inout SplitMix64) {
        for y in stride(from: 3, to: depth - 2, by: 3) {
            for _ in 0..<4 {
                let ore = Self.pickOre(layer: Layer.at(depth: y), roll: random.unit())
                var x = Int(random.unit() * Double(width))
                var row = y
                for _ in 0..<(3 + Int(random.unit() * 3)) {
                    if self[x, row].material.toughness != nil { self[x, row].ore = ore }
                    if random.unit() < 0.6 { x += random.unit() < 0.5 ? -1 : 1 } else { row += 1 }
                }
            }
        }
    }

    static func pickOre(layer: Layer, roll: Double) -> Ore {
        switch layer {
        case .cedarRoots: roll < 0.68 ? .copper : roll < 0.88 ? .silver : .gold
        case .fireAndIce: roll < 0.25 ? .copper : roll < 0.70 ? .silver : roll < 0.84 ? .amethyst : .gold
        case .roseCity: roll < 0.30 ? .silver : roll < 0.78 ? .amethyst : .gold
        case .redEarth: roll < 0.15 ? .silver : roll < 0.50 ? .amethyst : roll < 0.84 ? .opal : .gold
        case .edgeOfTheSea: roll < 0.20 ? .amethyst : roll < 0.55 ? .opal : roll < 0.84 ? .pearl : .gold
        }
    }

    private mutating func placeBoulders(above depth: Int, _ random: inout SplitMix64) {
        for y in 8..<(depth - 1) {
            for x in 0..<width where random.unit() < 0.012 {
                let canRest = self[x, y + 1].material.toughness != nil && !isInRoom(x, y)
                if canRest, self[x, y].material.toughness != nil, self[x, y].ore == nil, !isInRoom(x, y, margin: 2) {
                    self[x, y] = Tile(.boulder)
                }
            }
        }
    }
}

// MARK: Hidden things

extension World {
    /// Open tiles in a layer with firm ground below, which is where anything can stand.
    func ledges(in layer: Layer) -> [Cell] {
        let rows = max(layer.rawValue * Layer.rows, 1)..<((layer.rawValue + 1) * Layer.rows - 1)
        return rows.flatMap { y in
            (1..<(width - 1)).compactMap { x in
                let canStand = !isSolid(x, y) && self[x, y + 1].material.toughness != nil && !isInRoom(x, y)
                return canStand ? Cell(x, y) : nil
            }
        }
    }

    /// Hides the abilities that an older version of the game did not have.
    mutating func hideNewAbilities(notIn finds: Set<Find>) {
        var random = SplitMix64(seed: seed)
        for ability in Ability.allCases.filter({ $0 != .umbrella }).map(Find.ability) where !finds.contains(ability) && !hidden.contains(where: { $0.find == ability }) {
            guard case .ability(let kind) = ability else { continue }
            let free = ledges(in: kind.layer).filter { ledge in !hidden.contains { $0.cell == ledge } && !hidesFinn(ledge) }
            hidden.append(HiddenFind(find: ability, cell: free.randomElement(using: &random) ?? digPocket(near: kind.layer.rawValue * Layer.rows + 10, &random)))
        }
    }

    /// Every layer hides Elara, the stamps of its places and any ability, spread from its top to its floor.
    private mutating func hideFinds(_ random: inout SplitMix64) {
        for layer in Layer.allCases {
            let finds = Ability.allCases.filter { $0.layer == layer && $0 != .umbrella }.map(Find.ability)
                + Place.allCases.filter { $0.layer == layer }.map(Find.stamp) + [.elara(layer)]
            let ledges = ledges(in: layer)
            for (index, find) in finds.enumerated() where !hidden.contains(where: { $0.find == find }) {
                let band = layer.rawValue * Layer.rows + index * Layer.rows / finds.count
                let nearby = ledges.filter { ledge in
                    abs(ledge.y - band - 5) <= 7 && !hidden.contains { $0.cell == ledge }
                }
                let cell = nearby.randomElement(using: &random) ?? digPocket(near: band + 5, &random)
                hidden.append(HiddenFind(find: find, cell: cell))
            }
        }
    }

    mutating func digPocket(near row: Int, _ random: inout SplitMix64) -> Cell {
        // Never in or under the shell of a vault, where it could not be reached without the mirror lamp, nor in a room.
        // The nearest row from here down that has a place.
        var cell = Cell(width / 2, row)
        for y in row..<(row + 40) {
            let free = (2..<(width - 2)).filter { x in
                (-2...1).allSatisfy { !isInRoom(x, y + $0) }
                    && !(plan >= 5 && Self.isFirstFloor(x, y))
                    && !(-6...6).contains { step in (-4...4).contains { self[x + step, y + $0].material == .seal } }
            }
            if let x = free.randomElement(using: &random) { cell = Cell(x, y); break }
        }
        self[cell.x, cell.y] = Tile(.air)
        self[cell.x, cell.y - 1] = Tile(.air)
        if self[cell.x, cell.y - 2].material == .boulder { self[cell.x, cell.y - 2] = Tile(.clay) }
        self[cell.x, cell.y + 1] = Tile(.stone)
        return cell
    }

    private mutating func placeVents(_ random: inout SplitMix64) {
        let taken = Set(hidden.map(\.cell))
        var ledges = ledges(in: .fireAndIce).filter { ledge in
            !taken.contains(ledge) && !isSolid(ledge.x, ledge.y - 1)
        }
        ledges.shuffle(using: &random)
        for cell in ledges where vents.count < 14 {
            guard vents.allSatisfy({ abs($0.cell.x - cell.x) + abs($0.cell.y - cell.y) > 5 }) else { continue }
            vents.append(Vent(cell: cell, offset: random.unit() * Vent.period))
        }
    }
}

// MARK: Saving

/// Tiles are saved as one byte each, which keeps a whole mountain to a few kilobytes.
extension World {
    private enum Keys: String, CodingKey { case width, height, seed, plan, places, tiles, damage, hidden, vents, nursery, voice, rooms, water, restless, stashes, opened }

    public func encode(to encoder: any Encoder) throws {
        var box = encoder.container(keyedBy: Keys.self)
        try box.encode(width, forKey: .width)
        try box.encode(height, forKey: .height)
        try box.encode(seed, forKey: .seed)
        try box.encode(plan, forKey: .plan)
        try box.encode(SidePlace.newestPlan, forKey: .places)
        let bytes = tiles.map { $0.material.rawValue | ($0.ore.map { $0.rawValue + 1 } ?? 0) << 4 }
        try box.encode(Data(bytes), forKey: .tiles)
        let damaged = tiles.indices.filter { tiles[$0].damage > 0 }
        try box.encode(Dictionary(uniqueKeysWithValues: damaged.map { ($0, tiles[$0].damage) }), forKey: .damage)
        try box.encode(hidden, forKey: .hidden)
        try box.encode(vents, forKey: .vents)
        try box.encodeIfPresent(nursery, forKey: .nursery)
        try box.encodeIfPresent(voice, forKey: .voice)
        try box.encode(stashes, forKey: .stashes)
        try box.encode(opened, forKey: .opened)
        try box.encode(rooms, forKey: .rooms)
        try box.encode(Data(waterLevels), forKey: .water)
        try box.encode(restless.sorted { ($0.y, $0.x) < ($1.y, $1.x) }, forKey: .restless)
    }

    public init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: Keys.self)
        width = try box.decode(Int.self, forKey: .width)
        height = try box.decode(Int.self, forKey: .height)
        seed = try box.decode(UInt64.self, forKey: .seed)
        plan = try box.decode(Int.self, forKey: .plan)
        hidden = try box.decode([HiddenFind].self, forKey: .hidden)
        vents = try box.decode([Vent].self, forKey: .vents)
        nursery = try box.decodeIfPresent(Cell.self, forKey: .nursery)
        rooms = try box.decode([PlacedRoom].self, forKey: .rooms)
        waterLevels = Array(try box.decode(Data.self, forKey: .water))
        restless = Set(try box.decode([Cell].self, forKey: .restless))
        let bytes = try box.decode(Data.self, forKey: .tiles)
        let damage = try box.decode([Int: Double].self, forKey: .damage)
        func corrupt(_ reason: String) -> DecodingError {
            .dataCorruptedError(forKey: .tiles, in: box, debugDescription: reason)
        }
        guard width > 0, height > 0, bytes.count == width * height, waterLevels.count == bytes.count else { throw corrupt("wrong size") }
        tiles = try bytes.map { byte in
            guard let material = Material(rawValue: byte & 15) else { throw corrupt("bad tile") }
            guard byte >> 4 > 0 else { return Tile(material) }
            guard let ore = Ore(rawValue: byte >> 4 - 1) else { throw corrupt("bad ore") }
            return Tile(material, ore: ore)
        }
        for (index, amount) in damage where tiles.indices.contains(index) { tiles[index].damage = amount }
        opened = try box.decodeIfPresent([Cell].self, forKey: .opened) ?? []
        stashes = try box.decodeIfPresent([Stash].self, forKey: .stashes) ?? newStashes()
        // A save from when he could only be found at the very end.
        if seed != 0, nursery == nil { voice = try box.decodeIfPresent(Cell.self, forKey: .voice) ?? quietSpot() }
        if seed != 0, try box.decodeIfPresent(Int.self, forKey: .places) != SidePlace.newestPlan { layPlacesAgain() }
    }

    /// For a save that has none of the places beside the mountain, or older ones. The mountain itself stays as it is.
    private mutating func layPlacesAgain() {
        let end = Self.mountainHeight
        guard height >= end else { return }
        let count = width * (Self.fullHeight - end)
        tiles = tiles.prefix(width * end) + Array(repeating: Tile(.bedrock), count: count)
        waterLevels = waterLevels.prefix(width * end) + Array(repeating: 0, count: count)
        height = Self.fullHeight
        rooms.removeAll { $0.corner.y >= end }
        hidden.removeAll { $0.cell.y >= end }
        vents.removeAll { $0.cell.y >= end }
        restless = restless.filter { $0.y < end }
        layPlaces()
    }
}
