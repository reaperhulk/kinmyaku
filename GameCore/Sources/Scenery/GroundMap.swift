import GameCore

/// File names in Assets/World/Ground. A material's place here is its number in the ground map.
public enum GroundMaterial {
    public static let names = [
        "soil", "clay", "stone", "hard", "wall1", "wall2",
        "snow", "ice", "basalt", "ember", "icewall", "basaltwall",
        "sand", "rose", "zellige", "rosewall", "tombwall",
        "redearth", "opal", "fossil", "baobab", "redwall", "rootwall",
        "causeway", "limestone", "mossbank", "mosaic", "seawall", "grottowall", "seamrock", "seamwall",
        "frostroot", "meltstone", "redsand", "tidemud", "goldreef",
        "gravel", "ash", "ochre", "quartz", "coralrock", "drystone",
        "cedarwall", "strata", "bluewall", "mudbrick", "glyphwall",
    ]
    private static let numbers = Dictionary(uniqueKeysWithValues: names.enumerated().map { ($1, UInt8($0)) })
    public static func number(_ name: String) -> UInt8 { numbers[name]! }
}

/// Some of the materials, by number.
public struct GroundSet: Equatable, Sendable {
    private var bits: UInt64 = 0
    public init() {}

    public var count: Int { bits.nonzeroBitCount }
    public var numbers: [Int] { (0..<64).filter(contains) }
    public func contains(_ number: Int) -> Bool { bits >> UInt64(number) & 1 == 1 }
    public mutating func insert(_ number: UInt8) { bits |= 1 << UInt64(number) }
}

/// The mountain as the ground shader sees it: four bytes a tile, for material + 1, wall, damage
/// or water, and freshness.
public struct GroundMap: Sendable {
    public let width, height: Int
    public private(set) var texels: [SIMD4<UInt8>]
    /// True when some of the rows hold water.
    public private(set) var hasWater = false
    /// Every material that the shader can find in the map. The empty rows hold number 0.
    public private(set) var grounds = GroundMap.nothing
    private static let nothing = { var set = GroundSet(); set.insert(0); return set }()

    /// Rows beyond the screen that the shader may look at, for bent edges and for lamps just out of sight.
    private static let margin = 6

    /// Ground made by hand, for a scene that is not in the mountain.
    public init(width: Int, height: Int, texels: [SIMD4<UInt8>]) {
        precondition(texels.count == width * height)
        (self.width, self.height, self.texels) = (width, height, texels)
        hasWater = texels.contains { $0.x == 0 && $0.z > 0 }
        for texel in texels {
            if texel.x > 0 { grounds.insert(texel.x - 1) }
            grounds.insert(texel.y)
        }
    }

    /// Fills in only the rows that can be seen. The rest of the mountain is left open.
    public init(_ world: World, cuts: FreshCuts, at time: Double, rows: ClosedRange<Int>) {
        width = world.width
        // One more row, for the rock under the mountain.
        height = world.height + 1
        texels = Array(repeating: .zero, count: width * height)
        let first = max(0, rows.lowerBound - Self.margin), end = min(height, rows.upperBound + Self.margin + 1)
        guard first < end else { return }
        for y in first..<end {
            for x in 0..<width {
                let tile = world[x, y]
                // Boulders are drawn as things, because they shake and fall.
                let open = tile.material == .air || tile.material == .boulder
                let damage = tile.damage / (tile.material.toughness ?? 1)
                let water = open ? min(world.water(x, y), World.fullWater) * 255 / World.fullWater : 0
                if water > 0 { hasWater = true }
                let ground = open ? 0 : Self.numbers.ground(tile.material, x, y) + 1, wall = Self.numbers.wall(x, y)
                if ground > 0 { grounds.insert(ground - 1) }
                grounds.insert(wall)
                texels[y * width + x] = SIMD4(
                    ground, wall,
                    open ? UInt8(water) : UInt8(min(max(damage, 0), 1) * 255), open ? cuts.freshness(of: Cell(x, y), at: time) : 0)
            }
        }
    }

    /// What maps will hold while the eye is no more than about ten rows from here.
    public static func grounds(_ world: World, near row: Float) -> GroundSet {
        var near = nothing
        let last = world.height
        for y in min(max(0, Int(row) - 27), last)...min(max(0, Int(row) + 27), last) {
            for x in 0..<world.width {
                let material = world[x, y].material
                if material != .air, material != .boulder { near.insert(numbers.ground(material, x, y)) }
                near.insert(numbers.wall(x, y))
            }
        }
        return near
    }

    /// Every answer of `ground` and `wall` for the mountain, worked out once, because the map is made anew for each frame.
    private struct Numbers {
        private static let width = 40, height = World.fullHeight + 1
        private var grounds: [UInt8] = [], walls: [UInt8] = []

        init() {
            let places = (0..<Self.height).flatMap { y in (0..<Self.width).map { ($0, y) } }
            walls = places.map { GroundMap.wall($0.0, $0.1) }
            for material in GameCore.Material.allCases { grounds += places.map { GroundMap.ground(material, $0.0, $0.1) } }
        }

        func ground(_ material: GameCore.Material, _ x: Int, _ y: Int) -> UInt8 {
            guard x < Self.width, y < Self.height else { return GroundMap.ground(material, x, y) }
            return grounds[(Int(material.rawValue) * Self.height + y) * Self.width + x]
        }

        func wall(_ x: Int, _ y: Int) -> UInt8 { x < Self.width && y < Self.height ? walls[y * Self.width + x] : GroundMap.wall(x, y) }
    }
    private static let numbers = Numbers()

    static let seamTop = Layer.rows * Layer.allCases.count

    /// The name of the ground that a tile shows, for its sounds.
    public static func name(of material: GameCore.Material, at x: Int, _ y: Int) -> String { GroundMaterial.names[Int(ground(material, x, y))] }

    static func ground(_ material: GameCore.Material, _ x: Int, _ y: Int) -> UInt8 {
        if material != .seal, material != .bedrock, material != .sand, let border = border(x, y) { return GroundMaterial.number(border) }
        if World.isSeam(row: y) { return GroundMaterial.number("seamrock") }
        let name = switch (Layer.at(depth: y), material) {
        case (_, .seal): "zellige"
        case (_, .sand): "sand"
        // Walls cut by hand. The mountain's own sides are bare rock.
        case (let layer, .bedrock) where x > 0 && x < 39: ["drystone", "causeway", "mudbrick", "strata", "drystone"][layer.rawValue]
        case (.cedarRoots, .soil): "soil"
        case (.cedarRoots, .clay): "clay"
        case (.cedarRoots, .stone): patch(x, y, size: 6) > 0.68 ? "gravel" : "stone"
        case (.fireAndIce, .soil), (.fireAndIce, .clay): isFire(x, y) ? "ash" : "snow"
        case (.fireAndIce, .stone): isFire(x, y) ? "basalt" : "ice"
        case (.fireAndIce, .hardRock): "ember"
        case (.roseCity, .soil), (.roseCity, .clay): "rose"
        case (.roseCity, .stone): patch(x, y, size: 6) > 0.62 ? "sand" : "rose"
        case (.roseCity, .hardRock): "zellige"
        case (.redEarth, .soil), (.redEarth, .clay): patch(x, y, size: 8) > 0.6 ? "ochre" : "redearth"
        case (.redEarth, .stone): patch(x, y, size: 7) > 0.55 ? "baobab" : "fossil"
        case (.redEarth, .hardRock): "opal"
        case (.redEarth, .denseRock): "quartz"
        case (.edgeOfTheSea, .soil), (.edgeOfTheSea, .clay): "mossbank"
        case (.edgeOfTheSea, .stone):
            switch patch(x, y, size: 7) {
            case ..<0.32: "drystone"
            case 0.64...: "coralrock"
            default: "limestone"
            }
        case (.edgeOfTheSea, .hardRock): "causeway"
        case (.edgeOfTheSea, .denseRock): "mosaic"
        default: "hard"
        }
        return GroundMaterial.number(name)
    }

    /// Where two layers meet, the ground has something of both for a few uneven rows.
    private static func border(_ x: Int, _ y: Int) -> String? {
        let below = (y + Layer.rows / 2) / Layer.rows
        guard (1...Layer.allCases.count).contains(below) else { return nil }
        let away = abs(Double(y) + 0.5 - Double(below * Layer.rows))
        return away < 1 + 5 * patch(x, y, size: 4) ? ["frostroot", "meltstone", "redsand", "tidemud", "goldreef"][below - 1] : nil
    }

    static func wall(_ x: Int, _ y: Int) -> UInt8 {
        let roll = patch(x, y, size: 9), second = roll > 0.5, third = patch(x + 400, y, size: 8) > 0.66
        let name = if World.isSeam(row: y) { "seamwall" } else {
            switch Layer.at(depth: y) {
            case .cedarRoots: third ? (second ? "strata" : "cedarwall") : y < Layer.rows / 2 ? "wall1" : "wall2"
            case .fireAndIce: isFire(x, y) ? "basaltwall" : third ? "bluewall" : "icewall"
            case .roseCity: third ? (second ? "glyphwall" : "mudbrick") : second ? "tombwall" : "rosewall"
            case .redEarth: second ? "rootwall" : "redwall"
            case .edgeOfTheSea: second ? "grottowall" : "seawall"
            }
        }
        return GroundMaterial.number(name)
    }

    /// Fire and Ice lies in large patches of each.
    private static func isFire(_ x: Int, _ y: Int) -> Bool { patch(x, y, size: 11) > 0.5 }

    /// Slow noise from 0 to 1 that is the same in every game.
    static func patch(_ x: Int, _ y: Int, size: Double) -> Double {
        func corner(_ x: Int, _ y: Int) -> Double {
            var h = UInt64(bitPattern: Int64(x &* 73_856_093 ^ y &* 19_349_663)) &* 0x9E37_79B9_7F4A_7C15
            h ^= h >> 31
            return Double(h & 0xFFFF) / 65535
        }
        let (u, v) = (Double(x) / size, Double(y) / size)
        let (i, j) = (Int(u.rounded(.down)), Int(v.rounded(.down)))
        func ease(_ t: Double) -> Double { t * t * (3 - 2 * t) }
        let (a, b) = (ease(u - Double(i)), ease(v - Double(j)))
        let top = corner(i, j) * (1 - a) + corner(i + 1, j) * a
        let bottom = corner(i, j + 1) * (1 - a) + corner(i + 1, j + 1) * a
        return top * (1 - b) + bottom * b
    }
}

/// Remembers which tiles were just dug out, so the foam round them can swell and settle.
public struct FreshCuts: Sendable {
    static let length = 0.9
    private var times: [Cell: Double] = [:]

    public init() {}

    public mutating func add(_ cell: Cell, at time: Double) {
        times = times.filter { time - $0.value < Self.length }
        times[cell] = time
    }

    /// 255 just after the cut, falling to 0.
    func freshness(of cell: Cell, at time: Double) -> UInt8 {
        guard let cut = times[cell] else { return 0 }
        let left = 1 - min(max((time - cut) / Self.length, 0), 1)
        return UInt8(left * left * 255)
    }
}
