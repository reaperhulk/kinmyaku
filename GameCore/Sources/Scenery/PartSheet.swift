import Foundation
import GameCore

/// How a part moves. The words are explained in Art/world/parts.py.
public enum Motion: Sendable, Decodable {
    /// Turns about the pivot.
    case sway(degrees: Float, period: Float)
    /// Pushes the far end sideways, more with distance.
    case bend(amount: Float, period: Float, power: Float, ripple: Float, alongX: Bool)
    case bob(x: Float, y: Float, periodX: Float, periodY: Float)
    case drift(speed: Float, wrap: Float)
    case squash(period: Float, x: SIMD2<Float>, y: SIMD2<Float>)
    case spin(speed: Float)
    case flow(Flow)

    /// Bands of water, lava or sand that run along a part.
    public struct Flow: Sendable, Decodable {
        public let bands, speed: Float
        public let wobble, waves, run, rough: Float?
        /// Colours of the gaps, the bands and every third band.
        public let colors: [String]?
    }

    private enum Keys: String, CodingKey {
        case type, degrees, period, amount, power, ripple, axis, x, y, period_x, speed, wrap
    }

    public init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: Keys.self)
        func number(_ key: Keys) throws -> Float { try box.decode(Float.self, forKey: key) }
        func pair(_ key: Keys) throws -> SIMD2<Float> {
            let list = try box.decode([Float].self, forKey: key)
            return SIMD2(list[0], list[1])
        }
        switch try box.decode(String.self, forKey: .type) {
        case "sway": self = .sway(degrees: try number(.degrees), period: try number(.period))
        case "bend":
            self = .bend(amount: try number(.amount), period: try number(.period), power: try number(.power),
                         ripple: try number(.ripple), alongX: try box.decode(String.self, forKey: .axis) == "x")
        case "bob":
            self = .bob(x: try number(.x), y: try number(.y), periodX: try number(.period_x), periodY: try number(.period))
        case "drift": self = .drift(speed: try number(.speed), wrap: try number(.wrap))
        case "squash": self = .squash(period: try number(.period), x: try pair(.x), y: try pair(.y))
        case "spin": self = .spin(speed: try number(.speed))
        case "flow": self = .flow(try Flow(from: decoder))
        case let other:
            throw DecodingError.dataCorruptedError(forKey: .type, in: box, debugDescription: "unknown motion \(other)")
        }
    }
}

extension Layer {
    /// How the names of parts say it.
    var shortName: String {
        switch self {
        case .cedarRoots: "cedar"
        case .fireAndIce: "ice"
        case .roseCity: "rose"
        case .redEarth: "red"
        case .edgeOfTheSea: "sea"
        }
    }
}

/// A box of a part that has something on it. The empty paper of a part is not kept. Must match `PartPiece` in Parts.h.
public struct PartPiece: Sendable, Equatable, BitwiseCopyable {
    /// Where it is on the part, from 0 to 1: x, y, width, height.
    public var corner: SIMD4<Float>
    /// The same in the picture of its set.
    public var page: SIMD4<Float>
}

public struct Part: Sendable, Decodable {
    /// Width and height as it was drawn, in pixels of its set.
    let pixels: SIMD2<Float>
    /// Each has its x, y, width and height on the part, then its x and y in the picture, all in pixels.
    let pieces: [[Float]]
    /// The same in the flow picture, for parts with running water.
    public let flow: [Float]?
    /// In tiles.
    public let size: SIMD2<Float>
    /// From 0 to 1 across the part.
    public let pivot: SIMD2<Float>
    public let motion: [Motion]
    public let gust: Bool
    public let repeats: Bool?
    /// Which of the sheet's pieces are its own, as `PartInstance` wants them.
    public private(set) var pieceNumbers: UInt32 = 0
    /// Place of its water among the flows of the sheet.
    public private(set) var flowNumber: UInt32 = 0
    /// Where it comes from, in a sheet that was put together from several.
    public private(set) var set: SceneName?

    private enum CodingKeys: String, CodingKey { case pixels, pieces, flow, size, pivot, motion, gust, repeats }

    /// Only one of its pieces, as `PartInstance` wants it.
    func piece(_ index: Int) -> UInt32 { ((pieceNumbers >> PartInstance.pieceCountBits) + UInt32(index)) << PartInstance.pieceCountBits | 1 }

    fileprivate func numbered(_ number: Int) -> Part {
        var part = self
        part.flowNumber = UInt32(number)
        return part
    }

    fileprivate func cut(startingAt first: Int) -> Part {
        var part = self
        part.pieceNumbers = UInt32(first) << PartInstance.pieceCountBits | UInt32(pieces.count)
        return part
    }

    fileprivate func from(_ set: SceneName) -> Part {
        var part = self
        part.set = set
        return part
    }

    /// The same part at rest.
    var withoutMotion: Part { Part(self, motion: []) }

    private init(_ part: Part, motion: [Motion]) {
        (pixels, pieces, flow, size, pivot, gust, repeats) = (part.pixels, part.pieces, part.flow, part.size, part.pivot, part.gust, part.repeats)
        (self.motion, pieceNumbers, flowNumber, set) = (motion, part.pieceNumbers, part.flowNumber, part.set)
    }

    public var running: Motion.Flow? {
        for case .flow(let flow) in motion { return flow }
        return nil
    }
}

/// One copy of a part standing in a scene.
public struct Placement: Sendable, Decodable {
    public var part: String
    public var x, y: Float
    /// 1 stands in the world. Less is farther away and slides more slowly.
    public var depth: Float = 1
    public var phase: Float = 0
    public var scale: Float = 1
    public var flip = false
    public var parent: String?
    public var tag: String?
    public var `repeat` = false
    /// The number of the placement that this one is drawn right after, such as snow on its roof, and the tag it moves with.
    public var over: Int?, rides: String?
    /// The stage of the shrine from which it is there, or in the street 0 and 1 for the two looks of the shop.
    public var stage: Int?
    /// Where a small animal lives: floor, wall or air.
    var spot: String?
    /// Shown only while this part of the village is broken, or only once it is `mended`.
    public var repair: Repair?
    public var mended = false
    /// What lies on the ground of the street or in its mine mouth, and so is drawn over the ground.
    public var isInFront: Bool { ["grass", "paving", "mine_hatch", "mine_props", "mine_lamp"].contains(where: part.hasPrefix) }
    /// The sun, the moon and the stars.
    var isHeavenly: Bool { depth < 0.03 }
    /// One of the drawings of a whole building, and not something that hangs on it or stands beside it.
    public var isBuilding: Bool { depth == 1 && (part.hasSuffix("_mended") || part.hasSuffix("_home")) }
    /// What it belongs to when that is not a repair, such as the great bowl of the Seam.
    public var piece: String?

    public init(_ part: String, x: Float, y: Float, phase: Float = 0, scale: Float = 1, flip: Bool = false) {
        (self.part, self.x, self.y, self.phase, self.scale, self.flip) = (part, x, y, phase, scale, flip)
    }

    private enum Keys: String, CodingKey { case part, x, y, depth, phase, scale, flip, parent, tag, `repeat`, repair, mended, over, rides, stage, spot }

    public init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: Keys.self)
        part = try box.decode(String.self, forKey: .part)
        x = try box.decode(Float.self, forKey: .x)
        y = try box.decode(Float.self, forKey: .y)
        depth = try box.decodeIfPresent(Float.self, forKey: .depth) ?? 1
        phase = try box.decodeIfPresent(Float.self, forKey: .phase) ?? 0
        scale = try box.decodeIfPresent(Float.self, forKey: .scale) ?? 1
        flip = try box.decodeIfPresent(Bool.self, forKey: .flip) ?? false
        parent = try box.decodeIfPresent(String.self, forKey: .parent)
        tag = try box.decodeIfPresent(String.self, forKey: .tag)
        `repeat` = try box.decodeIfPresent(Bool.self, forKey: .repeat) ?? false
        stage = try box.decodeIfPresent(Int.self, forKey: .stage)
        spot = try box.decodeIfPresent(String.self, forKey: .spot)
        over = try box.decodeIfPresent(Int.self, forKey: .over)
        rides = try box.decodeIfPresent(String.self, forKey: .rides)
        let owner = try box.decodeIfPresent(String.self, forKey: .repair)
        repair = owner.flatMap(Repair.init)
        piece = repair == nil ? owner : nil
        mended = try box.decodeIfPresent(Bool.self, forKey: .mended) ?? false
    }
}

/// The parts.json of one packed scene in Assets/World/Parts.
public struct PartSheet: Sendable, Decodable {
    /// Size of the picture. It comes in pages of `side` rows, one below the other, of which the last may be partly empty.
    public let side: Float
    public let height: Int
    public let flowSize: [Float]
    /// Tile at the middle of the screen when every depth lines up.
    public let home: Float
    public private(set) var parts: [String: Part]
    public let scenes: [String: [Placement]]
    /// Parts with running water, in the order that `flowNumber` counts them.
    public private(set) var flows: [Part] = []
    /// The pieces of all parts, for the shader.
    public private(set) var pieces: [PartPiece] = []

    /// The first `rows` rows of a page, which start at row `top` of the picture.
    public struct Strip: Sendable { public let page, top, rows: Int }
    public var strips: [Strip] {
        let side = Int(side)
        return stride(from: 0, to: height, by: side).map { Strip(page: $0 / side, top: $0, rows: min(side, height - $0)) }
    }

    private enum CodingKeys: String, CodingKey { case side, height, flowSize, home, parts, scenes }

    public init(contentsOf url: URL) throws {
        self = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
        for name in parts.keys.sorted() where parts[name]!.flow != nil {
            parts[name] = parts[name]!.numbered(flows.count)
            flows.append(parts[name]!)
        }
        let picture = SIMD4(side, Float(height), side, Float(height))
        for name in parts.keys.sorted() {
            let part = parts[name]!, whole = SIMD4(part.pixels.x, part.pixels.y, part.pixels.x, part.pixels.y)
            parts[name] = part.cut(startingAt: pieces.count)
            pieces += part.pieces.map { p in
                PartPiece(corner: SIMD4(p[0], p[1], p[2], p[3]) / whole, page: SIMD4(p[4], p[5], p[2], p[3]) / picture)
            }
        }
    }

    /// This sheet with the parts of others added, so that one scene can use them all. Parts that share a name keep the first.
    public func joined(with others: [(set: SceneName, sheet: PartSheet?)]) -> PartSheet {
        var whole = self
        for case (let set, let sheet?) in others {
            whole.parts.merge(sheet.parts.mapValues { $0.from(set) }) { first, _ in first }
        }
        return whole
    }
}

/// The sets of packed parts. Common ones are needed everywhere.
public enum SceneName: String, Sendable, CaseIterable {
    case common = "Common", village = "Village", cedarRoots = "CedarRoots", fireAndIce = "FireAndIce", roseCity = "RoseCity", redEarth = "RedEarth", edgeOfTheSea = "EdgeOfTheSea"
    /// Growth in new tunnels, icons, and what marks hidden things. Needed everywhere too.
    case extras = "Extras"
    case nursery = "Nursery", theSeam = "TheSeam"
    /// More things to find in the caves. What they are called says where they belong.
    case moreCedarRoots = "MoreCedarRoots", moreFireAndIce = "MoreFireAndIce", moreRoseCity = "MoreRoseCity"
    case moreRedEarth = "MoreRedEarth", moreEdgeOfTheSea = "MoreEdgeOfTheSea", moreTheSeam = "MoreTheSeam"
    /// The great distances behind the caves.
    case backCedarRoots = "BackCedarRoots", backFireAndIce = "BackFireAndIce", backRoseCity = "BackRoseCity"
    case backRedEarth = "BackRedEarth", backEdgeOfTheSea = "BackEdgeOfTheSea", backTheSeam = "BackTheSeam"
    /// The large landmarks in the hand-made rooms.
    case marksCedarRoots = "MarksCedarRoots", marksFireAndIce = "MarksFireAndIce", marksRoseCity = "MarksRoseCity"
    case marksRedEarth = "MarksRedEarth", marksEdgeOfTheSea = "MarksEdgeOfTheSea"
    /// The gates where one layer meets the next.
    case thresholds = "Thresholds"
    case stamps = "Stamps"
    /// What the sky brings to the village, and the snow that lies on it.
    case weather = "Weather", villageSnow = "VillageSnow"
    /// The shrine on its way to being mended with what is brought to it, and the festival once everything is whole.
    case shrine = "Shrine", festival = "Festival"
    /// The doorways where the lift stops.
    case landings = "Landings"
    /// What only the story scenes need.
    case story = "Story"
    /// The ends of the street, past the sides of the mountain.
    case townWest = "TownWest", townEast = "TownEast"
    /// What each `Flourish` draws.
    case villageFlourishes = "VillageFlourishes", caveFlourishes = "CaveFlourishes"
    /// What only the places beside the mountain have.
    case places = "Places"
    case sideStories = "SideStories"
}

extension SceneName {
    /// The second set that dresses the caves of a layer.
    init(more layer: Layer) {
        self = switch layer {
        case .cedarRoots: .moreCedarRoots
        case .fireAndIce: .moreFireAndIce
        case .roseCity: .moreRoseCity
        case .redEarth: .moreRedEarth
        case .edgeOfTheSea: .moreEdgeOfTheSea
        }
    }

    /// The set with the large landmarks of a layer.
    init(marks layer: Layer) {
        self = switch layer {
        case .cedarRoots: .marksCedarRoots
        case .fireAndIce: .marksFireAndIce
        case .roseCity: .marksRoseCity
        case .redEarth: .marksRedEarth
        case .edgeOfTheSea: .marksEdgeOfTheSea
        }
    }

    /// The set that is seen through the openings in the walls of a layer, or of the Seam.
    init(behind layer: Layer?) {
        self = switch layer {
        case .cedarRoots: .backCedarRoots
        case .fireAndIce: .backFireAndIce
        case .roseCity: .backRoseCity
        case .redEarth: .backRedEarth
        case .edgeOfTheSea: .backEdgeOfTheSea
        case nil: .backTheSeam
        }
    }

    /// The set that dresses the caves of a layer.
    public init(_ layer: Layer) {
        self = switch layer {
        case .cedarRoots: .cedarRoots
        case .fireAndIce: .fireAndIce
        case .roseCity: .roseCity
        case .redEarth: .redEarth
        case .edgeOfTheSea: .edgeOfTheSea
        }
    }
}
