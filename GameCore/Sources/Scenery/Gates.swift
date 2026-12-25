import GameCore

/// The gates where one layer meets the next. Each stands in a natural passage that is wide and high enough to walk through it.
struct Gates: Sendable {
    struct Gate: Sendable {
        /// 1 between the first two layers, up to 5 between the last one and the Seam.
        let border: Int
        /// The tile at the foot of its middle.
        let foot: Cell

        /// The tiles that it stands in: an opening of three by three between two posts, and the arch above.
        var tiles: [Cell] { (foot.x - 2...foot.x + 2).flatMap { x in (foot.y - 3...foot.y).map { Cell(x, $0) } } }
        /// What carries the posts.
        var ground: [Cell] { [foot.y, foot.y + 1].flatMap { [Cell(foot.x - 2, $0), Cell(foot.x + 2, $0)] } }
    }

    /// How far from the border a gate may stand, how many there are for each, and how far apart, in tiles.
    private static let reach = 10, most = 2, gap = 12

    let gates: [Gate]
    private let stage: Stage?

    /// `taken` are tiles that have to stay in view.
    init(_ world: World, _ sheet: PartSheet?, taken: Set<Cell> = []) {
        var gates: [Gate] = []
        // The hall of the Seam has room for the great bowl alone.
        let bottom = Layer.allCases.count * Layer.rows - 1
        for border in 1...Layer.allCases.count {
            var found: [(gate: Gate, worth: Int)] = []
            let row = border * Layer.rows
            for y in row - Self.reach...min(row + Self.reach, bottom) { for x in 2..<world.width - 2 {
                let gate = Gate(border: border, foot: Cell(x, y))
                func isOpen(_ x: Int, _ y: Int) -> Bool { !world.isSolid(x, y) && world.water(x, y) == 0 }
                func isFirm(_ x: Int, _ y: Int) -> Bool { world.isSolid(x, y) && ![.boulder, .sand].contains(world[x, y].material) }
                guard (x - 1...x + 1).allSatisfy({ x in (y - 2...y).allSatisfy { isOpen(x, $0) } }),
                      (x - 1...x + 1).allSatisfy({ isFirm($0, y + 1) }),
                      // A post stands on the ground, or is let into the rock beside the passage.
                      [x - 2, x + 2].allSatisfy({ isFirm($0, y + 1) || isFirm($0, y) }),
                      gate.tiles.allSatisfy({ world.room(at: $0.x, $0.y) == nil && !taken.contains($0) }) else { continue }
                // The more of it is in the open the better, and it is best near the border.
                found.append((gate, gate.tiles.count { isOpen($0.x, $0.y) } * 2 - abs(y - row)))
            } }
            var chosen: [Gate] = []
            for (gate, _) in found.sorted(by: { ($0.worth, $1.gate.foot.x) > ($1.worth, $0.gate.foot.x) }) where chosen.count < Self.most {
                if chosen.allSatisfy({ abs($0.foot.x - gate.foot.x) >= Self.gap }) { chosen.append(gate) }
            }
            gates += chosen
        }
        self.gates = gates
        stage = sheet.map { sheet in
            Stage(sheet, gates.map { Placement("gate_\($0.border)", x: Float($0.foot.x) + 0.5, y: Float($0.foot.y + 1) + 0.04) }, groups: Array(gates.indices))
        }
    }

    /// Whether any of them is less than `margin` rows away.
    func isNear(_ row: Float, within margin: Float) -> Bool { gates.contains { abs(Float($0.foot.y) - row) < margin } }

    func add(to picture: inout Scenery.Picture, _ world: World, _ view: View, time: Float, breeze: Breeze) {
        guard let stage, isNear(view.camera.y, within: view.reach.y + 5) else { return }
        picture.batch(.thresholds) { list in
            // It falls when both of its posts have lost their ground.
            stage.add(to: &list, view, time: time, breeze: breeze) { index in gates[index].ground.contains { world.isSolid($0.x, $0.y) } }
        }
    }
}
