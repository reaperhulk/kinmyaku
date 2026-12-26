import Foundation
import GameCore

/// What grows, hangs and stands in the caves of one layer.
struct CaveStyle {
    struct Choice {
        enum Spot {
            case floor, ceiling, wall
            /// On the wall behind, under a ceiling, where the wall is never open.
            case behind
            /// In the open, with room to fly.
            case air
        }
        var parts: [String]
        /// How often a suitable place gets one, from 0 to 1.
        var chance: Float
        var spot = Spot.floor
        /// Open tiles it needs.
        var width = 1, height = 1
        var scale: ClosedRange<Float> = 0.75...1
        /// Drawn in front of the player.
        var front = false
        /// The most there are in a layer.
        var most = Int.max
        /// Takes the whole family of this tag from the example room, such as a penguin with its flippers.
        var family: String?
        /// How far each is from the next of its kind, in tiles.
        var apart = 0
        /// A small animal, which keeps away from others and from where `Creatures` live.
        var isAnimal = false
        var light: Light?
        /// Lives under water, and is gone when the water is.
        var isWet = false
        /// Tiles above the floor, for things that float.
        var lift: Float = 0
    }

    struct Light { var down: Float, radius: Float, strength: Float }

    let set: SceneName
    /// Tried in this order, so large and rare things come first.
    /// Animals that also live in `Creatures` are left out, because a still one beside a live one looks like a statue.
    let choices: [Choice]
    /// Names the small things that grow in freshly dug tunnels, in the set of extras.
    let growth: String
    /// Things that swim to and fro in the water.
    var swimming: [String] = []
    /// Things that float in the air, one to a few in each cave.
    let flying: String?

    static func of(_ layer: Layer) -> CaveStyle {
        switch layer {
        case .cedarRoots: cedarRoots
        case .fireAndIce: fireAndIce
        case .roseCity: roseCity
        case .redEarth: redEarth
        case .edgeOfTheSea: edgeOfTheSea
        }
    }

    /// The second set of a layer. Its names say where things belong, so new ones need no code.
    static func more(_ layer: Layer, _ sheet: PartSheet) -> CaveStyle {
        let floating = ["maple_leaf", "spark", "floating_seed", "gold_mote"], wet = ["sunken_boat", "clam_lower", "sponge", "pool_rocks"]
        let swimmers = ["clownfish", "sea_slug", "shrimp"]
        let flames = ["camp_flame", "oil_flame", "candle_flame", "snow_lantern", "ember_plant"]
        let scene = sheet.scenes.first { $0.key.hasPrefix("more_") }?.value ?? []
        let choices = scene.filter { $0.parent == nil && !floating.contains($0.part) }.compactMap { host -> Choice? in
            guard let part = sheet.parts[host.part] else { return nil }
            let family = [host.part] + scene.filter { $0.parent != nil && $0.parent == host.tag }.map(\.part)
            let spot: Choice.Spot = host.part.hasPrefix("hang_") ? .ceiling : host.part.hasPrefix("wall_") ? .behind : .floor
            let tall = spot == .ceiling ? 1 - part.pivot.y : spot == .floor ? part.pivot.y : 1
            var choice = Choice(parts: [host.part], chance: 0.09, spot: spot)
            // Parts have a little clear space around them.
            choice.width = max(1, Int((part.size.x - 0.25).rounded(.up)))
            choice.height = max(1, Int((part.size.y * tall - 0.15).rounded(.up)))
            choice.scale = 0.8...0.95
            choice.most = 4
            choice.family = host.tag
            choice.isWet = wet.contains(host.part)
            if choice.isWet { choice.chance = 0.16 }
            if family.contains(where: flames.contains) { choice.light = Light(down: -0.4, radius: 2.6, strength: 0.6) }
            return choice
        }
        // The small animals of the layer. They are never in the way and take no notice of her.
        let life = (sheet.scenes["life_\(layer.shortName)"] ?? []).filter { $0.tag != nil }.map { animal in
            let spot: Choice.Spot = switch animal.spot {
            // Their branch grows out of the wall.
            case _ where animal.part == "budgie_perch": .behind
            case "air": .air
            case "wall": .behind
            default: .floor
            }
            return Choice(parts: [animal.part], chance: 0.20, spot: spot, most: 4, family: animal.tag, apart: animal.part == "clownfish" ? 0 : 6, isAnimal: animal.part != "clownfish", isWet: swimmers.contains(animal.part))
        }
        // A different thing comes first in each part of the list, so that none is always tried last.
        return CaveStyle(set: SceneName(more: layer), choices: choices.sorted { $0.width * $0.height > $1.width * $1.height } + life, growth: "",
                         flying: scene.first { floating.contains($0.part) && $0.part != "spark" }?.part)
    }

    private static let cedarRoots = CaveStyle(
        set: .cedarRoots,
        choices: [
            .init(parts: ["little_shrine"], chance: 0.12, width: 2, height: 2, most: 3),
            .init(parts: ["timber_frame"], chance: 0.10, width: 3, height: 3, scale: 0.9...1, most: 5),
            .init(parts: ["cart"], chance: 0.10, width: 2, height: 2, scale: 0.8...0.85, most: 3),
            .init(parts: ["stone_lantern"], chance: 0.06, height: 2, scale: 0.8...0.95, most: 5,
                  light: Light(down: -0.8, radius: 2.4, strength: 0.5)),
            .init(parts: ["fox_statue"], chance: 0.04, height: 2, scale: 0.8...0.9, most: 3),
            .init(parts: ["pot_broken", "pot_mended", "pot_tall", "pot_jar", "daruma", "crate", "old_pick"], chance: 0.06,
                  scale: 0.6...0.8),
            .init(parts: ["mushroom_glow"], chance: 0.09, scale: 0.7...1, light: Light(down: -0.3, radius: 1.5, strength: 0.26)),
            .init(parts: ["mushroom_1", "mushroom_2"], chance: 0.13, scale: 0.6...0.9),
            .init(parts: ["stalagmite_1", "stalagmite_2"], chance: 0.12),
            .init(parts: ["fern_1", "fern_2"], chance: 0.20, scale: 0.6...0.9, front: true),
            .init(parts: ["moss_1", "moss_2"], chance: 0.45, scale: 0.6...0.9, front: true),
            .init(parts: ["lantern_hung"], chance: 0.05, spot: .ceiling, height: 3, scale: 0.9...1, most: 7,
                  light: Light(down: 0.82, radius: 4.6, strength: 0.9)),
            .init(parts: ["lost_kite", "lantern_lost_hung"], chance: 0.04, spot: .ceiling, height: 3, most: 4),
            .init(parts: ["old_root_1", "old_root_2", "root_3"], chance: 0.14, spot: .ceiling, height: 3, scale: 0.7...0.9),
            .init(parts: ["root_1", "root_2"], chance: 0.28, spot: .ceiling, height: 2, scale: 0.6...0.9),
            .init(parts: ["root_hair_1", "root_hair_2", "root_hair_3", "moss_hanging"], chance: 0.5, spot: .ceiling, scale: 0.6...0.9),
            .init(parts: ["stalactite_1", "stalactite_2"], chance: 0.40, spot: .ceiling, scale: 0.6...0.9),
            .init(parts: ["mushroom_shelf"], chance: 0.16, spot: .wall, scale: 0.6...0.85),
        ],
        growth: "cedar",
        flying: "firefly")

    private static let fireAndIce = CaveStyle(
        set: .fireAndIce,
        choices: [
            .init(parts: ["turf_house"], chance: 0.12, width: 3, height: 2, scale: 0.75...0.8, most: 2,
                  light: Light(down: -0.4, radius: 3, strength: 0.5)),
            .init(parts: ["longship"], chance: 0.08, width: 3, height: 3, scale: 0.85...0.9, most: 1),
            .init(parts: ["tent"], chance: 0.10, width: 3, height: 2, scale: 0.75...0.8, most: 2),
            .init(parts: [], chance: 0.08, height: 1, most: 4, family: "puf"),
            .init(parts: ["penguin_chick"], chance: 0.05, scale: 0.55...0.6, most: 5),
            .init(parts: ["sled"], chance: 0.05, width: 2, scale: 0.7...0.8, most: 3),
            .init(parts: ["snowman"], chance: 0.04, height: 2, scale: 0.6...0.7, most: 2),
            .init(parts: ["ice_lantern"], chance: 0.10, scale: 0.7...0.8, most: 8,
                  light: Light(down: -0.25, radius: 4.4, strength: 0.85)),
            .init(parts: ["cairn", "ammonite"], chance: 0.10, scale: 0.6...0.8),
            .init(parts: ["ice_shards_1", "ice_shards_2", "ice_shards_3", "basalt_1"], chance: 0.30, scale: 0.55...0.8),
            .init(parts: ["snow_bank_1"], chance: 0.60, scale: 0.6...0.9, front: true),
            .init(parts: ["frozen_fall"], chance: 0.10, spot: .ceiling, height: 3, scale: 0.8...1),
            .init(parts: ["icicles_3", "basalt_hung"], chance: 0.28, spot: .ceiling, width: 2, height: 3, scale: 0.7...0.9),
            .init(parts: ["icicles_1", "icicles_2"], chance: 0.65, spot: .ceiling, scale: 0.55...0.85),
        ],
        growth: "ice",
        flying: "snowflake_1")

    private static let roseCity = CaveStyle(
        set: .roseCity,
        choices: [
            .init(parts: ["treasury"], chance: 0.2, width: 3, height: 3, scale: 0.5...0.56, most: 2,
                  light: Light(down: -0.5, radius: 2.2, strength: 0.5)),
            .init(parts: ["sphinx"], chance: 0.10, width: 3, height: 2, scale: 0.8...0.9, most: 2),
            .init(parts: [], chance: 0.10, width: 2, height: 2, most: 3, family: "camel"),
            .init(parts: [], chance: 0.10, most: 4, family: "fen"),
            .init(parts: [], chance: 0.12, width: 2, height: 3, most: 3, family: "palm"),
            .init(parts: [], chance: 0.10, height: 2, most: 4, family: "palm_small"),
            .init(parts: [], chance: 0.06, height: 2, most: 5, family: "torch", light: Light(down: -0.8, radius: 3.2, strength: 0.7)),
            .init(parts: ["tile_arch"], chance: 0.08, width: 3, height: 3, scale: 0.9...1, most: 3),
            .init(parts: ["obelisk", "mummy_case", "column"], chance: 0.14, height: 2, scale: 0.7...0.9),
            .init(parts: ["cat_statue"], chance: 0.06, height: 2, scale: 0.75...0.85, most: 4),
            .init(parts: ["tomb_jar_1", "tomb_jar_2", "tomb_jar_3", "column_broken", "column_drum"], chance: 0.24, scale: 0.6...0.8),
            .init(parts: ["teapot", "tagine", "lizard"], chance: 0.14, scale: 0.6...0.75),
            .init(parts: ["sand_pile_1"], chance: 0.70, scale: 0.6...0.9, front: true),
            .init(parts: ["brass_lamp_1", "brass_lamp_2"], chance: 0.10, spot: .ceiling, height: 3, scale: 0.8...0.95, most: 8,
                  light: Light(down: 0.75, radius: 4.6, strength: 0.9)),
            .init(parts: ["brass_lamp_3"], chance: 0.16, spot: .ceiling, height: 2, scale: 0.7...0.8, most: 5,
                  light: Light(down: 0.7, radius: 3.4, strength: 0.7)),
            .init(parts: ["rug"], chance: 0.20, spot: .ceiling, height: 2, scale: 0.6...0.7),
        ],
        growth: "rose",
        flying: nil)

    private static let redEarth = CaveStyle(
        set: .redEarth,
        choices: [
            .init(parts: [], chance: 0.14, width: 3, height: 4, most: 3, family: "baobab"),
            .init(parts: [], chance: 0.12, width: 3, height: 3, most: 3, family: "acacia"),
            .init(parts: [], chance: 0.12, width: 2, height: 4, most: 2, family: "giraffe"),
            .init(parts: [], chance: 0.10, width: 2, height: 3, most: 2, family: "windpump"),
            .init(parts: ["dugout"], chance: 0.10, width: 3, height: 2, scale: 0.85...0.9, most: 2,
                  light: Light(down: -0.5, radius: 3, strength: 0.5)),
            .init(parts: [], chance: 0.10, width: 3, height: 2, most: 3, family: "ele"),
            .init(parts: [], chance: 0.10, height: 2, most: 3, family: "calf"),
            .init(parts: [], chance: 0.10, width: 2, height: 2, most: 4, family: "roo"),
            .init(parts: [], chance: 0.08, height: 2, most: 4, family: "lem"),
            .init(parts: [], chance: 0.06, width: 2, most: 3, family: "chameleon"),
            .init(parts: ["baobab_root_arch", "dugout_canoe"], chance: 0.08, width: 3, scale: 0.7...0.8, most: 4),
            .init(parts: ["termite_mound_1", "road_sign", "red_stalagmite"], chance: 0.16, height: 2, scale: 0.6...0.8),
            .init(parts: ["opal_big"], chance: 0.06, width: 2, scale: 0.6...0.75, most: 5,
                  light: Light(down: -0.4, radius: 2, strength: 0.34)),
            .init(parts: ["drum", "egg_nest", "red_boulder"], chance: 0.14, scale: 0.55...0.7),
            .init(parts: ["papyrus_1", "papyrus_2"], chance: 0.14, height: 2, scale: 0.6...0.8),
            .init(parts: ["dry_grass_1", "dry_grass_2", "dry_grass_3"], chance: 0.5, scale: 0.6...0.95, front: true),
            .init(parts: ["miner_lamp"], chance: 0.10, spot: .ceiling, height: 2, scale: 0.85...1, most: 8,
                  light: Light(down: 0.5, radius: 4.6, strength: 0.9)),
            .init(parts: ["baobab_root_1", "baobab_root_2"], chance: 0.24, spot: .ceiling, height: 3, scale: 0.7...0.9),
            .init(parts: ["weaver_nest"], chance: 0.16, spot: .ceiling, height: 2, scale: 0.6...0.8),
            .init(parts: ["red_stalactite_1", "red_stalactite_2"], chance: 0.45, spot: .ceiling, scale: 0.5...0.75),
        ],
        growth: "red",
        flying: "butterfly_1")

    private static let edgeOfTheSea = CaveStyle(
        set: .edgeOfTheSea,
        choices: [
            .init(parts: [], chance: 0.14, width: 2, height: 4, most: 2, family: "lighthouse", light: Light(down: -2.5, radius: 5.5, strength: 0.8)),
            .init(parts: ["castle"], chance: 0.12, width: 3, height: 3, scale: 0.8...0.9, most: 2),
            .init(parts: ["round_tower"], chance: 0.10, height: 3, scale: 0.8...0.85, most: 2),
            .init(parts: ["cat_mosaic"], chance: 0.10, width: 3, height: 3, scale: 0.78...0.85, most: 2),
            .init(parts: ["aqueduct"], chance: 0.10, width: 4, height: 2, scale: 0.85...0.9, most: 2),
            .init(parts: ["cottage"], chance: 0.10, width: 3, height: 2, scale: 0.8...0.85, most: 2,
                  light: Light(down: -0.5, radius: 3, strength: 0.5)),
            .init(parts: ["moai", "moai_plain"], chance: 0.10, height: 2, scale: 0.7...0.75, most: 5),
            .init(parts: ["moai_buried"], chance: 0.08, width: 2, height: 2, scale: 0.8...0.95, most: 3),
            .init(parts: ["stilt_house_1", "stilt_house_2", "stilt_house_3"], chance: 0.12, width: 2, height: 2, scale: 0.8...0.85, most: 4),
            .init(parts: ["gondola", "fishing_boat"], chance: 0.08, width: 3, height: 2, scale: 0.7...0.8, most: 3),
            .init(parts: [], chance: 0.12, width: 2, height: 2, most: 3, family: "cow"),
            .init(parts: [], chance: 0.10, most: 5, family: "sheep"),
            .init(parts: [], chance: 0.10, height: 2, most: 3, family: "guanaco"),
            .init(parts: [], chance: 0.10, most: 6, family: "crab"),
            .init(parts: ["harp", "spiral_stone", "anchor", "diver_helmet"], chance: 0.08, width: 2, height: 2, scale: 0.65...0.75, most: 5),
            .init(parts: ["sea_column", "sea_column_broken"], chance: 0.14, height: 2, scale: 0.75...0.95),
            .init(parts: ["amphora", "amphora_fallen", "bottle"], chance: 0.12, scale: 0.6...0.75),
            .init(parts: ["octopus"], chance: 0.10, width: 2, height: 2, scale: 0.6...0.7, most: 2, isWet: true),
            .init(parts: ["jellyfish"], chance: 0.10, height: 2, scale: 0.55...0.7, most: 4, isWet: true, lift: 1.5),
            .init(parts: ["seahorse"], chance: 0.08, height: 2, scale: 0.6...0.7, most: 3, isWet: true, lift: 1),
            .init(parts: ["kelp_1", "kelp_2", "kelp_3"], chance: 0.35, scale: 0.6...0.9, isWet: true),
            .init(parts: ["coral_1", "coral_2", "sea_fan", "anemone"], chance: 0.40, scale: 0.55...0.8, isWet: true),
            .init(parts: ["sea_stalagmite", "causeway_1"], chance: 0.22, scale: 0.55...0.75),
            .init(parts: ["shells"], chance: 0.40, scale: 0.5...0.75, front: true),
            .init(parts: ["ship_lantern"], chance: 0.12, spot: .ceiling, height: 2, scale: 0.85...1, most: 8,
                  light: Light(down: 0.6, radius: 4.6, strength: 0.9)),
            .init(parts: ["fishing_net"], chance: 0.10, spot: .ceiling, width: 2, height: 2, scale: 0.8...0.9, most: 5),
            .init(parts: ["copihue_vine", "lemon_branch"], chance: 0.24, spot: .ceiling, height: 2, scale: 0.65...0.85),
            .init(parts: ["sea_stalactite_1", "sea_stalactite_2"], chance: 0.45, spot: .ceiling, scale: 0.5...0.75),
        ],
        growth: "sea",
        swimming: ["fish_1", "fish_2", "fish_3"],
        flying: nil)
}

/// Numbers that look random but are the same for a place every time.
func scatter(_ x: Int, _ y: Int, _ salt: Int) -> Float {
    var h = UInt64(bitPattern: Int64(x &* 73_856_093 ^ y &* 19_349_663 ^ salt &* 83_492_791)) &* 0x9E37_79B9_7F4A_7C15
    h = (h ^ h >> 29) &* 0xBF58_476D_1CE4_E5B9
    h ^= h >> 32
    return Float(h & 0xFFFFFF) / Float(0x1000000)
}

/// Everything that decorates the caves of one mountain. It is worked out from the seed, never saved.
public struct Dressing: Sendable {
    struct Decor: Sendable {
        var placement: Placement
        let part: Part
        /// For a family, all of its parts from back to front, with this one among them.
        var family: [Placement] = []
        /// It goes when any of these tiles is dug, or filled by a boulder.
        let stands: [Cell], open: Cell
        let front: Bool, isOnWall: Bool
        let isWet: Bool
        /// Water drips from its tip.
        let drips: Bool
        let light: (down: Float, radius: Float, strength: Float)?
    }

    struct Room: Sendable {
        let layer: Layer
        let style: CaveStyle
        let sheet: PartSheet
        var decor: [Decor] = []
        /// The same decor ready to draw, behind and in front of the player. Group numbers are places in `decor`.
        var wall: Stage, back: Stage, front: Stage
        /// Middles of open areas, where things can fly.
        var air: [Cell] = []
        /// Places in the water where fish swim.
        var pools: [Cell] = []
    }

    private(set) var rooms: [Room] = []
    let gates: Gates
    /// Tiles that were solid when the mountain was new, so anything open there was dug by the player.
    private let wasSolid: [Bool]
    private let width, height: Int
    private var dugAt: [Cell: Double] = [:]

    public init(_ world: World, _ sheets: [SceneName: PartSheet]) {
        width = world.width
        height = world.height
        // A saved mountain has been dug, so make the new one again to see its own caves.
        let fresh = world.asNew
        wasSolid = (0..<height).flatMap { y in (0..<world.width).map { fresh.isSolid($0, y) } }
        var kept = Set(fresh.hidden.map(\.cell) + fresh.vents.map(\.cell) + fresh.stashes.map(\.cell))
        gates = Gates(fresh, sheets[.thresholds], taken: kept)
        kept.formUnion(gates.gates.flatMap(\.tiles))
        let homes = Creatures.homes(in: fresh).map { Cell(Int($0.x), Int(($0.y - 0.5).rounded(.down))) }
        for layer in Layer.allCases {
            let style = CaveStyle.of(layer)
            guard let sheet = sheets[style.set] else { continue }
            var taken = kept
            if let more = sheets[SceneName(more: layer)] {
                rooms.append(Self.dress(layer, .more(layer, more), more, fresh, homes, &taken))
            }
            rooms.append(Self.dress(layer, style, sheet, fresh, homes, &taken))
        }
    }

    private static func dress(_ layer: Layer, _ style: CaveStyle, _ sheet: PartSheet, _ world: World, _ homes: [Cell], _ taken: inout Set<Cell>) -> Room {
        var room = Room(layer: layer, style: style, sheet: sheet, wall: Stage(sheet, []), back: Stage(sheet, []), front: Stage(sheet, []))
        let rows = layer.rawValue * Layer.rows ..< (layer.rawValue + 1) * Layer.rows
        var counts = Array(repeating: 0, count: style.choices.count)
        var animals = homes
        func isOpen(_ x: Int, _ y: Int) -> Bool { rows.contains(y) && !world.isSolid(x, y) }
        func isFirm(_ x: Int, _ y: Int) -> Bool { world.isSolid(x, y) && world[x, y].material != .boulder }

        // Rooms made by hand bring their own things.
        for y in rows { for x in 0..<world.width where isOpen(x, y) && world.room(at: x, y) == nil {
            if scatter(x, y, 90) < 0.10, isOpen(x - 1, y), isOpen(x + 1, y), isOpen(x, y - 1) { room.air.append(Cell(x, y)) }
            if world.water(x, y) > 0, world.water(x + 1, y) > 0, scatter(x, y, 91) < 0.16 { room.pools.append(Cell(x, y)) }
            for (index, choice) in style.choices.enumerated() {
                guard counts[index] < choice.most, scatter(x, y, index) < choice.chance else { continue }
                let columns = x..<(x + choice.width)
                let up = choice.spot == .floor ? -1 : 1
                let cells = columns.flatMap { cx in (0..<choice.height).map { Cell(cx, y + up * $0) } }
                guard cells.allSatisfy({ isOpen($0.x, $0.y) && !taken.contains($0) }),
                      choice.front || (world.water(x, y) > 0) == choice.isWet else { continue }
                guard choice.apart == 0 || !room.decor.contains(where: { choice.parts.contains($0.placement.part) && abs($0.open.x - x) + abs($0.open.y - y) < choice.apart }) else { continue }
                guard !choice.isAnimal || animals.allSatisfy({ abs($0.x - x) >= 2 || abs($0.y - y) >= 2 }) else { continue }
                var stands = columns.map { Cell($0, y - up) }
                var flip = scatter(x, y, index + 40) < 0.5
                if choice.spot == .wall {
                    guard isFirm(x - 1, y) || isFirm(x + 1, y) else { continue }
                    flip = !isFirm(x - 1, y)
                    stands = [Cell(flip ? x + 1 : x - 1, y)]
                }
                if choice.spot == .behind || choice.spot == .air { stands = [] }
                guard choice.spot != .air || [(-1, 0), (1, 0), (0, -1), (0, 1)].allSatisfy({ isOpen(x + $0.0, y + $0.1) }) else { continue }
                guard choice.spot != .behind || columns.contains(where: { isFirm($0, y - 1) }) else { continue }
                guard stands.allSatisfy({ isFirm($0.x, $0.y) }) else { continue }

                // Writing has to stay readable.
                if choice.spot == .behind || choice.parts.contains(where: { $0 == "sled" || $0 == "road_sign" }) { flip = false }
                let roll = scatter(x, y, index + 80)
                let middle = Float(x) + Float(choice.width) / 2
                let slide = choice.width == 1 ? (scatter(x, y, index + 120) - 0.5) * 0.4 : 0
                let spot: SIMD2<Float> = switch choice.spot {
                case .floor: SIMD2(middle + slide, Float(y + 1) + 0.05 - choice.lift)
                case .ceiling: SIMD2(middle + slide, Float(y) - 0.06)
                case .behind: SIMD2(middle, Float(y) + Float(choice.height) / 2)
                case .air: SIMD2(middle, Float(y) + 0.5)
                case .wall: SIMD2(flip ? Float(x + 1) + 0.04 : Float(x) - 0.04, Float(y) + 0.5)
                }
                var placement: Placement
                var family: [Placement] = []
                if let tag = choice.family, let (head, members) = sheet.family(tag) {
                    let move = spot - SIMD2(head.x, head.y)
                    family = members.map { var member = $0; member.x += move.x; member.y += move.y; member.phase += roll; return member }
                    placement = head
                    placement.x = spot.x
                    placement.y = spot.y
                } else {
                    guard !choice.parts.isEmpty else { continue }
                    let name = choice.parts[Int(roll * Float(choice.parts.count))]
                    let size = choice.scale.lowerBound + (choice.scale.upperBound - choice.scale.lowerBound) * scatter(x, y, index + 160)
                    placement = Placement(name, x: spot.x, y: spot.y, phase: scatter(x, y, index + 200), scale: size, flip: flip)
                }
                guard let part = sheet.parts[placement.part] else { continue }
                counts[index] += 1
                if choice.isAnimal { animals.append(Cell(x, y)) }
                // Moss and roots leave room for other things. Anything larger keeps its place to itself.
                if !choice.front, choice.spot != .wall { taken.formUnion(cells) }
                room.decor.append(Decor(
                    placement: placement, part: part, family: family, stands: stands, open: Cell(x, y), front: choice.front, isOnWall: choice.spot == .behind, isWet: choice.isWet,
                    drips: placement.part.contains("stalactite") || placement.part.hasPrefix("icicles"),
                    light: choice.light.map { ($0.down * placement.scale, $0.radius, $0.strength) }))
                if choice.spot != .wall { break }
            }
        } }
        func stage(front: Bool, onWall: Bool = false) -> Stage {
            var (placements, groups): ([Placement], [Int]) = ([], [])
            for (index, decor) in room.decor.enumerated() where decor.front == front && decor.isOnWall == onWall {
                if decor.family.isEmpty {
                    placements.append(decor.placement)
                } else {
                    // The same family can stand in many places, so each one needs a tag of its own.
                    placements += decor.family.map { member in
                        var member = member
                        if member.tag != nil { member.tag = "\(index)" } else { member.parent = "\(index)" }
                        return member
                    }
                }
                groups += Array(repeating: index, count: placements.count - groups.count)
            }
            return Stage(sheet, placements, groups: groups, flags: onWall ? PartInstance.onWall : 0)
        }
        room.wall = stage(front: false, onWall: true)
        room.back = stage(front: false)
        room.front = stage(front: true)
        return room
    }

    /// True until the ground it stands on is dug away, or a boulder lands in its place.
    static func isStanding(_ decor: Decor, in world: World) -> Bool {
        !world.isSolid(decor.open.x, decor.open.y) && (!decor.isWet || world.water(decor.open.x, decor.open.y) > 0) && decor.stands.allSatisfy { world.isSolid($0.x, $0.y) }
    }

    // MARK: Growth on what the player digs

    public mutating func dug(_ cell: Cell, at time: Double) { dugAt[cell] = time }

    func wasDug(_ x: Int, _ y: Int) -> Bool {
        x >= 0 && x < width && y > 0 && y < height && wasSolid[y * width + x]
    }

    /// Small things that have taken hold in the player's own tunnels, from the set of extras.
    /// They start to grow after a few seconds.
    func growth(at x: Int, _ y: Int, _ world: World, _ time: Double) -> Placement? {
        guard wasDug(x, y), !world.isSolid(x, y), scatter(x, y, 7) < 0.40 else { return nil }
        let left = x > 0 && world.isSolid(x - 1, y), roll = scatter(x, y, 8)
        let (spot, kinds, rock) = if roll < 0.45 { ("floor", 3, Cell(x, y + 1)) }
            else if roll < 0.75 { ("ceiling", 2, Cell(x, y - 1)) }
            else { ("wall", 2, Cell(left ? x - 1 : x + 1, y)) }
        guard world[rock.x, rock.y].material.toughness != nil else { return nil }
        let age = dugAt[Cell(x, y)].map { Float(time - $0) } ?? 100
        let grown = min(max((age - 4 - 6 * scatter(x, y, 9)) / 14, 0), 1)
        guard grown > 0.02 else { return nil }
        let along = 0.3 + 0.4 * scatter(x, y, 12)
        let place: SIMD2<Float> = switch spot {
        case "floor": SIMD2(Float(x) + along, Float(y + 1) + 0.04)
        case "ceiling": SIMD2(Float(x) + along, Float(y) - 0.05)
        default: SIMD2(left ? Float(x) - 0.04 : Float(x + 1) + 0.04, Float(y) + along)
        }
        return Placement(
            "grow_\(CaveStyle.of(Layer.at(depth: y)).growth)_\(spot)_\(1 + Int(scatter(x, y, 11) * Float(kinds)))", x: place.x, y: place.y,
            phase: scatter(x, y, 13), scale: (0.55 + 0.35 * scatter(x, y, 10)) * grown * (2 - grown),
            // Those on walls reach to the right as they are drawn.
            flip: spot == "wall" ? !left : scatter(x, y, 14) < 0.5)
    }
}

extension PartSheet {
    /// A tagged part of an example room, and the whole family of parts that ride on it from back to front.
    func family(_ tag: String) -> (head: Placement, members: [Placement])? {
        for list in scenes.values {
            if let head = list.first(where: { $0.tag == tag }) {
                return (head, list.filter { $0.tag == tag || $0.parent == tag })
            }
        }
        return nil
    }
}
