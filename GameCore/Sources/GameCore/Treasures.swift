/// Rare things that change a rule for good. All of them work at once, and none is ever worn or chosen.
/// Two belong to each layer: one on the way down, and one that asks for a move from deeper in the mountain.
public enum Treasure: String, Codable, Sendable, CaseIterable, Hashable {
    case daruma, foxMask
    case sunstone, hotSpringStone
    case caravanKnot, masonsHammer
    case baobabGourd, everlastingWick
    case stationWhistle, mendedCup

    /// Whose people made it. The cup is not hidden there but high above the village, where only the rocket goes.
    public var layer: Layer { Layer(rawValue: Self.allCases.firstIndex(of: self)! / 2)! }

    public var name: String {
        switch self {
        case .daruma: "Daruma"
        case .foxMask: "Fox mask"
        case .sunstone: "Sunstone"
        case .hotSpringStone: "Hot-spring stone"
        case .caravanKnot: "Caravan knot"
        case .masonsHammer: "Mason’s hammer"
        case .baobabGourd: "Baobab gourd"
        case .everlastingWick: "Everlasting wick"
        case .stationWhistle: "Station whistle"
        case .mendedCup: "Mended cup"
        }
    }

    public var perk: String {
        switch self {
        case .daruma: "Once on each trip, get up again instead of fainting"
        case .foxMask: "Animals that hurt notice you from half as far"
        case .sunstone: "Points to the nearest hidden thing"
        case .hotSpringStone: "A minute without being hurt brings back a heart"
        case .caravanKnot: "One free rope home on every trip"
        case .masonsHammer: "The same ore touching what you break comes loose too"
        case .baobabGourd: "Copper and silver take no room in the pack"
        case .everlastingWick: "A warm glow stays when the lamp runs out"
        case .stationWhistle: "Sell and rest at any lift stop"
        case .mendedCup: "Wear one more stamp"
        }
    }
}

extension Progress {
    public func has(_ treasure: Treasure) -> Bool { finds.contains(.treasure(treasure)) }
}

// MARK: Where they are

extension World {
    /// High over the village. Nothing up there holds a line, and the best jumps end far below it.
    static let cupHeight = -14

    /// The room without a prize of its own that keeps a treasure at its `*`.
    private static func keeper(of treasure: Treasure) -> String? {
        switch treasure {
        case .foxMask: "rope_well"
        case .masonsHammer: "sun_gallery"
        case .everlastingWick: "drowned_burrow"
        default: nil
        }
    }

    /// How far down its layer a thing on the way down lies, in rows.
    private static func depth(of find: Find) -> Int {
        switch find {
        case .ability: 20
        case .treasure(.daruma): 38
        default: 14
        }
    }

    /// Hides the umbrella and the treasures. They have random numbers of their own and use places that are there already,
    /// so a mountain that somebody has begun to dig gets them too.
    mutating func hideTreasures(notIn finds: Set<Find> = []) {
        guard hasStreet else { return }
        var random = SplitMix64(seed: seed ^ 0x7EA5_02E5)
        for find in [Find.ability(.umbrella)] + Treasure.allCases.map(Find.treasure) where !finds.contains(find) && !hidden.contains(where: { $0.find == find }) {
            hidden.append(HiddenFind(find: find, cell: hidingPlace(of: find, &random)))
        }
    }

    private mutating func hidingPlace(of find: Find, _ random: inout SplitMix64) -> Cell {
        var layer = Layer.cedarRoots
        if case .treasure(let treasure) = find {
            layer = treasure.layer
            if treasure == .mendedCup { return Cell(width / 2, Self.cupHeight) }
            if let name = Self.keeper(of: treasure), let cell = prizePlace(in: name) { return cell }
            // A mountain without that room has a vault to keep it in.
            if treasure == .hotSpringStone || Self.keeper(of: treasure) != nil, let cell = openShelf(inAVaultOf: layer, &random) { return cell }
        }
        let row = layer.rawValue * Layer.rows + Self.depth(of: find)
        let taken = Set(hidden.map(\.cell) + vents.map(\.cell) + stashes.map(\.cell))
        let free = ledges(in: layer).filter { !taken.contains($0) && !hidesFinn($0) && water($0.x, $0.y) == 0 && !Self.landing.contains($0.x) }
        let near = free.filter { abs($0.y - row) <= 12 }
        // In a quiet corner, because animals that hurt keep away from hidden things and need room of their own.
        func isRoomy(_ x: Int, _ y: Int) -> Bool { (-1...1).allSatisfy { !isSolid(x + $0, y) } && !isSolid(x, y - 1) && isSolid(x, y + 1) }
        let room = near.map { cell in (-1...1).reduce(0) { sum, dy in sum + (-3...3).count { isRoomy(cell.x + $0, cell.y + dy) } } }
        let quiet = zip(near, room).filter { $0.1 <= (room.min() ?? 0) }.map(\.0)
        return quiet.randomElement(using: &random) ?? free.min { abs($0.y - row) < abs($1.y - row) } ?? digPocket(near: row, &random)
    }

    private func prizePlace(in name: String) -> Cell? {
        guard let placed = rooms.first(where: { $0.name == name }), let mark = Room.named(name)?.cells(["*"]).first else { return nil }
        let cell = Cell(placed.corner.x + mark.x, placed.corner.y + mark.y)
        return !isSolid(cell.x, cell.y) && isSolid(cell.x, cell.y + 1) && !hidden.contains { $0.cell == cell } ? cell : nil
    }

    /// Clears one tile inside a vault that is still whole.
    private mutating func openShelf(inAVaultOf layer: Layer, _ random: inout SplitMix64) -> Cell? {
        let rows = layer.rawValue * Layer.rows..<(layer.rawValue + 1) * Layer.rows
        let shelves = rows.flatMap { y in (1..<(width - 1)).map { Cell($0, y) } }.filter { cell in
            self[cell.x, cell.y].ore != .gold && self[cell.x, cell.y + 1].material == .clay && isInVault(cell.x, cell.y)
                && self[cell.x, cell.y - 1].material == .seal
        }
        guard let cell = shelves.randomElement(using: &random) else { return nil }
        self[cell.x, cell.y] = Tile(.air)
        return cell
    }

    /// A third more opals and pearls in the last layer than the rocket costs. Random numbers of their own leave everything else where it was.
    mutating func enrichTheSea() {
        var random = SplitMix64(seed: seed ^ 0x0CEA_9EA1), worth = 0
        let top = Layer.edgeOfTheSea.rawValue * Layer.rows + 4, bottom = Layer.rows * Layer.allCases.count
        while worth < Progress.rocketPrice * 4 / 3 {
            let cell = Cell(Int.random(in: 0..<width, using: &random), Int.random(in: top..<bottom, using: &random)), tile = self[cell.x, cell.y]
            guard tile.material.toughness != nil, tile.material != .sand, tile.ore == nil, !isInRoom(cell.x, cell.y) else { continue }
            let ore: Ore = random.unit() < 0.4 ? .pearl : .opal
            self[cell.x, cell.y].ore = ore
            worth += ore.value
        }
    }

    /// Whether somebody with these things can get to a hidden thing at all.
    func isWithinReach(_ item: HiddenFind, of progress: Progress) -> Bool {
        if item.cell.y < 0 { return progress.hasRocket }
        if let needs = room(at: item.cell.x, item.cell.y).flatMap({ Room.named($0.name) })?.needs, !needs.allSatisfy(progress.has) { return false }
        let isSealed = [(1, 0), (-1, 0), (0, 1), (0, -1)].allSatisfy { x, y in (1...5).contains { self[item.cell.x + x * $0, item.cell.y + y * $0].material == .seal } }
        return !isSealed || progress.has(.mirrorLamp)
    }
}

// MARK: What they do

extension Game {
    /// From her middle to the nearest hidden thing that she can get to, for the sunstone, or for anyone who asked for hints.
    public var sunstoneTarget: Vec2? {
        guard progress.has(.sunstone) || progress.assist.hints else { return nil }
        let from = player.chest
        return world.hidden.filter { world.isWithinReach($0, of: progress) }
            .map { Vec2(Double($0.cell.x) + 0.5 - from.x, Double($0.cell.y) + 0.5 - from.y) }
            .min { $0.x * $0.x + $0.y * $0.y < $1.x * $1.x + $1.y * $1.y }
    }

    /// The station whistle works where the lift stops, once there is a lift to hear it.
    public var canBlowWhistle: Bool {
        progress.has(.stationWhistle) && progress.repairs.contains(.lift) && !isAtSurface && liftStop != nil
    }

    /// Sells the pack and brings back hearts and light, without going home. Returns the coins earned.
    @discardableResult
    public mutating func blowWhistle() -> Int {
        guard canBlowWhistle else { return 0 }
        let earned = progress.unloadPack()
        player.health = progress.maxHealth
        player.lampLeft = progress.lampSeconds
        return earned
    }

    /// The hot-spring stone brings a heart back after a while without being hurt.
    mutating func warmUp(_ dt: Double, _ events: inout [Event]) {
        guard progress.has(.hotSpringStone), !isAtSurface, player.health < progress.maxHealth else { gear.unhurt = 0; return }
        gear.unhurt += dt
        guard gear.unhurt >= Gear.healing else { return }
        gear.unhurt = 0
        player.health += 1
        events.append(.healed)
    }

    /// Breaks what is left of a vein of the same ore, for the mason's hammer. It stops when the pack is full.
    mutating func loosenVein(of ore: Ore, from cell: Cell, _ events: inout [Event]) {
        guard progress.has(.masonsHammer) else { return }
        var edge = [cell], count = 0
        while let here = edge.popLast() {
            for next in [Cell(here.x + 1, here.y), Cell(here.x - 1, here.y), Cell(here.x, here.y + 1), Cell(here.x, here.y - 1)] {
                let tile = world[next.x, next.y]
                guard count < Gear.vein, tile.ore == ore, world.canBeDug(next), tile.material.requiredPickaxe <= progress.level(.pickaxe), progress.hasRoom(for: ore) else { continue }
                open(next, &events)
                count += 1
                edge.append(next)
            }
        }
    }
}
