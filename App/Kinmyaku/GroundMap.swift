import GameCore
import simd

/// The mountain as the ground shader sees it: four bytes a tile, for material + 1, wall, damage and freshness.
struct GroundMap {
    let width, height: Int
    private(set) var texels: [SIMD4<UInt8>]

    /// Rows beyond the screen that the shader may look at, for bent edges and for lamps just out of sight.
    private static let margin = 4

    /// Fills in only the rows that can be seen. The rest of the mountain is left open.
    init(_ world: World, cuts: FreshCuts, at time: Double, rows: ClosedRange<Int>) {
        width = world.width
        height = world.height
        texels = Array(repeating: .zero, count: width * height)
        let first = max(0, rows.lowerBound - Self.margin), end = min(height, rows.upperBound + Self.margin + 1)
        guard first < end else { return }
        for y in first..<end {
            for x in 0..<width {
                let tile = world[x, y]
                // Boulders are drawn as things, because they shake and fall.
                let open = tile.material == .air || tile.material == .boulder
                let damage = tile.damage / (tile.material.toughness ?? 1)
                texels[y * width + x] = SIMD4(
                    open ? 0 : Self.ground(tile.material, x, y) + 1, Self.wall(x, y),
                    UInt8(min(max(damage, 0), 1) * 255), open ? cuts.freshness(of: Cell(x, y), at: time) : 0)
            }
        }
    }

    private static let seamTop = Layer.rows * Layer.allCases.count

    static func ground(_ material: GameCore.Material, _ x: Int, _ y: Int) -> UInt8 {
        if y >= seamTop { return Materials.number("seamrock") }
        let name = switch (Layer.at(depth: y), material) {
        case (.cedarRoots, .soil): "soil"
        case (.cedarRoots, .clay): "clay"
        case (.cedarRoots, .stone): "stone"
        case (.fireAndIce, .soil), (.fireAndIce, .clay): "snow"
        case (.fireAndIce, .stone): isFire(x, y) ? "basalt" : "ice"
        case (.fireAndIce, .hardRock): "ember"
        case (.roseCity, .soil), (.roseCity, .clay): "sand"
        case (.roseCity, .stone): "rose"
        case (.roseCity, .hardRock): "zellige"
        // Red Earth and Edge of the Sea borrow materials until their own are drawn.
        case (.redEarth, .soil), (.redEarth, .clay): "clay"
        case (.redEarth, .stone): "rose"
        case (.redEarth, .denseRock): "ember"
        case (.edgeOfTheSea, .soil), (.edgeOfTheSea, .clay): "sand"
        case (.edgeOfTheSea, .stone): "stone"
        case (.edgeOfTheSea, .hardRock): "basalt"
        case (.edgeOfTheSea, .denseRock): "ice"
        case (.edgeOfTheSea, .ancientRock): "zellige"
        default: "hard"
        }
        return Materials.number(name)
    }

    static func wall(_ x: Int, _ y: Int) -> UInt8 {
        let second = patch(x, y, size: 9) > 0.5
        let name = if y >= seamTop { "rosewall" } else {
            switch Layer.at(depth: y) {
            case .cedarRoots: y < Layer.rows / 2 ? "wall1" : "wall2"
            case .fireAndIce: isFire(x, y) ? "basaltwall" : "icewall"
            case .roseCity: second ? "tombwall" : "rosewall"
            case .redEarth: "rosewall"
            case .edgeOfTheSea: second ? "basaltwall" : "wall2"
            }
        }
        return Materials.number(name)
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
struct FreshCuts {
    static let length = 0.9
    private var times: [Cell: Double] = [:]

    mutating func add(_ cell: Cell, at time: Double) {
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
