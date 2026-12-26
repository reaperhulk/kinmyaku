/// The grapple line, the mirror lamp and moving under water.
extension Player {
    /// A line that has caught hold of the rock.
    public struct Line: Codable, Sendable, Equatable {
        public let cell: Cell
        /// Where on the tile it holds.
        public let end: Vec2
        var length: Double
    }

    /// The hand that throws the line, and the lamp's height.
    public var chest: Vec2 { Vec2(position.x, position.y - 0.55) }
    /// Air left under water, from 0 to 1.
    public var breathShare: Double { max(0, breath) / Feel.breath }
    var mouth: Vec2 { Vec2(position.x, position.y - 0.78) }
}

extension Game {
    // MARK: Grapple line

    /// Throws the line toward the stick, or up and ahead when the stick is at rest. Holding on reels it in.
    mutating func useLine(_ input: Input, _ dt: Double, _ events: inout [Event]) {
        let pressed = input.tool && !toolWasHeld
        toolWasHeld = input.tool
        guard progress.has(.grapple) else { return }
        if let line = player.line, !input.tool || !world.isSolid(line.cell.x, line.cell.y) { player.line = nil }
        guard pressed else { return }
        var aim = input.move
        let push = (aim.x * aim.x + aim.y * aim.y).squareRoot()
        aim = push > 0.35 ? Vec2(aim.x / push, aim.y / push) : Vec2(player.facing * 0.5, -0.866)
        if let line = lineHit(from: player.chest, aim) {
            player.line = line
            player.grounded = false
            events.append(.grappled(line.cell))
        } else {
            events.append(.grappleMissed)
        }
    }

    private func lineHit(from start: Vec2, _ aim: Vec2) -> Player.Line? {
        let reach = progress.wears(.madagascar) ? Feel.lineReach + 1 : Feel.lineReach
        var gone = 0.0
        while gone < reach {
            gone += 0.05
            let point = Vec2(start.x + aim.x * gone, start.y + aim.y * gone)
            guard point.y > -9 else { return nil }
            let cell = Cell(Int(point.x.rounded(.down)), Int(point.y.rounded(.down)))
            // Falling and shaking boulders do not hold.
            if world.isSolid(cell.x, cell.y) { return Player.Line(cell: cell, end: point, length: gone) }
        }
        return nil
    }

    /// Bends the player's speed so that they swing on the line while it is reeled in.
    mutating func pullLine(_ dt: Double) {
        guard var line = player.line else { return }
        let from = player.chest
        let gap = Vec2(line.end.x - from.x, line.end.y - from.y)
        let far = (gap.x * gap.x + gap.y * gap.y).squareRoot()
        line.length = min(line.length, far)
        line.length = max(Feel.lineRest, line.length - Feel.lineSpeed * dt)
        player.line = line
        guard far > line.length, far > 0.001 else { return }
        let way = Vec2(gap.x / far, gap.y / far)
        let along = player.velocity.x * way.x + player.velocity.y * way.y
        let wanted = min((far - line.length) / dt, Feel.lineSpeed)
        guard along < wanted else { return }
        player.velocity.x += way.x * (wanted - along)
        player.velocity.y += way.y * (wanted - along)
    }

    // MARK: Under water

    /// True while the player's head is below the surface.
    public var isUnderWater: Bool { world.waterLine(at: player.mouth) != nil }

    /// Row of the surface when the player's chest is under water.
    var swimLine: Double? { world.waterLine(at: player.chest) }

    /// Air never runs out, so there is no need to count it.
    public var breathesFreely: Bool { progress.has(.divingBell) || progress.assist.staysWell }

    mutating func breathe(_ dt: Double, _ events: inout [Event]) {
        guard isUnderWater, !breathesFreely else {
            player.breath = min(Feel.breath, player.breath + dt * 4)
            return
        }
        player.breath -= dt
        guard player.breath <= 0 else { return }
        // Hurt now and then rather than all at once, so there is time to get out.
        player.breath = 2
        hurt(&events)
    }

    // MARK: Mirror lamp

    /// The lamp's beam wakes sealed vaults. The whole seal crumbles once it has been lit for a moment.
    mutating func shineMirror(_ input: Input, _ dt: Double, _ events: inout [Event]) {
        guard progress.has(.mirrorLamp), player.lampLeft > 0 || isAtSurface, let seal = litSeal(input) else {
            mirrorHeat = max(0, mirrorHeat - dt * 2)
            return
        }
        if mirrorHeat == 0 { events.append(.sealLit(seal)) }
        mirrorHeat += dt
        guard mirrorHeat >= Feel.sealTime else { return }
        mirrorHeat = 0
        var edge = [seal], opened: [Cell] = []
        while let cell = edge.popLast() {
            guard world[cell.x, cell.y].material == .seal else { continue }
            world[cell.x, cell.y] = Tile(.air)
            opened.append(cell)
            for y in -1...1 { for x in -1...1 { edge.append(Cell(cell.x + x, cell.y + y)) } }
        }
        for cell in opened {
            world.disturb(cell)
            loosenBoulder(above: cell, &events)
        }
        events.append(.sealBroken(opened.sorted { ($0.y, $0.x) < ($1.y, $1.x) }))
    }

    /// The first tile in the beam, when it is a seal. The beam follows the stick, or the way the player faces.
    private func litSeal(_ input: Input) -> Cell? {
        let isUpright = abs(input.move.y) > 0.5 && abs(input.move.y) > abs(input.move.x)
        let step = isUpright ? (0, input.move.y > 0 ? 1 : -1) : (player.facing > 0 ? 1 : -1, 0)
        var cell = Cell(Int(player.chest.x.rounded(.down)), Int(player.chest.y.rounded(.down)))
        for _ in 0..<Feel.beamReach {
            cell = Cell(cell.x + step.0, cell.y + step.1)
            guard world.isSolid(cell.x, cell.y) else { continue }
            return world[cell.x, cell.y].material == .seal ? cell : nil
        }
        return nil
    }
}

extension World {
    /// Vaults packed with gems and gold, one or two in each layer, shut until the mirror lamp is found.
    /// Their ore is a bonus on top of what the game needs.
    mutating func sealVaults(_ random: inout SplitMix64) {
        for layer in Layer.allCases {
            let rows = layer.rawValue * Layer.rows
            for band in [30, 46] where layer != .cedarRoots || band > 30 {
                let left = 4 + Int(random.unit() * Double(width - 12)), top = rows + band + Int(random.unit() * 5)
                for y in top..<(top + 4) { for x in left..<(left + 6) {
                    let isEdge = y == top || y == top + 3 || x == left || x == left + 5
                    if isEdge { self[x, y] = Tile(.seal); continue }
                    let roll = random.unit()
                    self[x, y] = Tile(.clay, ore: roll < 0.4 ? .gold : Self.gem(layer, random.unit()))
                } }
            }
        }
    }

    private static func gem(_ layer: Layer, _ roll: Double) -> Ore {
        switch layer {
        case .cedarRoots, .fireAndIce: .amethyst
        case .roseCity: roll < 0.7 ? .amethyst : .opal
        case .redEarth: .opal
        case .edgeOfTheSea: roll < 0.4 ? .opal : .pearl
        }
    }
}
