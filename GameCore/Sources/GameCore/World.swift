public enum Material: UInt8, Codable, Sendable, CaseIterable {
    case air, soil, clay, stone, hardRock, boulder, bedrock

    /// Damage needed to break the tile, or nil when it cannot be dug.
    public var toughness: Double? {
        switch self {
        case .air, .bedrock, .boulder: nil
        case .soil: 2
        case .clay: 3
        case .stone: 6
        case .hardRock: 12
        }
    }

    /// Lowest pickaxe level that can damage the tile.
    public var requiredPickaxe: Int {
        switch self {
        case .hardRock: 2
        case .stone: 1
        default: 0
        }
    }
}

public enum Ore: UInt8, Codable, Sendable, CaseIterable, Hashable {
    case copper, silver, amethyst, gold

    /// Coins earned when sold. Gold is never sold: it repairs the village.
    public var value: Int {
        switch self {
        case .copper: 5
        case .silver: 14
        case .amethyst: 40
        case .gold: 0
        }
    }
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
    case cedarRoots, fireAndIce, roseCity

    public static let rows = 60

    public static func at(depth y: Int) -> Layer {
        Layer(rawValue: min(max(y, 0) / rows, allCases.count - 1))!
    }
}

public struct World: Codable, Sendable {
    public let width: Int
    public let height: Int
    public let seed: UInt64
    private var tiles: [Tile]

    /// An empty world with solid borders, for tests and hand-made rooms.
    public init(width: Int, height: Int, fill: Material = .air) {
        self.width = width
        self.height = height
        seed = 0
        tiles = Array(repeating: Tile(fill), count: width * height)
    }

    /// Row 0 is the first row of ground. Negative rows are open sky above the village.
    public subscript(x: Int, y: Int) -> Tile {
        get {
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

    public init(seed: UInt64, width: Int = 40) {
        self.width = width
        self.seed = seed
        height = Layer.rows * Layer.allCases.count
        tiles = []
        tiles.reserveCapacity(width * height)
        var random = SplitMix64(seed: seed)

        for y in 0..<height {
            let layer = Layer.at(depth: y)
            let within = Double(y % Layer.rows) / Double(Layer.rows)
            for _ in 0..<width {
                tiles.append(Self.ground(y: y, layer: layer, within: within, random: &random))
            }
        }
        carveCaves(&random)
        placeVeins(&random)
        topUpGold(&random)
        placeBoulders(&random)
    }

    /// Enough in every layer that all the village repairs can be made in any mountain.
    static let minimumGoldPerLayer = 14

    private mutating func topUpGold(_ random: inout SplitMix64) {
        for layer in Layer.allCases {
            let rows = (layer.rawValue * Layer.rows + 4)..<((layer.rawValue + 1) * Layer.rows)
            var found = 0
            for y in rows { for x in 0..<width where self[x, y].ore == .gold { found += 1 } }
            while found < Self.minimumGoldPerLayer {
                let x = Int(random.unit() * Double(width))
                let y = rows.lowerBound + Int(random.unit() * Double(rows.count))
                guard self[x, y].material.toughness != nil, self[x, y].ore == nil else { continue }
                self[x, y].ore = .gold
                found += 1
            }
        }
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
        }
    }

    private mutating func carveCaves(_ random: inout SplitMix64) {
        var y = 9
        while y < height - 6 {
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

    private mutating func placeVeins(_ random: inout SplitMix64) {
        for y in stride(from: 3, to: height - 2, by: 3) {
            for _ in 0..<2 {
                let ore = Self.pickOre(layer: Layer.at(depth: y), roll: random.unit())
                var x = Int(random.unit() * Double(width))
                var row = y
                for _ in 0..<(2 + Int(random.unit() * 3)) {
                    if self[x, row].material.toughness != nil { self[x, row].ore = ore }
                    if random.unit() < 0.6 { x += random.unit() < 0.5 ? -1 : 1 } else { row += 1 }
                }
            }
        }
    }

    private static func pickOre(layer: Layer, roll: Double) -> Ore {
        switch layer {
        case .cedarRoots: roll < 0.68 ? .copper : roll < 0.88 ? .silver : .gold
        case .fireAndIce: roll < 0.25 ? .copper : roll < 0.70 ? .silver : roll < 0.84 ? .amethyst : .gold
        case .roseCity: roll < 0.30 ? .silver : roll < 0.78 ? .amethyst : .gold
        }
    }

    private mutating func placeBoulders(_ random: inout SplitMix64) {
        for y in 8..<(height - 1) {
            for x in 0..<width where random.unit() < 0.012 {
                let canRest = self[x, y + 1].material.toughness != nil
                if canRest, self[x, y].material.toughness != nil, self[x, y].ore == nil {
                    self[x, y] = Tile(.boulder)
                }
            }
        }
    }
}
