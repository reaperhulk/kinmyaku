import Foundation
import GameCore

/// Everything drawn from packed parts, put together once a frame.
public struct Scenery: Sendable {
    /// A run of instances that share a set of pages.
    public struct Batch: Sendable, Equatable {
        public let set: SceneName
        public let range: Range<Int>
        /// Drawn after the player.
        public let inFront: Bool
    }

    public struct Glow: Sendable { public let place: SIMD2<Float>, radius, strength: Float }

    public struct Picture: Sendable {
        public var instances: [PartInstance] = []
        public var batches: [Batch] = []
        public var glows: [Glow] = []

        mutating func batch(_ set: SceneName, inFront: Bool = false, _ body: (inout [PartInstance]) -> Void) {
            let start = instances.count
            body(&instances)
            guard instances.count > start else { return }
            if let last = batches.last, last.set == set, last.inFront == inFront {
                batches[batches.count - 1] = Batch(set: set, range: last.range.lowerBound..<instances.count, inFront: inFront)
            } else {
                batches.append(Batch(set: set, range: start..<instances.count, inFront: inFront))
            }
        }
    }

    public private(set) var effects = Effects()
    private let sheets: [SceneName: PartSheet]
    private let common, extras: PartSheet
    private let villageBack, villageFront: Stage
    private let buildings: [Repair: [Building]]
    /// Seconds since each repair that was made a moment ago.
    private var mending: [Repair: Float] = [:]
    private var dressing: Dressing
    private var breeze = Breeze()

    private struct Building: Sendable { let middle, half: SIMD2<Float> }
    private static let mendingTime: Float = 2.4

    public init(_ world: World, sheets: [SceneName: PartSheet]) {
        guard let common = sheets[.common], let extras = sheets[.extras], let village = sheets[.village], let places = village.scenes["street"] else {
            fatalError("The common parts, the extras and the village are always needed")
        }
        self.sheets = sheets
        self.common = common
        self.extras = extras
        func isNear(_ placement: Placement) -> Bool { placement.part.hasPrefix("grass") }
        let (back, front) = (places.filter { !isNear($0) }, places.filter(isNear))
        villageBack = Stage(village, back, groups: back.map(Self.group))
        villageFront = Stage(village, front, groups: front.map(Self.group))
        var buildings: [Repair: [Building]] = [:]
        for place in places where place.mended && place.part.hasSuffix("_mended") {
            guard let repair = place.repair, let part = village.parts[place.part] else { continue }
            let half = part.size * place.scale / 2
            buildings[repair, default: []].append(Building(middle: SIMD2(place.x, place.y - half.y), half: half))
        }
        self.buildings = buildings
        dressing = Dressing(world, sheets)
    }

    /// 0 for what always stands there, and otherwise a number for each repair, broken and mended.
    private static func group(_ placement: Placement) -> Int {
        guard let repair = placement.repair, let index = Repair.allCases.firstIndex(of: repair) else { return 0 }
        return index * 2 + (placement.mended ? 2 : 1)
    }

    /// Call when a repair is made. Light and gold burst from the building while it changes.
    public mutating func mend(_ repair: Repair) {
        mending[repair] = 0
        for building in buildings[repair] ?? [] { effects.mended(at: building.middle, half: building.half) }
    }

    public mutating func handle(_ event: Event, player: SIMD2<Float>, time: Double) {
        effects.handle(event, player: player)
        if case .broke(let cell, _) = event { dressing.dug(cell, at: time) }
    }

    /// A little dust where a foot comes down.
    public mutating func footfall(at place: SIMD2<Float>) { effects.footfall(at: place) }

    public mutating func update(_ world: World, player: SIMD2<Float>, speed: Float, elapsed: Float) {
        breeze.update(player: player, speed: speed, elapsed: elapsed)
        effects.update(elapsed: elapsed, world: world, player: player)
        for (repair, age) in mending { mending[repair] = age + elapsed < Self.mendingTime ? age + elapsed : nil }
    }

    /// The sets that have to be loaded for a view, with a margin so that they are ready in time.
    public static func sets(near row: Float) -> Set<SceneName> {
        var sets: Set<SceneName> = [.common, .extras]
        if row < 24 { sets.insert(.village) }
        for edge in [row - 24, row + 24] {
            sets.insert(SceneName(Layer.at(depth: Int(max(edge, 0)))))
        }
        return sets
    }

    // MARK: One frame

    /// `blend` is how far the frame is between the last two steps, 0 to 1.
    public func picture(_ game: Game, _ view: View, time: Double, blend: Double) -> Picture {
        var picture = Picture()
        // Small enough for Float to stay smooth.
        let t = Float(time.truncatingRemainder(dividingBy: 3600))
        let rooms = dressing.rooms.filter { room in
            let top = Float(room.layer.rawValue * Layer.rows)
            return view.camera.y + view.reach.y > top - 1 && view.camera.y - view.reach.y < top + Float(Layer.rows) + 1
        }
        let hasSky = view.camera.y - view.reach.y < 0

        let groups = Set(Repair.allCases.enumerated().map { $0 * 2 + (game.progress.repairs.contains($1) ? 2 : 1) } + [0])

        for room in rooms { addDistance(room, view, t, to: &picture) }
        if hasSky {
            picture.batch(.village) { villageBack.add(to: &$0, view, time: t, breeze: breeze, where: groups.contains) }
            for (repair, age) in mending {
                let strength = 1.6 * min(1, age * 8) * (1 - age / Self.mendingTime)
                for building in buildings[repair] ?? [] {
                    picture.glows.append(Glow(place: building.middle, radius: building.half.x + 3, strength: strength))
                }
            }
        }
        for room in rooms {
            let style = CaveStyle.of(room.layer)
            let isShown = { (index: Int) in Dressing.isStanding(room.decor[index], in: game.world) }
            picture.batch(style.set) { room.back.add(to: &$0, view, time: t, breeze: breeze, where: isShown) }
            if room.layer == .fireAndIce { addVents(room, game, view, to: &picture) }
            for decor in room.decor {
                guard let light = decor.light else { continue }
                let place = SIMD2(decor.placement.x, decor.placement.y + light.down)
                if view.shows(place, within: light.radius), Dressing.isStanding(decor, in: game.world) {
                    picture.glows.append(Glow(place: place, radius: light.radius, strength: light.strength))
                }
            }
        }
        picture.batch(.common) { list in
            addOre(game, view, t, to: &list)
            addBoulders(game, view, blend, to: &list)
        }

        for room in rooms {
            let style = CaveStyle.of(room.layer)
            let isShown = { (index: Int) in Dressing.isStanding(room.decor[index], in: game.world) }
            picture.batch(style.set, inFront: true) { list in
                room.front.add(to: &list, view, time: t, breeze: breeze, where: isShown)
                addFlying(style, room, game.world, view, t, to: &list)
                addFish(style, room, game.world, view, t, to: &list)
            }
        }
        picture.batch(.extras, inFront: true) { addGrowth(game.world, view, time, t, to: &$0) }
        if hasSky { picture.batch(.village, inFront: true) { villageFront.add(to: &$0, view, time: t, breeze: breeze, where: groups.contains) } }
        picture.batch(.common, inFront: true) { list in
            for room in rooms { addDrips(room, game.world, view, t, to: &list) }
            addGlints(game, view, t, to: &list)
            effects.add(to: &list, common, view)
        }
        return picture
    }

    private func tiles(_ view: View) -> (columns: ClosedRange<Int>, rows: ClosedRange<Int>) {
        (Int(view.camera.x - view.reach.x) - 1 ... Int(view.camera.x + view.reach.x) + 1,
         max(0, Int(view.camera.y - view.reach.y) - 1) ... max(0, Int(view.camera.y + view.reach.y) + 1))
    }

    /// Far caves behind the openings in the wall, sliding more slowly than the wall does.
    private func addDistance(_ room: Dressing.Room, _ view: View, _ t: Float, to picture: inout Picture) {
        let style = CaveStyle.of(room.layer)
        let top = Float(room.layer.rawValue * Layer.rows), bottom = top + Float(Layer.rows)
        picture.batch(style.set) { list in
            for (index, layer) in style.distance.enumerated() {
                guard let part = room.sheet.parts[layer.part] else { continue }
                let step: Float = 6.4
                var y = top + 1.3 + Float(index) * 0.2
                while y < bottom + 2 {
                    defer { y += step }
                    let middle = y - part.pivot.y * part.size.y + part.size.y / 2
                    guard abs(middle - view.camera.y) < view.reach.y + part.size.y / 2 else { continue }
                    let slide = (view.camera.x - room.sheet.home) * (1 - layer.depth)
                    let left = view.camera.x - view.reach.x
                    var x = slide + ((left - slide) / part.size.x).rounded(.down) * part.size.x
                    while x < view.camera.x + view.reach.x {
                        var instance = PartInstance(part, room.sheet, at: SIMD2(x, y), scale: 1)
                        instance.flags |= PartInstance.beyond
                        instance.waves = SIMD2(top + 1, bottom)
                        list.append(instance)
                        x += part.size.x
                    }
                }
            }
        }
    }

    // MARK: Ore and boulders

    /// Neighbours above, right, below and left as bits 1, 2, 4 and 8.
    static let veins: [(name: String, links: Int, kinds: Int)] =
        [("e", 2, 2), ("ew", 10, 3), ("es", 6, 3), ("esw", 14, 2), ("nesw", 15, 1)]

    /// The piece of vein that links to these neighbours, and how many quarter turns it needs.
    static func vein(_ links: Int) -> (name: String, turns: Int, kinds: Int)? {
        for vein in veins {
            for turns in 0..<4 where (vein.links << turns | vein.links >> (4 - turns)) & 15 == links {
                return (vein.name, turns, vein.kinds)
            }
        }
        return nil
    }

    private func addOre(_ game: Game, _ view: View, _ t: Float, to list: inout [PartInstance]) {
        let (columns, rows) = tiles(view)
        for y in rows { for x in columns {
            guard let ore = game.world[x, y].ore else { continue }
            let middle = SIMD2(Float(x) + 0.5, Float(y) + 0.5)
            let roll = scatter(x, y, 1)
            var name: String?, angle: Float = 0, scale: Float = 0.86
            switch ore {
            case .copper: name = "ore_copper_\(1 + Int(roll * 3))"
            case .silver: name = "ore_silver_\(1 + Int(roll * 3))"
            case .amethyst: name = "ore_amethyst_\(1 + Int(roll * 3))"
            case .gold:
                var links = 0
                for (bit, step) in [(1, (0, -1)), (2, (1, 0)), (4, (0, 1)), (8, (-1, 0))]
                where game.world[x + step.0, y + step.1].ore == .gold { links |= bit }
                if let vein = Self.vein(links) {
                    name = "vein_\(vein.name)_\(1 + Int(roll * Float(vein.kinds)))"
                    angle = Float(vein.turns) * .pi / 2
                    scale = 1
                } else {
                    name = "ore_gold_\(1 + Int(roll * 3))"
                }
            case .opal: name = "ore_opal_\(1 + Int(roll * 3))"
            case .pearl: name = "ore_pearl_\(1 + Int(roll * 3))"
            }
            guard let name, let part = common.parts[name] else { continue }
            var instance = PartInstance(part, common, at: middle, scale: scale, angle: angle)
            instance.flags |= PartInstance.inRock
            // A bright lamp makes gold glint from inside the dark rock.
            if ore == .gold, game.progress.seesGold { instance.flags |= PartInstance.shines }
            list.append(instance)
        } }
    }

    private func addBoulders(_ game: Game, _ view: View, _ blend: Double, to list: inout [PartInstance]) {
        func add(_ x: Int, _ y: Float, shake: Float = 0, turn: Float = 0) {
            guard let part = common.parts[scatter(x, 0, 2) < 0.5 ? "boulder_1" : "boulder_2"] else { return }
            list.append(PartInstance(part, common, at: SIMD2(Float(x) + 0.5 + shake, y + 0.5), scale: 0.9, angle: turn))
        }
        var shaking: Set<Cell> = []
        for boulder in game.falling {
            let isShaking = boulder.shake > 0
            if isShaking { shaking.insert(Cell(boulder.x, Int(boulder.y))) }
            let y = isShaking ? boulder.y : boulder.y - boulder.speed * Game.step * (1 - blend)
            let shake = isShaking ? Float(sin(game.time * 70)) * 0.05 : 0
            add(boulder.x, Float(y), shake: shake, turn: shake * 1.5)
        }
        let (columns, rows) = tiles(view)
        for y in rows { for x in columns where game.world[x, y].material == .boulder && !shaking.contains(Cell(x, y)) {
            if (0..<game.world.width).contains(x) { add(x, Float(y)) }
        } }
    }

    /// A star of light on gold and crystals now and then.
    private func addGlints(_ game: Game, _ view: View, _ t: Float, to list: inout [PartInstance]) {
        guard let part = common.parts["glint"] else { return }
        let (columns, rows) = tiles(view)
        for y in rows { for x in columns {
            guard let ore = game.world[x, y].ore, ore == .gold || ore.isGem else { continue }
            let period = 3.5 + 4 * scatter(x, y, 3)
            let beat = t / period + scatter(x, y, 4)
            let part01 = (beat - beat.rounded(.down)) * period / 0.7
            guard part01 < 1 else { continue }
            let turn = Int(beat)
            let place = SIMD2(Float(x) + 0.25 + 0.5 * scatter(x, y, turn + 5), Float(y) + 0.25 + 0.5 * scatter(x, y, turn + 6))
            var instance = PartInstance(part, common, at: place, scale: 0.75 * sin(part01 * .pi), angle: part01 * 0.8)
            instance.flags |= PartInstance.inRock
            if ore == .gold, game.progress.seesGold { instance.flags |= PartInstance.shines }
            list.append(instance)
        } }
    }

    // MARK: Steam

    private func addVents(_ room: Dressing.Room, _ game: Game, _ view: View, to picture: inout Picture) {
        let vents = game.world.vents.filter { vent in
            view.shows(SIMD2(Float(vent.cell.x), Float(vent.cell.y)), within: 5) && game.world.isSolid(vent.cell.x, vent.cell.y + 1)
        }
        guard let part = room.sheet.parts["steam_vent"] else { return }
        picture.batch(.fireAndIce) { list in
            for vent in vents {
                list.append(PartInstance(part, room.sheet, at: SIMD2(Float(vent.cell.x) + 0.5, Float(vent.cell.y) + 1.05), scale: 0.8))
            }
        }
        for vent in vents {
            picture.glows.append(Glow(place: SIMD2(Float(vent.cell.x) + 0.5, Float(vent.cell.y) + 0.4), radius: 2.6, strength: 0.5))
        }
        picture.batch(.common) { list in
            for vent in vents { addSteam(vent, game.time, to: &list) }
        }
    }

    /// A column of puffs that rises as the vent starts to blow and thins out as it ends.
    private func addSteam(_ vent: Vent, _ time: Double, to list: inout [PartInstance]) {
        let height: Float = 4.2, speed: Float = 6, gap: Float = 0.38
        let beat = Float((time + vent.offset).truncatingRemainder(dividingBy: Vent.period))
        let floor = SIMD2(Float(vent.cell.x) + 0.5, Float(vent.cell.y) + 0.85)
        for index in 0..<Int(height / gap) + Int(Float(Vent.blowing) * speed / gap) {
            // Each puff leaves at its own moment while the vent blows.
            let age = beat - Float(index) * gap / speed
            guard age > 0, Float(index) * gap / speed < Float(Vent.blowing) else { continue }
            let up = age * speed / (1 + age * 0.55)
            guard up < height, let part = common.parts["puff_\(1 + index % 3)"] else { continue }
            let fade = min(1, (height - up) * 0.9)
            let place = floor + SIMD2(sin(up * 2.3 + Float(index)) * 0.10 * up / 2, -up)
            list.append(PartInstance(part, common, at: place, scale: (0.22 + up * 0.13) * fade, angle: age * 1.5 + Float(index)))
        }
    }

    // MARK: Small life

    private func addGrowth(_ world: World, _ view: View, _ time: Double, _ t: Float, to list: inout [PartInstance]) {
        let (columns, rows) = tiles(view)
        for y in rows { for x in columns {
            guard let growth = dressing.growth(at: x, y, world, time), let part = extras.parts[growth.part] else { continue }
            let wind = growth.wind(part, t, breeze)
            var instance = PartInstance(part, extras, growth.pose(part, t, wind: wind))
            instance.setBend(growth, part, t, wind: wind)
            list.append(instance)
        } }
    }

    /// Fish that swim to and fro while there is water for them, each at its own pace.
    private func addFish(_ style: CaveStyle, _ room: Dressing.Room, _ world: World, _ view: View, _ t: Float,
                         to list: inout [PartInstance]) {
        guard !style.swimming.isEmpty else { return }
        for cell in room.pools {
            let home = SIMD2(Float(cell.x) + 1, Float(cell.y) + 0.6)
            guard view.shows(home, within: 2) else { continue }
            let phase = scatter(cell.x, cell.y, 21) * 40, pace = 0.35 + 0.3 * scatter(cell.x, cell.y, 22)
            let place = home + SIMD2(sin(t * pace + phase) * 0.7, sin(t * 0.9 + phase * 2) * 0.12)
            guard world.water(Int(place.x.rounded(.down)), Int(place.y.rounded(.down))) >= World.fullWater,
                  let part = room.sheet.parts[style.swimming[Int(phase) % style.swimming.count]] else { continue }
            var instance = PartInstance(part, room.sheet, at: place, scale: 0.55, angle: sin(t * 2 + phase) * 0.06)
            // They turn round slowly at each end.
            instance.axes.x *= min(max(cos(t * pace + phase) * 5, -1), 1)
            instance.axes.y *= min(max(cos(t * pace + phase) * 5, -1), 1)
            list.append(instance)
        }
    }

    /// Fireflies or snow that wander through the open air.
    private func addFlying(_ style: CaveStyle, _ room: Dressing.Room, _ world: World, _ view: View, _ t: Float,
                           to list: inout [PartInstance]) {
        guard let name = style.flying else { return }
        let falls = name.hasPrefix("snow"), flutters = name.hasPrefix("butterfly")
        for cell in room.air {
            let home = SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.5)
            guard view.shows(home, within: 2) else { continue }
            let phase = scatter(cell.x, cell.y, 20) * 40
            var place = home + SIMD2(sin(t * 0.43 + phase) + 0.4 * sin(t * 1.1 + phase * 2), 0.5 * sin(t * 0.61 + phase * 3)) * 0.8
            if falls { place.y = home.y - 0.5 + (t * 0.25 + phase).truncatingRemainder(dividingBy: 2) }
            guard !world.isSolid(Int(place.x.rounded(.down)), Int(place.y.rounded(.down))),
                  let part = room.sheet.parts[falls ? "snowflake_\(1 + Int(phase) % 3)" : name] else { continue }
            var instance = PartInstance(part, room.sheet, at: place, scale: falls ? 0.3 : flutters ? 0.65 : 0.8,
                                        angle: falls ? t * 0.5 + phase : 0)
            // Wings open and close.
            if flutters { instance.axes.x *= 0.55 + 0.45 * sin(t * 13 + phase) }
            list.append(instance)
        }
    }

    /// Drops that gather on stalactites and icicles, fall, and splash on whatever is below.
    private func addDrips(_ room: Dressing.Room, _ world: World, _ view: View, _ t: Float, to list: inout [PartInstance]) {
        guard let drop = common.parts["spray_1"] else { return }
        for decor in room.decor where decor.placement.part.contains("stalactite") || decor.placement.part.hasPrefix("icicles") {
            let placement = decor.placement
            let tip = SIMD2(placement.x, placement.y + decor.part.size.y * (1 - decor.part.pivot.y) * placement.scale - 0.05)
            guard view.shows(tip, within: 6), Dressing.isStanding(decor, in: world) else { continue }
            let period = 2.5 + 5 * placement.phase
            let beat = (t / period + placement.phase * 7).truncatingRemainder(dividingBy: 1) * period
            let column = Int(tip.x)
            var row = Int(tip.y)
            while row < Int(tip.y) + 9, !world.isSolid(column, row) { row += 1 }
            let drop01 = max(0, Float(row) - tip.y), falling = (2 * drop01 / 20).squareRoot()
            if beat < 0.8 {
                list.append(PartInstance(drop, common, at: tip, scale: 0.35 * beat / 0.8))
            } else if beat < 0.8 + falling {
                let age = beat - 0.8
                list.append(PartInstance(drop, common, at: tip + SIMD2(0, 10 * age * age), scale: 0.35))
            } else if beat < 0.8 + falling + 0.3 {
                let age = beat - 0.8 - falling
                for side: Float in [-1, 0.2, 1] {
                    let place = SIMD2(tip.x + side * age * 1.1, Float(row) - (2.2 - abs(side) * 0.6) * age + 8 * age * age)
                    list.append(PartInstance(drop, common, at: place, scale: 0.28 * (1 - age / 0.3)))
                }
            }
        }
    }
}
