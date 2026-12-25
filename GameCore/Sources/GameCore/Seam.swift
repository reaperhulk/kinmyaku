/// The way into the Seam: a cave above the hall where the last gate has room to stand, and beside it a shaft down into the hall.
extension World {
    /// How high the cave is in each column, from where one walks in to the shaft. The gate stands over the middle of the floor.
    private static let caveHeights = [2, 3, 4, 4, 5, 5, 5, 4, 4, 3]
    private static let shaftWidth = 2
    /// Rows of the cave's floor and of what is under it.
    private static let floorHeight = 2
    /// The great bowl stands under these columns, and nobody should drop into it.
    private static let bowl = 14..<26

    /// Every place where the cave can be, clear of the given boxes. Its shaft is on the right, or on the left when mirrored.
    func seamCaves(clearOf boxes: [PlacedRoom]) -> [(cave: PlacedRoom, isMirrored: Bool)] {
        let count = Self.caveHeights.count, height = Self.caveHeights.max()! + Self.floorHeight
        let top = Layer.allCases.count * Layer.rows - height
        return (2...(width - 2 - count)).flatMap { left in
            let cave = PlacedRoom(name: "", corner: Cell(left, top), width: count, height: height)
            guard !boxes.contains(where: { cave.touches($0, gap: 1) }) else { return [(cave: PlacedRoom, isMirrored: Bool)]() }
            return [false, true].filter { isMirrored in
                let shaft = isMirrored ? left : left + count - Self.shaftWidth
                return !(shaft..<(shaft + Self.shaftWidth)).overlaps(Self.bowl)
            }.map { (cave, $0) }
        }
    }

    /// Digs the cave beside the rooms that are about to be built. It has random numbers of its own.
    mutating func openTheSeam(besides layout: [(Room, Cell)]) {
        var random = SplitMix64(seed: seed ^ 0x5EA_3A7E)
        let hall = Layer.allCases.count * Layer.rows, foot = hall - Self.floorHeight - 1, count = Self.caveHeights.count
        let boxes = layout.map { PlacedRoom(name: $0.0.name, corner: $0.1, width: $0.0.width, height: $0.0.height) }
        let places = seamCaves(clearOf: boxes + solidBoxes(in: (hall - Layer.rows)..<hall))
        guard let (cave, isMirrored) = places.randomElement(using: &random) else { return }
        for (step, height) in Self.caveHeights.enumerated() {
            let x = cave.corner.x + (isMirrored ? count - 1 - step : step), isShaft = step >= count - Self.shaftWidth
            for y in (foot + 1 - height)..<(isShaft ? hall : foot + 1) { self[x, y] = Tile(.air) }
            if !isShaft, !isSolid(x, foot + 1) { self[x, foot + 1] = Tile(.stone) }
        }
        seamCave = cave
    }
}
