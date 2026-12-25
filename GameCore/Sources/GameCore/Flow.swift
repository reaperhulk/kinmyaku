/// Sand that pours and water that runs. Both move a tile at a time, and only near something that changed.
extension World {
    /// As much water as an open tile holds.
    public static let fullWater = 16
    static let flowInterval = 0.06

    /// Water in a tile, from 0 to `fullWater`. For a moment there can be more, which then pushes its way out.
    public func water(_ x: Int, _ y: Int) -> Int {
        guard x >= 0, x < width, y >= 0, y < height else { return 0 }
        return Int(waterLevels[y * width + x])
    }

    mutating func setWater(_ x: Int, _ y: Int, _ amount: Int) {
        guard x >= 0, x < width, y >= 0, y < height else { return }
        waterLevels[y * width + x] = UInt8(clamping: amount)
    }

    /// Row of the water's surface at a point, or nil when the point is dry. Smaller is higher.
    public func waterLine(at point: Vec2) -> Double? {
        let x = Int(point.x.rounded(.down))
        var y = Int(point.y.rounded(.down))
        guard water(x, y) > 0 else { return nil }
        while water(x, y) >= Self.fullWater, water(x, y - 1) > 0 { y -= 1 }
        let line = Double(y + 1) - Double(min(water(x, y), Self.fullWater)) / Double(Self.fullWater)
        return point.y >= line ? line : nil
    }

    /// Call when a tile opens or closes, so that whatever rests on it or beside it starts to move.
    mutating func disturb(_ cell: Cell) {
        for y in (cell.y - 1)...(cell.y + 1) { for x in (cell.x - 1)...(cell.x + 1) {
            if self[x, y].material == .sand || water(x, y) > 0 { restless.insert(Cell(x, y)) }
        } }
    }

    /// One round of pouring. `isTaken` is true for tiles that the player or a falling boulder is in.
    /// Returns the tiles that sand left, for dust and for boulders that lose their footing.
    mutating func flow(isTaken: (Cell) -> Bool) -> [(from: Cell, to: Cell)] {
        guard !restless.isEmpty else { return [] }
        // Lowest first, so a column falls together. The order must be the same in every run.
        let cells = restless.sorted { ($1.y, $0.x) < ($0.y, $1.x) }
        restless.removeAll(keepingCapacity: true)
        var moves: [(from: Cell, to: Cell)] = []
        for cell in cells {
            if self[cell.x, cell.y].material == .sand {
                if let target = sandTarget(cell, isTaken) {
                    pour(from: cell, to: target)
                    moves.append((cell, target))
                } else if [(-1, 1), (0, 1), (1, 1)].contains(where: { dx, dy in
                    !isSolid(cell.x + dx, cell.y + dy) && isTaken(Cell(cell.x + dx, cell.y + dy))
                }) {
                    // It waits for the player to step aside.
                    restless.insert(cell)
                }
            } else if water(cell.x, cell.y) > 0, !isSolid(cell.x, cell.y) {
                runWater(cell)
            }
        }
        return moves
    }

    private func sandTarget(_ cell: Cell, _ isTaken: (Cell) -> Bool) -> Cell? {
        func isFree(_ x: Int, _ y: Int) -> Bool { !isSolid(x, y) && !isTaken(Cell(x, y)) }
        if !isSolid(cell.x, cell.y + 1) { return isFree(cell.x, cell.y + 1) ? Cell(cell.x, cell.y + 1) : nil }
        // Always the same side for a tile, so heaps lean both ways.
        let first = (cell.x &+ cell.y) % 2 == 0 ? 1 : -1
        for side in [first, -first] where isFree(cell.x + side, cell.y) && isFree(cell.x + side, cell.y + 1) {
            return Cell(cell.x + side, cell.y + 1)
        }
        return nil
    }

    /// Sand and water change places.
    private mutating func pour(from: Cell, to: Cell) {
        let tile = self[from.x, from.y], wet = water(to.x, to.y)
        self[to.x, to.y] = tile
        self[from.x, from.y] = Tile(.air)
        setWater(to.x, to.y, 0)
        setWater(from.x, from.y, water(from.x, from.y) + wet)
        disturb(from)
        disturb(to)
        restless.insert(to)
    }

    /// Water in a tile that something has filled is pushed up and out, and never lost while there is anywhere to go.
    mutating func pushWater(outOf cell: Cell) {
        let amount = water(cell.x, cell.y)
        guard amount > 0 else { return }
        for y in stride(from: cell.y - 1, through: 0, by: -1) {
            for x in [cell.x, cell.x - 1, cell.x + 1] where !isSolid(x, y) && water(x, y) + amount < 256 {
                setWater(x, y, water(x, y) + amount)
                setWater(cell.x, cell.y, 0)
                restless.insert(Cell(x, y))
                return
            }
        }
    }

    private mutating func runWater(_ cell: Cell) {
        var amount = water(cell.x, cell.y)
        let before = amount
        func room(_ x: Int, _ y: Int) -> Bool { x >= 0 && x < width && y >= 0 && y < height && !isSolid(x, y) }
        func give(_ x: Int, _ y: Int, _ share: Int) {
            guard share > 0 else { return }
            setWater(x, y, water(x, y) + share)
            amount -= share
            restless.insert(Cell(x, y))
        }
        if room(cell.x, cell.y + 1) { give(cell.x, cell.y + 1, min(amount, max(0, Self.fullWater - water(cell.x, cell.y + 1)))) }
        if amount > 0 {
            let first = (cell.x &+ cell.y) % 2 == 0 ? 1 : -1
            for side in [first, -first] where room(cell.x + side, cell.y) {
                give(cell.x + side, cell.y, (amount - water(cell.x + side, cell.y)) / 2)
            }
        }
        if amount > Self.fullWater, room(cell.x, cell.y - 1) { give(cell.x, cell.y - 1, amount - Self.fullWater) }
        guard amount != before else {
            level(cell)
            return
        }
        setWater(cell.x, cell.y, amount)
        disturb(cell)
        restless.insert(cell)
    }

    /// Evens out a stretch of water that is nearly level already, so that surfaces come to rest flat.
    private mutating func level(_ cell: Cell) {
        func holds(_ x: Int) -> Bool {
            x >= 0 && x < width && !isSolid(x, cell.y) && water(x, cell.y) > 0
                && (isSolid(x, cell.y + 1) || water(x, cell.y + 1) >= Self.fullWater)
        }
        guard holds(cell.x) else { return }
        var (left, right) = (cell.x, cell.x)
        while holds(left - 1), abs(water(left - 1, cell.y) - water(left, cell.y)) <= 1 { left -= 1 }
        while holds(right + 1), abs(water(right + 1, cell.y) - water(right, cell.y)) <= 1 { right += 1 }
        let levels = (left...right).map { water($0, cell.y) }
        guard levels.max()! - levels.min()! > 1 else { return }
        let total = levels.reduce(0, +), count = levels.count
        for (index, x) in (left...right).enumerated() {
            setWater(x, cell.y, total / count + (index < total % count ? 1 : 0))
            disturb(Cell(x, cell.y))
        }
    }

    var totalWater: Int { waterLevels.reduce(0) { $0 + Int($1) } }

    // MARK: A new mountain

    /// Drifts of loose sand in Rose City. None of it holds ore, and none lies under a cave's floor.
    mutating func placeSand(_ random: inout SplitMix64) {
        let rows = (Layer.roseCity.rawValue * Layer.rows + 4)..<((Layer.roseCity.rawValue + 1) * Layer.rows - 3)
        for _ in 0..<16 {
            let (cx, cy) = (Int(random.unit() * Double(width)), rows.lowerBound + Int(random.unit() * Double(rows.count)))
            let (rx, ry) = (2 + random.unit() * 2.5, 1.2 + random.unit() * 1.6)
            for y in (cy - 3)...(cy + 3) where rows.contains(y) { for x in (cx - 5)...(cx + 5) {
                let (dx, dy) = (Double(x - cx) / rx, Double(y - cy) / ry)
                guard dx * dx + dy * dy < 1, self[x, y].material.toughness != nil, self[x, y].ore == nil,
                      isSolid(x, y - 1), isSolid(x, y + 1) else { continue }
                self[x, y] = Tile(.sand)
            } }
        }
    }

    /// Fills the low parts of caves at Edge of the Sea. Each pool is still until somebody digs beside it.
    mutating func placePools(_ random: inout SplitMix64) {
        let top = Layer.edgeOfTheSea.rawValue * Layer.rows + 6, bottom = (Layer.edgeOfTheSea.rawValue + 1) * Layer.rows - 1
        for y in top..<bottom { for x in 1..<(width - 1) {
            // The floor of a cave, with the surface up to three rows above it.
            guard !isSolid(x, y), isSolid(x, y + 1), water(x, y) == 0, random.unit() < 0.18 else { continue }
            let surface = max(top, y - Int(random.unit() * 3))
            var edge = [Cell(x, y)], pool: Set<Cell> = []
            while let cell = edge.popLast() {
                guard cell.y >= surface, !isSolid(cell.x, cell.y), pool.insert(cell).inserted else { continue }
                edge += [Cell(cell.x + 1, cell.y), Cell(cell.x - 1, cell.y), Cell(cell.x, cell.y + 1), Cell(cell.x, cell.y - 1)]
            }
            // A pool that would run out into the Seam is not a pool.
            guard pool.allSatisfy({ $0.y < bottom && !isInRoom($0.x, $0.y) }) else { continue }
            for cell in pool { setWater(cell.x, cell.y, Self.fullWater) }
        } }
    }
}
