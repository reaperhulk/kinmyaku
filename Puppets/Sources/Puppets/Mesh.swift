/// A flat colour. The renderer looks these up in the Great Wave palette.
/// Raw values from 64 up give off light: draw them at full strength whatever the lamplight.
public enum Ink: UInt32, CaseIterable, Sendable {
    case key, wood, wood2, steel, straw, trousers, trousers2, boot, boot2, coat, coat2, trim, sash
    case skin, skin2, blush, white, hair, lip, streak, streak2, rib, dark, smear, paperOut
    case seal, tabby, fawn, cream, ear, nose, apricot
    case fair, ginger, ginger2, tartan, tartan2, moss, bear, bear2, tan
    case copper, silver, amethyst, gold, opal, pearl
    case violet, pine, pine2
    /// For the villagers.
    case indigo, plum, rose, teal, mustard, olive, olive2, umber, umber2
    case slate
    /// Finn's clothes.
    case caramel = 80, caramel2, sage, sage2, fox, navy
    case glowPaper = 64, glowCore, glowEye, glowLava

    public var givesLight: Bool { rawValue >= 64 }

    /// sRGB, as in Art/styles/greatwave.py.
    public var hex: UInt32 {
        switch self {
        case .key: 0x14284a
        case .wood: 0x94683f
        case .wood2: 0x3a3a48
        case .steel: 0xc2cbc0
        case .straw: 0xcfa964
        case .trousers: 0x55667c
        case .trousers2: 0x3b4d68
        case .boot: 0x8a5236
        case .boot2: 0x5e3c36
        case .coat: 0x24517f
        case .coat2: 0x1b3d66
        case .trim: 0xecdcb6
        case .sash: 0xb8492f
        case .skin: 0xefd3a6
        case .skin2: 0xcfa273
        case .blush: 0xdc9474
        case .white, .smear: 0xf4e8c8
        case .hair: 0x1c1c3c
        case .lip: 0xab4030
        case .violet: 0x553080
        case .pine: 0x31524c
        case .pine2: 0x243d40
        case .streak: 0x7d4aa8
        case .streak2: 0xb48ccc
        case .rib: 0xa8623a
        case .dark: 0x1c2a44
        case .paperOut: 0x8d8a78
        case .seal: 0x4b3a3c
        case .tabby: 0x9b8a76
        case .fawn: 0xd3bc96
        case .cream: 0xf1e4c4
        case .ear: 0xd8ae94
        case .nose: 0xc06a4e
        case .apricot: 0xc98f56
        case .fair: 0xf5dcb6
        case .ginger: 0xb4562a
        case .ginger2: 0xd68646
        case .tartan: 0xb23a30
        case .tartan2: 0x6a2c3a
        case .moss: 0x7d9a68
        case .bear: 0x7c4630
        case .bear2: 0x5f3428
        case .tan: 0xcfa066
        case .copper: 0xb86a44
        case .silver: 0xa9bab8
        case .amethyst: 0x8464ac
        case .gold: 0xd6a544
        case .opal: 0x8fc4bc
        case .pearl: 0xf0e2d4
        case .indigo: 0x35467c
        case .plum: 0x6f4260
        case .rose: 0xd08f80
        case .teal: 0x4f8a8c
        case .mustard: 0xc6953f
        case .olive: 0xe0b886
        case .olive2: 0xba8a5c
        case .umber: 0x9c6746
        case .umber2: 0x744832
        case .glowPaper: 0xe2a24c
        case .glowCore: 0xf8df9c
        case .glowEye: 0x62aec8
        case .glowLava: 0xf0923e
        case .slate: 0x68738a
        case .caramel: 0xb5773a
        case .caramel2: 0x8a5529
        case .sage: 0xb3bb92
        case .sage2: 0x8b9870
        case .fox: 0xd97a45
        case .navy: 0x35507e
        }
    }
}

public struct Vertex: Sendable, Equatable, BitwiseCopyable {
    /// In tiles, in the same space as `Player.position`.
    public var position: SIMD2<Float>
    /// Add this times the line thickness, in tiles, to the position. Zero for fills.
    public var offset: SIMD2<Float>
    /// `Ink.rawValue`.
    public var ink: UInt32
}

/// Triangles for one character, back to front, so they need no depth test inside the character.
/// Keep one and pass it to `draw(into:)` each frame, so that its storage is reused.
public struct Mesh: Sendable {
    public internal(set) var vertices: [Vertex] = []
    public internal(set) var indices: [UInt32] = []

    public init() {}

    mutating func clear() {
        vertices.removeAll(keepingCapacity: true)
        indices.removeAll(keepingCapacity: true)
    }

    private mutating func add(_ points: [Point], _ ink: Ink) -> UInt32 {
        let base = UInt32(vertices.count)
        for p in points { add(p, ink) }
        return base
    }

    private mutating func add(_ point: Point, _ ink: Ink) {
        vertices.append(Vertex(position: SIMD2<Float>(point / Puppet.unitsPerTile), offset: .zero, ink: ink.rawValue))
    }

    /// One by one, because a list made for them would need memory of its own every time.
    private mutating func triangle(_ a: UInt32, _ b: UInt32, _ c: UInt32) {
        indices.append(a)
        indices.append(b)
        indices.append(c)
    }

    /// Fills points that move with `shape`, then draws its key line.
    mutating func fill(_ shape: Shape, _ ink: Ink, line: Double = 1, by move: (Point) -> Point) {
        let points = shape.points.map(move)
        let base = add(points, ink)
        for i in shape.triangles { indices.append(base + UInt32(i)) }
        if line > 0 { stroke(points, .key, line, closed: true) }
    }

    /// Fills the edges made by `ribbon`.
    mutating func band(_ edges: [Point], _ ink: Ink, line: Double = 1) {
        let base = add(edges, ink), last = base + UInt32(edges.count - 1)
        for i in 0..<UInt32(edges.count / 2 - 1) {
            triangle(base + i, base + i + 1, last - i)
            triangle(base + i + 1, last - 1 - i, last - i)
        }
        if line > 0 { stroke(edges, .key, line, closed: true) }
    }

    /// Fills an outline that can be seen whole from its middle, such as an ellipse.
    mutating func round(_ points: [Point], _ ink: Ink, line: Double = 1) {
        let center = points.reduce(.zero, +) / Double(points.count)
        let base = add(points, ink), n = UInt32(points.count)
        add(center, ink)
        for i in 0..<n { triangle(base + i, base + (i + 1) % n, base + n) }
        if line > 0 { stroke(points, .key, line, closed: true) }
    }

    /// Draws a line whose thickness the renderer sets.
    mutating func stroke(_ points: [Point], _ ink: Ink, _ weight: Double, closed: Bool = false) {
        let n = points.count
        guard n > 1 else { return }
        let base = UInt32(vertices.count)
        for i in 0..<n {
            let before = points[i] - points[closed ? (i + n - 1) % n : max(i - 1, 0)]
            let after = points[closed ? (i + 1) % n : min(i + 1, n - 1)] - points[i]
            let a = before / (length(before) + 1e-9), b = after / (length(after) + 1e-9)
            var along = a + b
            along = length(along) < 1e-3 ? Point(-b.y, b.x) : along / length(along)
            // Lengthen the corner so both sides keep their thickness, but never into a long spike.
            let used = length(after) > 1e-6 ? b : a
            let miter = 1 / max(abs(along.x * used.x + along.y * used.y), 0.6)
            let side = Point(-along.y, along.x) * (miter * weight / 2)
            let cap = closed || (i > 0 && i < n - 1) ? Point.zero : along * (weight / 2 * (i == 0 ? -1 : 1))
            let position = SIMD2<Float>(points[i] / Puppet.unitsPerTile)
            vertices.append(Vertex(position: position, offset: SIMD2<Float>(cap + side), ink: ink.rawValue))
            vertices.append(Vertex(position: position, offset: SIMD2<Float>(cap - side), ink: ink.rawValue))
        }
        for i in 0..<UInt32(closed ? n : n - 1) {
            let a = base + i * 2, b = base + (i + 1) % UInt32(n) * 2
            triangle(a, a + 1, b)
            triangle(b, a + 1, b + 1)
        }
    }
}

public enum Puppet {
    /// Sets the size of the characters. The miner stands about this many units tall.
    static let unitsPerTile = 430.0
    /// A good line thickness, in tiles, for a screen showing about 8 tiles across.
    public static let lineThickness: Float = 0.0115
}
