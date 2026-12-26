/// Ten things that nobody notices but Finn. They stand in the mountain only once he has been found, so nothing gives him away before.
/// What is in them comes in this order, whichever she opens first.
///
/// The raw values are in every save, so they stay as they are.
public enum Keepsake: String, Codable, Sendable, CaseIterable, Hashable {
    case sock, spoon, lid, acorn, bell, smallerJar = "smaller_jar", button, feather, otherSock = "other_sock", emptyJar = "empty_jar"

    public var number: Int { Self.allCases.firstIndex(of: self)! + 1 }

    /// As on the card.
    public var title: String {
        switch self {
        case .sock: "One sock"
        case .spoon: "A wooden spoon"
        case .lid: "A lid"
        case .acorn: "An acorn"
        case .bell: "A bell"
        case .smallerJar: "A smaller jar"
        case .button: "A button"
        case .feather: "A feather"
        case .otherSock: "The other sock"
        case .emptyJar: "Nothing at all"
        }
    }

    public var detail: String {
        switch self {
        case .sock: "He is as pleased as if it were gold"
        case .spoon: "He hits a rock with it, and then the ground, and then the spoon"
        case .lid: "It fits nothing down here. He checks"
        case .acorn: "He puts it in your pocket and pats it twice"
        case .bell: "It has lost its voice, so he does the ringing"
        case .smallerJar: "He looks at it. He looks at you. \"Obey!\""
        case .button: "From inside the smaller jar. He holds it up to your coat"
        case .feather: "He blows on it, and claps when it comes back"
        case .otherSock: "He knew. He knew all along"
        case .emptyJar: "He climbs in, sits down, and waits for you to find him"
        }
    }
}

extension World {
    static let jarsInLayer = Keepsake.allCases.count / Layer.allCases.count

    /// Stands what is missing of his jars on free ground, the first of them not far from where he was found.
    mutating func hideFinnsJars(opened count: Int) {
        guard seed != 0, !stashes.contains(where: \.isFinns), count < Keepsake.allCases.count else { return }
        var random = SplitMix64(seed: seed ^ 0xF1_4400)
        let taken = Set(hidden.map(\.cell) + vents.map(\.cell) + opened)
        func way(_ cell: Cell) -> Int { nursery.map { abs($0.x - cell.x) + abs($0.y - cell.y) } ?? 99 }
        func isApart(_ cell: Cell) -> Bool {
            !taken.contains(cell) && way(cell) >= 6 && stashes.allSatisfy { abs($0.cell.x - cell.x) + abs($0.cell.y - cell.y) > ($0.isFinns ? 12 : 4) }
        }
        var left = Keepsake.allCases.count - count
        for layer in Layer.allCases { for index in 0..<Self.jarsInLayer where left > 0 {
            // The ground just above the Seam belongs to its gate.
            let ledges = ledges(in: layer).filter { water($0.x, $0.y) == 0 && $0.y < Layer.rows * Layer.allCases.count - 8 }
            let near = ledges.filter { ledge in
                layer == .cedarRoots && index == 0 && isApart(ledge) && way(ledge) < 14
            }
            let free = near.isEmpty ? ledges.filter { isApart($0) } : near
            guard let cell = free.randomElement(using: &random) ?? pockets(in: layer).filter({ isApart($0) }).randomElement(using: &random) else { continue }
            self[cell.x, cell.y] = Tile(.air)
            self[cell.x, cell.y - 1] = Tile(.air)
            stashes.append(Stash(cell: cell, ores: (0..<3).map { _ in Self.pickOre(layer: layer, roll: random.unit()) }, isFinns: true))
            left -= 1
        } }
    }

    /// Where a hollow in the rock can hold a jar in a layer without a free ledge: whole rock all round, so that nothing flows or falls in.
    private func pockets(in layer: Layer) -> [Cell] {
        let rows = (layer.rawValue * Layer.rows + 6)..<((layer.rawValue + 1) * Layer.rows - 10)
        return rows.flatMap { y in (3..<(width - 3)).map { Cell($0, y) } }.filter { cell in
            !isInRoom(cell.x, cell.y, margin: 3) && !hidesFinn(cell) && (-2...1).allSatisfy { down in
                (-1...1).allSatisfy { side in
                    let material = self[cell.x + side, cell.y + down].material
                    return material.toughness != nil && ![.sand, .boulder, .seal].contains(material) && isSolid(cell.x + side, cell.y + down)
                }
            }
        }
    }
}

extension Game {
    var keepsakes: Int { Keepsake.allCases.count { progress.finds.contains(.keepsake($0)) } }

    /// When he has just been found, and for a saved game in which he was found before he had any.
    mutating func hideFinnsJars() {
        if progress.finds.contains(.finn) { world.hideFinnsJars(opened: keepsakes) }
    }

    mutating func takeKeepsake(_ events: inout [Event]) {
        guard let next = Keepsake.allCases.first(where: { !progress.finds.contains(.keepsake($0)) }) else { return }
        progress.finds.insert(.keepsake(next))
        events.append(.found(.keepsake(next)))
    }
}
