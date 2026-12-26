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

    public struct Glow: Sendable {
        public let place: SIMD2<Float>, radius, strength: Float
        public init(place: SIMD2<Float>, radius: Float, strength: Float) { (self.place, self.radius, self.strength) = (place, radius, strength) }
    }

    public struct Picture: Sendable {
        public var instances: [PartInstance] = []
        public var batches: [Batch] = []
        public var glows: [Glow] = []
        public var sky = SkyInks.evening

        public init() {}

        /// Everything that is drawn from one set, on top of what came before.
        public mutating func batch(_ set: SceneName, inFront: Bool = false, _ body: (inout [PartInstance]) -> Void) {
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

    public private(set) var effects: Effects
    let sheets: [SceneName: PartSheet]
    let extras: PartSheet
    private let common: PartSheet
    /// What each ground breaks into, by its number in the ground map.
    private let debris: [Debris]
    /// The street from back to front: the sky with the mountain, everything up to the houses, and what lies on the ground.
    let villageFar, villageBack, villageFront: Stage
    /// The light, air and small moments that are shown. The settings of the app choose them.
    public var flourishes = Set(Flourish.allCases)
    let flourishSheets: [SceneName: PartSheet]
    let gleams: [(Repair, Gleam)]
    private var fireworks = Fireworks()
    /// When each part of the street is there. Its stages count their groups by this list.
    let conditions: [VillageStreet.Condition]
    /// Puddles and drifts of snow, and the look and the columns of each.
    private let villageGround: Stage
    private let groundItems: [(look: Look, columns: ClosedRange<Int>)]
    private let skies: Skies
    private(set) var sky = SkyShow()
    var moments = SkyMoments()
    private let buildings: [Repair: [Building]]
    /// Seconds since each repair that was made a moment ago.
    private var mending: [Repair: Float] = [:]
    /// Seconds since each stash was broken a moment ago.
    private var smashing: [Cell: Float] = [:]
    private(set) var dressing: Dressing
    private(set) var breeze = Breeze()
    let hall: SeamHall?
    let madeRooms: MadeRooms
    private let landings: Landings
    private let distances: [Layer?: [Band]], placeDistances: [SidePlace: [Band]]
    /// Finn's room, once it is open.
    private(set) var nursery: (stage: Stage, box: (low: SIMD2<Float>, high: SIMD2<Float>))?
    /// Where the light of it comes through the cracks before that.
    private var voice: SIMD2<Float>?
    /// Seconds since the ending began, while it is shown.
    public private(set) var finale: Float?

    private struct Building: Sendable {
        let middle, half: SIMD2<Float>
        /// One of the homes that come back along with a repair. Nobody asks for the repair at its door.
        let isNeighbour: Bool
    }
    private static let mendingTime: Float = 2.4, smashingTime: Float = 1.1

    /// With a seed, everything that is thrown about flies the same way each time.
    public init(_ world: World, sheets: [SceneName: PartSheet], digging: [String: Debris] = [:], skies: Skies = Skies(), seed: UInt64 = .random(in: 0 ... .max)) {
        effects = Effects(seed: seed)
        guard let common = sheets[.common], let extras = sheets[.extras], let village = sheets[.village], let places = village.scenes["street"] else {
            fatalError("The common parts, the extras and the village are always needed")
        }
        self.sheets = sheets
        self.common = common
        debris = GroundMaterial.names.map { digging[$0] ?? .plain }
        self.extras = extras
        self.skies = skies
        flourishSheets = sheets.filter { $0.key == .villageFlourishes || $0.key == .caveFlourishes }
        gleams = Self.gleams(sheets[.villageFlourishes])
        let whole = village.joined(with: [SceneName.townWest, .townEast, .weather, .villageSnow, .shrine, .festival, .villageFlourishes].map { ($0, sheets[$0]) })
        let street = VillageStreet.adorned(VillageStreet.dressed(places, sheets), sheets[.villageFlourishes])
        // Fireworks burst behind the hills.
        let hills = street.firstIndex { $0.placement.part == "hills" } ?? 0
        let (far, back) = (Array(street[..<hills]), VillageStreet.gathered(street[hills...].filter { !$0.placement.isInFront }, whole))
        let front = street.filter(\.placement.isInFront)
        let conditions = Array(Set(street.map(\.condition))), numbers = Dictionary(uniqueKeysWithValues: zip(conditions, conditions.indices))
        self.conditions = conditions
        villageFar = Stage(whole, far.map(\.placement), groups: far.map { numbers[$0.condition]! })
        villageBack = Stage(whole, back.map(\.placement), groups: back.map { numbers[$0.condition]! })
        villageFront = Stage(whole, front.map(\.placement), groups: front.map { numbers[$0.condition]! })
        let ground = VillageStreet.lying(sheets)
        villageGround = Stage(whole, ground.map(\.placement), groups: Array(ground.indices))
        groundItems = ground.map { item in
            let half = (whole.parts[item.placement.part]?.size.x ?? 0) * item.placement.scale / 2 - 0.1
            return (item.condition.look, Int((item.placement.x - half).rounded(.down)) ... Int((item.placement.x + half).rounded(.down)))
        }
        var buildings: [Repair: [Building]] = [:]
        for place in places where place.mended && place.isBuilding {
            guard let repair = place.repair, let part = whole.parts[place.part] else { continue }
            let half = part.size * place.scale / 2
            buildings[repair, default: []].append(Building(middle: SIMD2(place.x, place.y - half.y), half: half, isNeighbour: place.part.hasSuffix("_home")))
        }
        self.buildings = buildings
        dressing = Dressing(world, sheets)
        madeRooms = MadeRooms(world, sheets)
        landings = Landings(world, sheets[.landings])
        hall = SeamHall(sheets[.theSeam])
        distances = Dictionary(uniqueKeysWithValues: (Layer.allCases + [nil]).map { ($0, Self.bands($0, sheets)) })
        placeDistances = Dictionary(uniqueKeysWithValues: SidePlace.allCases.map { ($0, Self.bands($0.look, in: $0.rows, sheets)) })
        openNursery(world)
    }

    private mutating func openNursery(_ world: World) {
        voice = world.voice.map { SIMD2(Float($0.x) + 0.5, Float($0.y) - 1) }
        guard nursery == nil, let cell = world.nursery, let sheet = sheets[.nursery], let room = sheet.scenes["nursery"] else { return }
        // The middle of the floor in the example room is at 9.5, 6.
        let middle = SIMD2(Float(cell.x) + 0.5, Float(cell.y + 1))
        nursery = (Stage(sheet, room, offset: middle - SIMD2(9.5, 6)), (middle - SIMD2(3.6, 4.2), middle + SIMD2(3.6, 0.2)))
    }

    /// Nothing else may hang or grow in Finn's room.
    private func isInNursery(_ x: Float, _ y: Float) -> Bool {
        guard let box = nursery?.box else { return false }
        return x > box.low.x && x < box.high.x && y > box.low.y && y < box.high.y
    }

    // MARK: The ending

    /// Shows the great bowl being mended, from the start.
    public mutating func startFinale() { finale = 0 }
    public mutating func endFinale() { finale = nil }
    /// Shows the bowl as it is `age` seconds into the mending. A scene that breaks it lets the age fall.
    public mutating func showFinale(at age: Float) { finale = age }

    // MARK: The sky

    /// Which of the nine skies there is over the village, or is on its way.
    public var skyName: SkyName { sky.state.name }

    /// Changes the sky slowly, or at once when nobody can see it change.
    public mutating func show(_ state: SkyState, atOnce: Bool = false) {
        if atOnce { moments.clear() } else if state != sky.state { moments.change(from: sky.state, to: state) }
        sky.change(to: state, atOnce: atOnce)
    }

    /// What lightning, falling stars and rainbows sound like since the last call.
    public mutating func takeSkyCues() -> [SceneSounds.Cue] {
        defer { moments.cues = [] }
        return moments.cues
    }

    /// Starts one of the moments of the sky at a certain age, for previews: bolt, farBolt, star or rainbow.
    public mutating func showMoment(_ name: String, age: Float, near x: Float = 20) {
        guard let kind = SkyMoments.Kind.allCases.first(where: { "\($0)" == name }) else { return }
        var moments = moments
        moments.start(kind) { openSky(near: x, $0) }
        moments.update(sky.state, isSettled: false, isSeen: true, elapsed: age) { $0[0].place }
        self.moments = moments
    }

    /// Shows the fireworks as they are at a certain second, for previews.
    public mutating func showFireworks(at time: Float) { fireworks.show(at: time) }

    private func hasFireworks(_ repairs: Set<Repair>) -> Bool {
        flourishes.contains(.fireworks) && VillageStreet.isFestival(repairs) && sky.strength(.stars) > 0
    }

    /// Which of some places in the sky, measured from the middle of the screen, has the least in front of it.
    /// Clouds don't count, because lightning may well come out of one. Buildings count as they are once mended, which is when they are tallest.
    func openSky(near x: Float, _ choices: [(place: SIMD2<Float>, points: [SIMD2<Float>])]) -> SIMD2<Float> {
        // The camera stops before the ends of the street, which goes from -40 to 80.
        let middle = min(max(x, -36), 76)
        var things: [PartInstance] = []
        villageBack.add(to: &things, View(camera: SIMD2(middle, -3), reach: SIMD2(6, 6)), time: 0, breeze: nil) { group in
            let condition = conditions[group]
            return condition.look == .always && !condition.isFestive && condition.shrine != 6...6
        }
        things.removeAll { $0.flags >> PartInstance.distance > 101 || $0.flags & PartInstance.heavenly != 0 }
        func hidden(_ points: [SIMD2<Float>]) -> Int {
            points.count { point in things.contains { $0.covers(point + SIMD2(middle, 0)) } }
        }
        return choices.map { ($0.place, hidden($0.points)) }.min { $0.1 < $1.1 }!.0
    }

    public enum Door: Hashable, Sendable {
        case shop, house(Repair)
        fileprivate var order: Int { if case .house(let repair) = self { 1 + Repair.allCases.firstIndex(of: repair)! } else { 0 } }
    }

    /// The building whose door is at this place in the street, and the top of it.
    public func building(at x: Float, among repairs: [Repair]) -> (repair: Repair, top: SIMD2<Float>)? {
        for repair in repairs {
            for building in buildings[repair] ?? [] where !building.isNeighbour && abs(building.middle.x - x) < min(building.half.x, 0.7) {
                return (repair, building.middle - SIMD2(0, building.half.y))
            }
        }
        return nil
    }

    /// The column of a house's own door, away from the homes that come back with it.
    public func door(of repair: Repair) -> Float? { buildings[repair]?.first { !$0.isNeighbour }?.middle.x }

    /// What can be done at this place in the street, the nearest first: at most two, because houses stand on two levels.
    public func doors(at x: Float) -> [Door] {
        var found: [(door: Door, gap: Float)] = []
        if abs(Float(World.shop) - x) < 1 { found.append((.shop, abs(Float(World.shop) - x) - 0.5)) }
        for (repair, places) in buildings {
            // Lamps stand everywhere, so the house beside one comes first.
            guard let gap = places.filter({ !$0.isNeighbour && abs($0.middle.x - x) < min($0.half.x, 0.8) }).map({ abs($0.middle.x - x) }).min() else { continue }
            found.append((.house(repair), gap + (repair == .lanterns ? 0.5 : 0)))
        }
        return found.sorted { ($0.gap, $0.door.order) < ($1.gap, $1.door.order) }.prefix(2).map(\.door)
    }

    /// Call when a repair is made. Light and gold burst from the building while it changes.
    public mutating func mend(_ repair: Repair) {
        mending[repair] = 0
        for building in buildings[repair] ?? [] { effects.mended(at: building.middle, half: building.half) }
    }

    public mutating func handle(_ event: Event, player: SIMD2<Float>, time: Double) {
        let ground: UInt8? = switch event {
        case .hit(let cell, let material), .broke(let cell, let material): GroundMap.ground(material, cell.x, cell.y)
        case .tooHard(let cell), .boulderLanded(let cell), .grappled(let cell): GroundMap.ground(.hardRock, cell.x, cell.y)
        case .sealBroken(let cells): cells.first.map { GroundMap.ground(.seal, $0.x, $0.y) }
        default: nil
        }
        effects.handle(event, player: player, debris: ground.map { debris[Int($0)] } ?? .plain)
        if case .broke(let cell, _) = event { dressing.dug(cell, at: time) }
        if case .smashed(let cell) = event { smashing[cell] = 0 }
    }

    /// A little dust where a foot comes down.
    public mutating func footfall(at place: SIMD2<Float>) { effects.footfall(at: place) }

    /// With `repairs`, the fireworks of the festival can be heard.
    public mutating func update(_ world: World, player: SIMD2<Float>, speed: Float, elapsed: Float, repairs: Set<Repair> = []) {
        breeze.update(player: player, speed: speed, elapsed: elapsed)
        effects.update(elapsed: elapsed, world: world, player: player)
        sky.update(elapsed)
        let bursts = fireworks.update(elapsed)
        if player.y < 2, finale == nil, hasFireworks(repairs) { moments.cues += bursts }
        var moments = moments
        moments.update(sky.state, isSettled: sky.isSettled, isSeen: player.y < 2 && finale == nil, elapsed: elapsed) { openSky(near: player.x, $0) }
        self.moments = moments
        openNursery(world)
        if let age = finale {
            finale = age + elapsed
            for place in hall?.sparks(from: age, to: age + elapsed) ?? [] { effects.mended(at: place.middle, half: place.half) }
        }
        smashing = smashing.mapValues { $0 + elapsed }.filter { $0.value < Self.smashingTime }
        for (repair, age) in mending { mending[repair] = age + elapsed < Self.mendingTime ? age + elapsed : nil }
    }

    /// The sets that have to be loaded for a view, with a margin so that they are ready in time.
    /// `isEndingNear` gets the Seam and what is seen around it ready while the player is still in the village.
    /// The shrine and the festival depend on what has been mended, and the ends of the street on the `column` that she is in.
    public func sets(near row: Float, column: Float? = nil, isEndingNear: Bool = false, repairs: Set<Repair> = []) -> Set<SceneName> {
        var sets: Set<SceneName> = [.common, .extras]
        if let place = SidePlace.at(row: Int(row)) {
            // His own toys lie there.
            if !place.finnsDoors.isEmpty { sets.insert(.nursery) }
            if place.source != nil || place.isKiln || place.tide != nil || !place.finnsDoors.isEmpty || !place.songs.isEmpty || !place.seeds.isEmpty || place.isInOpenAir { sets.insert(.sideStories) }
            return sets.union([.places, SceneName(place.look), SceneName(more: place.look), SceneName(behind: place.look)]).union(madeRooms.sets(of: place.rawValue))
                .union(flourishes.map(\.set).filter { $0 == .caveFlourishes })
        }
        if row + 24 > SeamHall.top { sets.formUnion([.theSeam, .backTheSeam]) }
        if landings.areNeeded(near: row) { sets.insert(.landings) }
        if isEndingNear { sets.formUnion(self.sets(near: Finale.camera(0).middle.y)) }
        if finale != nil { sets.insert(.village) }
        // Ready before the wall falls, too.
        if let floor = nursery?.box.high.y ?? voice.map({ $0.y + 2 }), abs(row - floor) < 28 { sets.insert(.nursery) }
        if row < 24 {
            sets.formUnion(sky.sets.union([.village]).union(VillageStreet.sets(repairs, near: column)))
            if moments.needsWeather { sets.insert(.weather) }
            sets.formUnion(flourishes.map(\.set).filter { $0 == .villageFlourishes })
        }
        if row < SeamHall.top + 24 { sets.formUnion(flourishes.map(\.set).filter { $0 == .caveFlourishes }) }
        sets.formUnion(madeRooms.sets(near: row))
        if dressing.gates.isNear(row, within: 28) { sets.insert(.thresholds) }
        for edge in [row - 24, row + 24] {
            let layer = Layer.at(depth: min(Int(max(edge, 0)), World.mountainHeight - 1))
            sets.formUnion([SceneName(layer), SceneName(more: layer), SceneName(behind: layer)])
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

        let strengths = hasSky ? conditions.map { $0.strength(game.progress.repairs, flourishes, sky.strength) } : []
        picture.sky = sky.inks(skies)
        let showsFireworks = hasSky && hasFireworks(game.progress.repairs)
        let flash = max(moments.flash, showsFireworks ? fireworks.flash : 0)
        if flash > 0 { picture.sky = picture.sky.lit(flash) }

        let layers = Layer.allCases.filter { layer in rooms.contains { $0.layer == layer } }
        for layer in layers { addDistance(distances[layer], view, t, to: &picture) }
        let sidePlace = SidePlace.at(row: Int(view.camera.y))
        if let sidePlace, !sidePlace.isInOpenAir { addDistance(placeDistances[sidePlace], view, t, to: &picture) }
        if let open = SidePlace.around(row: Int(view.camera.y)), open.isInOpenAir { addOpenSky(open, view, t, to: &picture) }
        // Together, so that the graphics chip changes its pictures only once.
        if flourishes.contains(.beams) {
            for layer in layers { addBeams(layer, distances[layer], view, t, to: &picture) }
            if let sidePlace, !sidePlace.isInOpenAir { addBeams(sidePlace.look, placeDistances[sidePlace], view, t, to: &picture) }
        }
        if hasSky {
            if let sheet = sheets[.weather] { moments.add(to: &picture, sheet, view) }
            villageFar.add(to: &picture, .village, view, time: t, breeze: breeze) { strengths[$0] }
            if showsFireworks, let sheet = flourishSheets[.villageFlourishes] { fireworks.add(to: &picture, sheet, view, strength: sky.strength(.stars)) }
            villageBack.add(to: &picture, .village, view, time: t, breeze: breeze) { strengths[$0] }
            addGroundSnow(game.world, view, sky.strength(.snow), to: &picture)
            villageGround.add(to: &picture, .village, view, time: t, breeze: breeze) { index in
                let item = groundItems[index]
                return item.columns.allSatisfy { game.world.isSolid($0, 0) } ? sky.strength(item.look) : 0
            }
            if game.world.hasStreet { addPlaceDoors(game, view, t, to: &picture) }
            for (repair, age) in mending {
                let strength = 1.6 * min(1, age * 8) * (1 - age / Self.mendingTime)
                for building in buildings[repair] ?? [] {
                    picture.glows.append(Glow(place: building.middle, radius: building.half.x + 3, strength: strength))
                }
            }
        }
        if flourishes.contains(.goldGleam), hasSky { addGleams(game.progress.repairs, view, t, to: &picture) }
        if flourishes.contains(.wallLight) { addWallLight(rooms, game.world, view, t, to: &picture) }
        for room in rooms {
            let style = room.style
            let shows = { (index: Int) in isShown(room.decor[index], game.world) }
            picture.batch(style.set) { list in
                room.wall.add(to: &list, view, time: t, breeze: breeze, where: shows)
                room.back.add(to: &list, view, time: t, breeze: breeze, where: shows)
                guard style.set == SceneName(more: room.layer) else { return }
                addStashes(game.world, view, t, of: room.layer, room.sheet, to: &list)
                if room.layer != .cedarRoots { addBoulders(game, view, blend, of: room.layer, room.sheet, to: &list) }
            }
            if style.set == .fireAndIce { addVents(room, game, view, to: &picture) }
            for decor in room.decor {
                guard let light = decor.light else { continue }
                let place = SIMD2(decor.placement.x, decor.placement.y + light.down)
                if view.shows(place, within: light.radius), isShown(decor, game.world) {
                    picture.glows.append(Glow(place: place, radius: light.radius, strength: light.strength))
                }
            }
        }
        dressing.gates.add(to: &picture, game.world, view, time: t, breeze: breeze)
        madeRooms.add(to: &picture, view, time: t, breeze: breeze)
        if let sidePlace { addPlace(sidePlace, game, view, blend, t, to: &picture) }
        if let nursery, view.shows((nursery.box.low + nursery.box.high) / 2, within: 5) {
            picture.batch(.nursery) { nursery.stage.add(to: &$0, view, time: t, breeze: breeze) }
            picture.glows.append(Glow(place: nursery.box.low + SIMD2(5.7, 1.1), radius: 4.6, strength: 0.9))
        }
        if let voice, view.shows(voice, within: 5) { picture.glows.append(Glow(place: voice, radius: 2.6, strength: 0.3 + 0.08 * sin(t * 1.7))) }
        let showsHall = view.camera.y + view.reach.y > SeamHall.top - 1 && view.camera.y < SeamHall.bottom + 8
        // Mended for good once the story is over.
        let age = finale ?? (game.progress.isFinished ? .infinity : 0)
        if showsHall, let hall {
            addDistance(distances[nil], view, t, to: &picture)
            hall.addBehind(to: &picture, view, time: t, breeze: breeze, age: age)
            addFinnsWay(game, view, t, to: &picture)
        }
        landings.add(to: &picture, game, view, time: t, breeze: breeze)
        picture.batch(.common) { list in
            addSplits(game.world, view, to: &list)
            addOre(game, view, t, to: &list)
            addBoulders(game, view, blend, of: .cedarRoots, common, to: &list)
        }
        addFinds(game, view, t, to: &picture)

        for room in rooms {
            let style = room.style
            let shows = { (index: Int) in isShown(room.decor[index], game.world) }
            picture.batch(style.set, inFront: true) { list in
                room.front.add(to: &list, view, time: t, breeze: breeze, where: shows)
                addFlying(style, room, game.world, view, t, to: &list)
                addFish(style, room, game.world, view, t, to: &list)
            }
        }
        picture.batch(.extras, inFront: true) { addGrowth(game.world, view, time, t, to: &$0) }
        effects.addBursts(to: &picture, extras, view)
        if showsHall { hall?.addInFront(to: &picture, view, time: t, breeze: breeze) }
        if hasSky {
            villageFront.add(to: &picture, .village, inFront: true, view, time: t, breeze: breeze) { strengths[$0] }
            addFalling(view, t, to: &picture)
        }
        picture.batch(.common, inFront: true) { list in
            for room in rooms { addDrips(room, game.world, view, t, to: &list) }
            addGlints(game, view, t, to: &list)
            effects.add(to: &list, common, view)
        }
        return picture
    }

    /// The snow on the street, cut into tiles so that none of it hangs over a hole.
    private func addGroundSnow(_ world: World, _ view: View, _ strength: Float, to picture: inout Picture) {
        guard strength > 0, let sheet = sheets[.villageSnow], let part = sheet.parts["snow_ground"] else { return }
        let wide = Int(part.size.x.rounded())
        picture.batch(.villageSnow) { list in
            for x in tiles(view).columns where world.isSolid(x, 0) {
                let column = ((x % wide) + wide) % wide
                var instance = PartInstance(part, sheet, at: SIMD2(Float(x - column), 0.06), scale: 1)
                // Each tile of it is a piece of its own.
                instance.pieces = part.piece(column)
                instance.opacity = strength
                list.append(instance)
            }
        }
    }

    /// Rain, snow, petals or leaves over the whole view, some nearer than others. They stop at the ground.
    private func addFalling(_ view: View, _ t: Float, to picture: inout Picture) {
        guard let sheet = sheets[.weather] else { return }
        for (name, share) in sky.falling {
            guard let kind = skies.falling[name] else { continue }
            // They start and end out of sight.
            let room = view.reach * 2 + 4, corner = view.camera - room / 2
            let parts = kind.parts.map { sheet.parts[$0] }
            func wrapped(_ value: Float, _ length: Float) -> Float { value - (value / length).rounded(.down) * length }
            picture.batch(.weather, inFront: true) { list in
                for index in 0..<Int(Float(kind.count) * room.x * room.y / 120) {
                    let near = 0.7 + 0.6 * scatter(index, 2, 75), beat = scatter(index, 3, 75)
                    let swing = (kind.sway ?? 0) * sin(2 * .pi * (t / (3 + 2 * beat) + beat))
                    let place = SIMD2(wrapped(scatter(index, 0, 75) * room.x + (kind.right * t - corner.x) * near + swing, room.x),
                                      wrapped(scatter(index, 1, 75) * room.y + (kind.down * t - corner.y) * near, room.y)) + corner
                    guard place.y < 1.5, let part = parts[Int(scatter(index, 4, 75) * Float(parts.count))] else { continue }
                    let turn = kind.turns == 0 ? 0 : kind.turns * sin(2 * .pi * (t * 0.31 * near + beat)) + beat
                    var instance = PartInstance(part, sheet, at: place, scale: near, angle: 2 * .pi * turn + (kind.lean ?? 0) * .pi / 180)
                    instance.flags |= PartInstance.sky
                    instance.opacity = share
                    list.append(instance)
                }
            }
        }
    }

    func isShown(_ decor: Dressing.Decor, _ world: World) -> Bool {
        Dressing.isStanding(decor, in: world) && !isInNursery(decor.placement.x, decor.placement.y) && !landings.covers(decor.placement.x, decor.placement.y)
    }

    private func tiles(_ view: View) -> (columns: ClosedRange<Int>, rows: ClosedRange<Int>) {
        (Int(view.camera.x - view.reach.x) - 1 ... Int(view.camera.x + view.reach.x) + 1,
         max(0, Int(view.camera.y - view.reach.y) - 1) ... max(0, Int(view.camera.y + view.reach.y) + 1))
    }

    /// Rows from one distant view to the next. The shader keeps the wall shut where they meet.
    static let bandHeight = 12

    /// Distant views behind the openings in the wall, sliding more slowly than the wall does.
    private func addDistance(_ bands: [Band]?, _ view: View, _ t: Float, to picture: inout Picture) {
        for band in bands ?? [] where abs(band.middle - view.camera.y) < view.reach.y + band.half {
            picture.batch(band.set) { list in
                let start = list.count
                band.stage.add(to: &list, view, time: t, breeze: nil)
                for index in start..<list.count {
                    list[index].flags = list[index].flags & ~PartInstance.sky | PartInstance.beyond
                    // The rows it may cover take the place of the waves of a bend.
                    list[index].bend = SIMD4(0, 1, 0, 0)
                    list[index].waves = SIMD2(band.middle - band.half, band.middle + band.half)
                }
            }
        }
    }

    /// Light that falls through those views.
    private func addBeams(_ layer: Layer, _ bands: [Band]?, _ view: View, _ t: Float, to picture: inout Picture) {
        for band in bands ?? [] where abs(band.middle - view.camera.y) < view.reach.y + band.half {
            addBeams(layer, (band.middle - band.half)...(band.middle + band.half), view, t, to: &picture)
        }
    }

    private struct Band: Sendable { let set: SceneName, stage: Stage, middle, half: Float }

    private static func bands(_ layer: Layer?, _ sheets: [SceneName: PartSheet]) -> [Band] {
        guard let sheet = sheets[SceneName(behind: layer)], let scene = sheet.scenes.values.first else { return [] }
        guard let layer else {
            return [Band(set: SceneName(behind: layer), stage: Stage(sheet, scene, offset: SeamHall.offset), middle: SeamHall.top + 4, half: 5)]
        }
        return bands(layer, in: layer.rawValue * Layer.rows..<(layer.rawValue + 1) * Layer.rows, sheets)
    }

    private static func bands(_ layer: Layer, in rows: Range<Int>, _ sheets: [SceneName: PartSheet]) -> [Band] {
        guard let sheet = sheets[SceneName(behind: layer)], let scene = sheet.scenes.values.first else { return [] }
        return stride(from: rows.lowerBound, to: rows.upperBound, by: bandHeight).enumerated().map { index, row in
            let top = Float(row)
            // Each starts a little to one side, so that no two look alike.
            return Band(set: SceneName(behind: layer), stage: Stage(sheet, scene, offset: SIMD2(Float(index * 5 % 14) - 5, top)), middle: top + 6, half: 5.8)
        }
    }

    // MARK: Hidden things

    /// Signs where stamps wait and tools on their stones. The cats and Finn are drawn as figures.
    private func addFinds(_ game: Game, _ view: View, _ t: Float, to picture: inout Picture) {
        for cracker in game.gear.crackers {
            guard let part = extras.parts["cracker"] else { continue }
            let floor = SIMD2(Float(cracker.cell.x) + 0.5, Float(cracker.cell.y + 1))
            // It trembles harder as the fuse runs down.
            let late = 1 - Float(cracker.fuse / Gear.fuseTime)
            picture.glows.append(Glow(place: floor - SIMD2(0, 0.45), radius: 1.6 + 1.4 * late, strength: 0.7 + 0.3 * sin(t * 40)))
            picture.batch(.extras) { $0.append(PartInstance(part, extras, at: floor, scale: 0.8, angle: 0.09 * late * sin(t * 55))) }
        }
        addSunstone(game, t, to: &picture)
        // What only Finn notices has a glint to it, so that she can tell it from the rest.
        for stash in game.world.stashes where stash.isFinns {
            let floor = SIMD2(Float(stash.cell.x) + 0.5, Float(stash.cell.y + 1))
            guard view.shows(floor, within: 3), let glint = common.parts["glint"] else { continue }
            picture.glows.append(Glow(place: floor - SIMD2(0, 0.5), radius: 2.2, strength: 0.6 + 0.12 * sin(t * 1.5)))
            picture.batch(.common) { list in
                for index in 0..<3 {
                    let turn = t * 0.45 + Float(index) / 3, beat = turn.truncatingRemainder(dividingBy: 1), side = 1.3 * (scatter(stash.cell.x, Int(turn), index) - 0.5)
                    list.append(PartInstance(glint, common, at: floor + SIMD2(side, -0.5 - beat * 0.9), scale: 0.6 * sin(beat * .pi), angle: beat))
                }
            }
        }
        for hidden in game.world.hidden {
            let floor = SIMD2(Float(hidden.cell.x) + 0.5, Float(hidden.cell.y + 1))
            guard view.shows(floor, within: 3) else { continue }
            let name: String
            switch hidden.find {
            case .stamp(let place): name = "sign_\(place.partName)"
            case .ability(let ability):
                name = "tool_\(ability.partName)"
                picture.glows.append(Glow(place: floor - SIMD2(0, 0.7), radius: 2.4, strength: 0.7 + 0.1 * sin(t * 1.7)))
            case .treasure(let treasure):
                name = "treasure_\(treasure.rawValue)"
                picture.glows.append(Glow(place: floor - SIMD2(0, 0.6), radius: 2, strength: 0.6 + 0.1 * sin(t * 1.3)))
            case .letter: name = "letter"
            case .elara, .finn, .keepsake, .pebble: continue
            }
            guard let part = extras.parts[name] else { continue }
            picture.batch(.extras) { $0.append(PartInstance(part, extras, at: floor + SIMD2(0, 0.04), scale: 0.72)) }
            if case .stamp = hidden.find { continue }
            guard let glint = common.parts["glint"] else { continue }
            picture.batch(.common) { list in
                for index in 0..<3 {
                    let beat = (t * 0.5 + Float(index) / 3).truncatingRemainder(dividingBy: 1), side = scatter(hidden.cell.x, Int(t * 0.5 + Float(index) / 3), index) - 0.5
                    list.append(PartInstance(glint, common, at: floor + SIMD2(side, -0.5 - beat * 0.7), scale: 0.5 * sin(beat * .pi), angle: beat))
                }
            }
        }
    }

    /// The sunstone sends sparks from her towards the nearest hidden thing, faster the nearer it is.
    private func addSunstone(_ game: Game, _ t: Float, to picture: inout Picture) {
        guard !game.isAtSurface, let away = game.sunstoneTarget, let glint = common.parts["glint"] else { return }
        let way = SIMD2(Float(away.x), Float(away.y)), distance = (way.x * way.x + way.y * way.y).squareRoot()
        // Close by, she can see it for herself.
        guard distance > 2 else { return }
        let ahead = way / distance, chest = SIMD2(Float(game.player.chest.x), Float(game.player.chest.y)), pace: Float = distance < 12 ? 1.1 : 0.55
        picture.batch(.common) { list in
            for index in 0..<4 {
                let beat = (t * pace + Float(index) / 4).truncatingRemainder(dividingBy: 1), sway = 0.07 * sin(beat * 9 + Float(index))
                let place = chest + ahead * (0.65 + 0.75 * beat) + SIMD2(-ahead.y, ahead.x) * sway
                list.append(PartInstance(glint, common, at: place, scale: 0.55 * sin(beat * .pi), angle: beat * 2))
            }
        }
    }

    /// Things to break open, what is left of them, and the pieces that fly in between.
    private func addStashes(_ world: World, _ view: View, _ t: Float, of layer: Layer, _ sheet: PartSheet, to list: inout [PartInstance]) {
        let name = "stash_\(layer.shortName)"
        /// Where it stands, if it is in this layer and on screen.
        func foot(_ cell: Cell) -> SIMD2<Float>? {
            let foot = SIMD2(Float(cell.x) + 0.5, Float(cell.y + 1) + 0.04)
            return Layer.at(depth: cell.y) == layer && view.shows(foot, within: 4) ? foot : nil
        }
        for stash in world.stashes {
            guard let foot = foot(stash.cell) else { continue }
            let scene = (sheet.scenes[name] ?? []).map { placement in
                var placement = placement
                placement.phase += scatter(stash.cell.x, stash.cell.y, 30)
                return placement
            }
            Stage(sheet, scene, offset: foot).add(to: &list, view, time: t, breeze: breeze)
        }
        for cell in world.opened {
            guard let foot = foot(cell) else { continue }
            if world.isSolid(cell.x, cell.y + 1), !world.isSolid(cell.x, cell.y), let rest = sheet.parts["\(name)_open"] {
                list.append(PartInstance(rest, sheet, at: foot, scale: 1))
            }
            guard let age = smashing[cell] else { continue }
            for (index, piece) in ["lid", "bit_1", "bit_2", "bit_3", "bit_1", "bit_2"].enumerated() {
                guard let part = sheet.parts["\(name)_\(piece)"] else { continue }
                let side = scatter(cell.x, cell.y, 31 + index) - 0.5, up = index == 0 ? 7 : 3 + 3 * scatter(cell.x, cell.y, 41 + index)
                let speed = SIMD2(index == 0 ? side : side * 7, -up)
                let place = foot + SIMD2(side * 0.5, -0.5) + speed * age + SIMD2(0, 9 * age * age)
                var instance = PartInstance(part, sheet, at: place, scale: index < 4 ? 1 : 0.6, angle: age * side * 14)
                instance.opacity = min(1, (Self.smashingTime - age) * 4)
                list.append(instance)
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
            if game.progress.seesOre || ore == .gold && game.progress.seesGold { instance.flags |= PartInstance.shines }
            list.append(instance)
        } }
    }

    /// Some grounds show light or another colour in their cracks.
    private func addSplits(_ world: World, _ view: View, to list: inout [PartInstance]) {
        let (columns, rows) = tiles(view)
        for y in rows { for x in columns where (0..<world.width).contains(x) {
            let tile = world[x, y]
            guard tile.damage > 0, tile.material != .air, tile.material != .boulder, let split = debris[Int(GroundMap.ground(tile.material, x, y))].split else { continue }
            let share = tile.damage / (tile.material.toughness ?? 1)
            guard let part = common.parts["split_\(split)_\(1 + min(Int(share * 3), 2))"] else { continue }
            var instance = PartInstance(part, common, at: SIMD2(Float(x) + 0.5, Float(y) + 0.5), scale: 0.9 + 0.5 * Float(min(share, 1)),
                                        angle: Float(Int(scatter(x, y, 8) * 4)) * .pi / 2)
            instance.flags |= PartInstance.inRock
            list.append(instance)
        } }
    }

    /// Those of the first layer are common parts. The others are in the second set of their layer.
    func addBoulders(_ game: Game, _ view: View, _ blend: Double, of layer: Layer, _ sheet: PartSheet, to list: inout [PartInstance]) {
        let name = layer == .cedarRoots ? "boulder" : "rock_\(layer.shortName)"
        func add(_ x: Int, _ y: Float, shake: Float = 0, turn: Float = 0) {
            guard Layer.at(depth: Int(y)) == layer, let part = sheet.parts["\(name)_\(scatter(x, 0, 2) < 0.5 ? 1 : 2)"] else { return }
            list.append(PartInstance(part, sheet, at: SIMD2(Float(x) + 0.5 + shake, y + 0.5), scale: 0.9, angle: turn))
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
            if game.progress.seesOre || ore == .gold && game.progress.seesGold { instance.flags |= PartInstance.shines }
            list.append(instance)
        } }
    }

    // MARK: Steam

    func addVents(_ room: Dressing.Room, _ game: Game, _ view: View, to picture: inout Picture) {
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
            guard let growth = dressing.growth(at: x, y, world, time), !isInNursery(growth.x, growth.y), let part = extras.parts[growth.part] else { continue }
            let wind = growth.wind(part, t, breeze)
            var instance = PartInstance(part, growth.pose(part, t, wind: wind))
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
        for decor in room.decor where decor.drips {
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

extension Place {
    /// As in the names of its sign and stamp.
    public var partName: String { self == .rapaNui ? "rapa_nui" : rawValue }
}

extension Ability {
    var partName: String {
        switch self {
        case .umbrella: "umbrella"
        case .springBoots: "boots"
        case .grapple: "line"
        case .mirrorLamp: "mirror"
        case .divingBell: "bell"
        }
    }
}
