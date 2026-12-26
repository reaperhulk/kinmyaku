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
    case caramel, caramel2, sage, sage2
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
        }
    }
}

/// A corner of a figure, in 16 bytes, because tens of thousands of them are copied for each picture. Must match `FigureVertex` in Parts.h.
public struct Vertex: Sendable, Equatable, BitwiseCopyable {
    /// In tiles, in the same space as `Player.position`.
    public var position: SIMD2<Float>
    private var way: SIMD2<Float16>
    private var number: UInt16
    private var spare: UInt16 = 0

    init(position: SIMD2<Float>, offset: SIMD2<Float>, ink: UInt32) {
        (self.position, way, number) = (position, SIMD2<Float16>(offset), UInt16(truncatingIfNeeded: ink))
    }

    /// Add this times the line thickness, in tiles, to the position. Zero for fills. Half a `Float` is exact to a thousandth of a line.
    public var offset: SIMD2<Float> {
        get { SIMD2<Float>(way) }
        set { way = SIMD2<Float16>(newValue) }
    }
    /// `Ink.rawValue`.
    public var ink: UInt32 { UInt32(number) }
}

/// A run of points, wherever they are kept.
typealias Points = UnsafeBufferPointer<Point>

/// Triangles for one character, back to front, so they need no depth test inside the character.
/// Keep one and pass it to `draw(into:)` each frame, so that its storage is reused. None has nearly as many as 65,536 corners.
public struct Mesh: Sendable {
    public internal(set) var vertices: [Vertex] = []
    public internal(set) var indices: [UInt16] = []

    public init() {}

    /// Moves the whole drawing, by tiles.
    mutating func move(by way: SIMD2<Float>) {
        guard way != .zero else { return }
        vertices.withUnsafeMutableBufferPointer { for i in $0.indices { $0[i].position += way } }
    }

    mutating func clear() {
        vertices.removeAll(keepingCapacity: true)
        indices.removeAll(keepingCapacity: true)
    }

    /// Six numbers of 32 bits for each corner, and one for each index, as the tools in Art read them.
    public var forTools: (corners: [UInt32], order: [UInt32]) {
        (vertices.flatMap { [$0.position.x.bitPattern, $0.position.y.bitPattern, $0.offset.x.bitPattern, $0.offset.y.bitPattern, $0.ink, 0] }, indices.map(UInt32.init))
    }

    private mutating func add(_ points: Points, _ ink: Ink) -> UInt32 {
        let base = UInt32(vertices.count)
        vertices.add(points.count) { corners in
            for i in points.indices {
                corners.initializeElement(at: i, to: Vertex(position: SIMD2<Float>(points[i] / Puppet.unitsPerTile), offset: .zero, ink: ink.rawValue))
            }
        }
        return base
    }

    private mutating func add(_ point: Point, _ ink: Ink) {
        vertices.append(Vertex(position: SIMD2<Float>(point / Puppet.unitsPerTile), offset: .zero, ink: ink.rawValue))
    }

    /// Fills points that move with `shape`, then draws its key line.
    mutating func fill(_ shape: Shape, _ ink: Ink, line: Double = 1, by move: (Point) -> Point) {
        let points = shape.points.map(move)
        let base = points.withUnsafeBufferPointer { add($0, ink) }
        indices.add(shape.triangles.count) { order in
            for i in shape.triangles.indices { order.initializeElement(at: i, to: UInt16(truncatingIfNeeded: base + UInt32(shape.triangles[i]))) }
        }
        if line > 0 { stroke(points, .key, line, closed: true) }
    }

    /// Fills the edges made by `ribbon`.
    mutating func band(_ edges: [Point], _ ink: Ink, line: Double = 1) {
        let base = edges.withUnsafeBufferPointer { add($0, ink) }, last = base + UInt32(edges.count - 1)
        let pieces = edges.count / 2 - 1
        indices.add(6 * pieces) { order in
            for place in 0..<pieces {
                let i = UInt32(place)
                order.put(6 * place, base + i, base + i + 1, last - i)
                order.put(6 * place + 3, base + i + 1, last - 1 - i, last - i)
            }
        }
        if line > 0 { stroke(edges, .key, line, closed: true) }
    }

    /// Fills an outline that can be seen whole from its middle, such as an ellipse.
    mutating func round(_ points: [Point], _ ink: Ink, line: Double = 1) { points.withUnsafeBufferPointer { round($0, ink, line: line) } }

    mutating func round(_ points: Points, _ ink: Ink, line: Double = 1) {
        let center = points.reduce(.zero, +) / Double(points.count)
        let base = add(points, ink), n = UInt32(points.count)
        add(center, ink)
        indices.add(3 * points.count) { order in
            for place in 0..<points.count {
                let i = UInt32(place)
                order.put(3 * place, base + i, base + (i + 1 == n ? 0 : i + 1), base + n)
            }
        }
        if line > 0 { stroke(points, .key, line, closed: true) }
    }

    /// Draws a line whose thickness the renderer sets.
    mutating func stroke(_ points: [Point], _ ink: Ink, _ weight: Double, closed: Bool = false) {
        points.withUnsafeBufferPointer { stroke($0, ink, weight, closed: closed) }
    }

    mutating func stroke(_ points: Points, _ ink: Ink, _ weight: Double, closed: Bool = false) {
        let n = points.count
        guard n > 1 else { return }
        let base = UInt32(vertices.count), last = n - 1
        vertices.add(2 * n) { corners in
            // Which way the piece before a point runs. That is the way of the piece after the one before, so each is worked out once.
            var a = Point.zero, aRuns = false
            if closed {
                let before = points[0] - points[last], far = length(before)
                (a, aRuns) = (before / (far + 1e-9), far > 1e-6)
            }
            for i in 0..<n {
                let after = (i < last ? points[i + 1] : closed ? points[0] : points[i]) - points[i], far = length(after)
                let b = after / (far + 1e-9), bRuns = far > 1e-6
                defer { (a, aRuns) = (b, bRuns) }
                var along = a + b
                let side: Point
                let square = along.x * along.x + along.y * along.y
                // Lengthen the corner so both sides keep their thickness, but never into a long spike.
                if aRuns, bRuns, square > 1.44 {
                    // The usual gentle corner. Half of the sum of two ways is as long as the cosine of the angle that each makes with it,
                    // so its square gives the length without any roots.
                    side = Point(-along.y, along.x) * (weight / square)
                } else {
                    let sum = square.squareRoot()
                    along = sum < 1e-3 ? Point(-b.y, b.x) : along / sum
                    let used = bRuns ? b : a
                    side = Point(-along.y, along.x) * (weight / 2 / max(abs(along.x * used.x + along.y * used.y), 0.6))
                }
                let cap = closed || (i > 0 && i < last) ? Point.zero : along * (weight / 2 * (i == 0 ? -1 : 1))
                let position = SIMD2<Float>(points[i] / Puppet.unitsPerTile)
                corners.initializeElement(at: 2 * i, to: Vertex(position: position, offset: SIMD2<Float>(cap + side), ink: ink.rawValue))
                corners.initializeElement(at: 2 * i + 1, to: Vertex(position: position, offset: SIMD2<Float>(cap - side), ink: ink.rawValue))
            }
        }
        let pieces = closed ? n : n - 1
        indices.add(6 * pieces) { order in
            for i in 0..<pieces {
                let a = base + UInt32(i) * 2, b = i < last ? a + 2 : base
                order.put(6 * i, a, a + 1, b)
                order.put(6 * i + 3, b, a + 1, b + 1)
            }
        }
    }
}

private extension UnsafeMutableBufferPointer<UInt16> {
    func put(_ place: Int, _ a: UInt32, _ b: UInt32, _ c: UInt32) {
        initializeElement(at: place, to: UInt16(truncatingIfNeeded: a))
        initializeElement(at: place + 1, to: UInt16(truncatingIfNeeded: b))
        initializeElement(at: place + 2, to: UInt16(truncatingIfNeeded: c))
    }
}

private extension Array where Element: BitwiseCopyable {
    /// Adds this many at once. They are made beside the list and copied over, which is much quicker than one by one.
    mutating func add(_ more: Int, _ make: (UnsafeMutableBufferPointer<Element>) -> Void) {
        withUnsafeTemporaryAllocation(of: Element.self, capacity: more) {
            make($0)
            append(contentsOf: UnsafeBufferPointer($0))
        }
    }
}

public enum Puppet {
    /// Sets the size of the characters. The miner stands about this many units tall.
    static let unitsPerTile = 430.0
    /// A good line thickness, in tiles, for a screen showing about 8 tiles across.
    public static let lineThickness: Float = 0.0115
}
