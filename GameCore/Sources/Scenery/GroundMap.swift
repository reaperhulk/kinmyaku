import GameCore

/// File names in Assets/World/Ground. A material's place here is its number in the ground map.
public enum GroundMaterial {
    public static let names = [
        "soil", "clay", "stone", "hard", "wall1", "wall2",
        "snow", "ice", "basalt", "ember", "icewall", "basaltwall",
        "sand", "rose", "zellige", "rosewall", "tombwall",
        "redearth", "opal", "fossil", "baobab", "redwall", "rootwall",
        "causeway", "limestone", "mossbank", "mosaic", "seawall", "grottowall", "seamrock", "seamwall",
    ]
    public static func number(_ name: String) -> UInt8 { UInt8(names.firstIndex(of: name)!) }
}

/// The mountain as the ground shader sees it: four bytes a tile, for material + 1, wall, damage
/// or water, and freshness.
public struct GroundMap: Sendable {
    public let width, height: Int
    public private(set) var texels: [SIMD4<UInt8>]
    /// True when some of the rows hold water.
    public private(set) var hasWater = false

    /// Rows beyond the screen that the shader may look at, for bent edges and for lamps just out of sight.
    private static let margin = 6

    /// Ground made by hand, for a scene that is not in the mountain.
    public init(width: Int, height: Int, texels: [SIMD4<UInt8>]) {
        precondition(texels.count == width * height)
        (self.width, self.height, self.texels) = (width, height, texels)
        hasWater = texels.contains { $0.x == 0 && $0.z > 0 }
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
                texels[y * width + x] = SIMD4(
                    open ? 0 : Self.ground(tile.material, x, y) + 1, Self.wall(x, y),
                    open ? UInt8(water) : UInt8(min(max(damage, 0), 1) * 255), open ? cuts.freshness(of: Cell(x, y), at: time) : 0)
            }
        }
    }

    static let seamTop = Layer.rows * Layer.allCases.count

    static func ground(_ material: GameCore.Material, _ x: Int, _ y: Int) -> UInt8 {
        if y >= seamTop { return GroundMaterial.number("seamrock") }
        let name = switch (Layer.at(depth: y), material) {
        case (_, .seal): "zellige"
        case (_, .sand): "sand"
        case (.cedarRoots, .soil): "soil"
        case (.cedarRoots, .clay): "clay"
        case (.cedarRoots, .stone): "stone"
        case (.fireAndIce, .soil), (.fireAndIce, .clay): "snow"
        case (.fireAndIce, .stone): isFire(x, y) ? "basalt" : "ice"
        case (.fireAndIce, .hardRock): "ember"
        case (.roseCity, .soil), (.roseCity, .clay): "rose"
        case (.roseCity, .stone): patch(x, y, size: 6) > 0.62 ? "sand" : "rose"
        case (.roseCity, .hardRock): "zellige"
        case (.redEarth, .soil), (.redEarth, .clay): "redearth"
        case (.redEarth, .stone): patch(x, y, size: 7) > 0.55 ? "baobab" : "fossil"
        case (.redEarth, .hardRock): "opal"
        case (.edgeOfTheSea, .soil), (.edgeOfTheSea, .clay): "mossbank"
        case (.edgeOfTheSea, .stone): "limestone"
        case (.edgeOfTheSea, .hardRock): "causeway"
        case (.edgeOfTheSea, .denseRock): "mosaic"
        default: "hard"
        }
        return GroundMaterial.number(name)
    }

    static func wall(_ x: Int, _ y: Int) -> UInt8 {
        let second = patch(x, y, size: 9) > 0.5
        let name = if y >= seamTop { "seamwall" } else {
            switch Layer.at(depth: y) {
            case .cedarRoots: y < Layer.rows / 2 ? "wall1" : "wall2"
            case .fireAndIce: isFire(x, y) ? "basaltwall" : "icewall"
            case .roseCity: second ? "tombwall" : "rosewall"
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
