import GameCore

/// Everyone who is drawn as triangles, kept in step with the game. The app needs nothing else from this package.
public struct Cast: Sendable {
    public struct Figure: Sendable {
        public var mesh = Mesh()
        public var opacity: Float = 1
        /// Whose drawing it is, and where they stood. Only for villagers.
        var person: Townsperson?, x = 0.0
        /// Which creature it is, and where its drawing is now, in tiles.
        var creature: Int?, place = SIMD2<Float>()
        public init() {}
    }

    /// Farthest first. The miner is always the last.
    public private(set) var figures: [Figure] = []
    public private(set) var miner = Miner()
    /// Where feet came down since the last update, in tiles.
    public private(set) var footfalls: [SIMD2<Double>] = []

    /// Where Elara sits in the village, outside the bathhouse.
    public static let porch = Vec2(19.2, 0)

    private var elaras: [Layer: Elara] = [:]
    private var villageElara: Elara?
    private var finn: Finn?
    /// Where to put Finn's words, in tiles, while he rides along awake or asleep.
    public var finnsMouth: SIMD2<Double>? { miner.finnsMouth }
    public private(set) var villagers = VillagerCast()
    private var creatures = CreatureCast()
    private var isEven = false

    private let seat: Vec2
    /// Below this many seconds a frame is one of 120 a second, also at the slower paces of the assist page.
    private static let shortFrame = 0.0095

    /// `seat` is where Elara waits once she has been brought home.
    public init(seat: Vec2 = porch) { self.seat = seat }

    /// Moves a villager's mouth while their words are shown.
    public mutating func speak(_ person: Townsperson, for seconds: Double) { villagers.speak(person, for: seconds) }

    public mutating func cheer() {
        miner.cheer()
        villagers.celebrate()
    }

    /// - Parameters:
    ///   - position: where to draw the feet, between the last two steps of the game.
    ///   - events: everything that happened since the last drawn frame.
    ///   - reach: how many tiles can be seen from the player to each side and up or down.
    ///   - points: what Finn shows her from her back, in tiles.
    ///   - seen: the columns that are on the screen. Villagers outside them live on, but are not drawn.
    public mutating func update(_ dt: Double, _ game: Game, position: Vec2, input: Input, events: [Event], reach: Vec2,
                                seen: ClosedRange<Double> = -.infinity ... .infinity, points: Vec2? = nil) {
        func isNear(_ place: Vec2) -> Bool { abs(place.x - position.x) < reach.x * 2 + 2 && abs(place.y - position.y) < reach.y + 3 }

        for hidden in game.world.hidden {
            guard case .elara(let layer) = hidden.find, elaras[layer] == nil else { continue }
            let floor = Vec2(Double(hidden.cell.x) + 0.5, Double(hidden.cell.y + 1))
            if isNear(floor) { elaras[layer] = Elara(sleepingAt: floor) }
        }
        if finn == nil, let cell = game.world.nursery { finn = Finn(at: Vec2(Double(cell.x) + 0.5, Double(cell.y + 1))) }
        for event in events {
            if case .found(.elara(let layer)) = event { elaras[layer]?.found() }
            if case .found(.finn) = event { finn?.found() }
        }

        for (layer, elara) in elaras {
            var elara = elara
            elara.update(dt, miner: position, basket: miner.basketRim)
            let isHidden = game.world.hidden.contains { $0.find == .elara(layer) }
            // Someone who leaves in a hurry finds her in the basket all the same.
            let isLeftBehind = !isHidden && !isNear(elara.position)
            if elara.isInBasket || isLeftBehind { miner.carriesElara = true }
            elaras[layer] = elara.isInBasket || isLeftBehind || (isHidden && !isNear(elara.position)) ? nil : elara
        }
        // Once Finn has had his hug he comes along. A game that goes on later starts with him on her back.
        let isFound = game.progress.finds.contains(.finn) && !events.contains { $0 == .found(.finn) }
        if isFound, !miner.carriesFinn {
            if let finn, finn.wasMet, isNear(finn.position) {
                _ = miner.take(finn)
            } else { miner.carriesFinn = true }
        }
        miner.finnPointsAt = points
        let hasFinn = !miner.carriesFinn && (finn.map { isNear($0.position) } ?? false)
        if hasFinn { finn!.update(dt, miner: position) }

        let isHome = Layer.allCases.contains { game.progress.finds.contains(.elara($0)) } && !miner.carriesElara && elaras.values.allSatisfy { $0.isAsleep }
        if !isHome { villageElara = nil } else if villageElara == nil { villageElara = Elara(sittingAt: seat) }
        let showsVillageElara = isHome && isNear(seat)
        if showsVillageElara { villageElara!.update(dt, miner: position, basket: miner.basketRim) }

        let friend = elaras.values.first { !$0.isAsleep }?.position ?? (hasFinn ? finn!.position : nil)
        miner.update(dt, position: position, player: game.player, input: input, pack: game.progress.pack,
                     capacity: game.progress.packCapacity, digging: game.digTarget(input), rhythm: game.progress.digInterval, friend: friend,
                     water: game.world.waterLine(at: Vec2(position.x, position.y - 0.78)), hasBell: game.progress.has(.divingBell),
                     mirrorHeat: game.mirrorHeat, gear: game.gear, events: events)
        footfalls = miner.footfalls + (hasFinn ? finn!.footfalls : [])

        villagers.update(dt, game, position: position, reach: reach)
        creatures.update(dt, game, miner: position, reach: reach)

        // Drawn into meshes that are kept, so that their storage is used again.
        var used = 0
        func next(_ figures: inout [Figure], _ opacity: Double = 1, _ draw: (inout Mesh) -> Void) {
            if used == figures.count { figures.append(Figure()) }
            draw(&figures[used].mesh)
            figures[used].opacity = Float(opacity)
            (figures[used].person, figures[used].creature) = (nil, nil)
            used += 1
        }
        isEven.toggle()
        for villager in villagers.visible where villager.isSeen(in: seen) {
            // At 120 pictures a second those who stay where they are take turns, half of them in each. They cost the most of all figures.
            if dt < Self.shortFrame, (villager.person.index % 2 == 0) == isEven, used < figures.count, figures[used].person == villager.person, figures[used].x == villager.x {
                figures[used].opacity = Float(villager.opacity)
                used += 1
            } else {
                next(&figures, villager.opacity) { villager.draw(into: &$0) }
                (figures[used - 1].person, figures[used - 1].x) = (villager.person, villager.x)
            }
        }
        for (index, creature) in creatures.inOrder {
            let place = SIMD2<Float>(creature.place / Puppet.unitsPerTile)
            // Creatures take turns too, on the move as well: the body goes along 120 times a second, and legs, tail and face follow at 60.
            if dt < Self.shortFrame, (index % 2 == 0) == isEven, used < figures.count, figures[used].creature == index {
                figures[used].mesh.move(by: place - figures[used].place)
                used += 1
            } else {
                next(&figures) { creature.draw(into: &$0) }
                figures[used - 1].creature = index
            }
            figures[used - 1].place = place
        }
        if showsVillageElara { next(&figures) { villageElara!.draw(into: &$0) } }
        for layer in Layer.allCases { if let elara = elaras[layer] { next(&figures) { elara.draw(into: &$0) } } }
        // He is part of her figure, unless she is fading away: he stays.
        let isBesideHer = hasFinn && miner.fade == 1
        if miner.carriesFinn, let finn, isNear(finn.bearPlace) { next(&figures) { finn.drawBear(alone: &$0) } }
        if hasFinn, !isBesideHer { next(&figures) { finn!.draw(into: &$0) } }
        next(&figures, miner.fade) { miner.draw(into: &$0, with: isBesideHer ? finn : nil) }
        figures.removeLast(figures.count - used)
    }
}
