/// Finn is there from the start, behind a wall at the side of the first layer. Nobody says so, and nothing points at him.
/// All there is of him is a small "Obey!" from somewhere she cannot see. The story is whole without him.
extension World {
    /// The rows of the mountain around his room, as wide as a room and as high as a toddler can throw.
    private static let voiceFloor = 24, voiceWidth = 7, voiceHeight = 4

    /// The side of the mountain where his room will do the least harm: over nothing that is hidden, and in rock that is still whole.
    func quietSpot() -> Cell {
        let taken = Set(hidden.map(\.cell) + stashes.map(\.cell) + vents.map(\.cell))
        func harm(_ left: Int) -> Int {
            (Self.voiceFloor - Self.voiceHeight...Self.voiceFloor + 1).reduce(0) { sum, y in
                (left - 1...left + Self.voiceWidth).reduce(sum) { $0 + (taken.contains(Cell($1, y)) ? 100 : isSolid($1, y) ? 0 : 1) }
            }
        }
        let sides = seed % 2 == 0 ? [3, width - 10] : [width - 10, 3]
        return Cell(sides.min { harm($0) < harm($1) }! + Self.voiceWidth / 2, Self.voiceFloor)
    }

    /// True for the rock that hides him.
    func hidesFinn(_ cell: Cell) -> Bool {
        guard let voice else { return false }
        return abs(cell.x - voice.x) <= Self.voiceWidth / 2 && (voice.y - Self.voiceHeight + 1...voice.y).contains(cell.y)
    }

    /// The wall falls, and there he is. Nothing can flow or fall in.
    mutating func openNursery() {
        guard let cell = voice else { return }
        voice = nil
        let left = cell.x - Self.voiceWidth / 2, columns = left..<(left + Self.voiceWidth), top = cell.y - Self.voiceHeight
        for y in (top + 1)...cell.y { for x in columns { clear(x, y) } }
        for x in columns { self[x, cell.y + 1] = Tile(.clay) }
        for y in top...cell.y + 1 { for x in (left - 1)...(left + Self.voiceWidth) {
            if [.sand, .boulder].contains(self[x, y].material) || water(x, y) > 0 { clear(x, y); self[x, y] = Tile(.clay) }
        } }
        nursery = cell
        hidden.append(HiddenFind(find: .finn, cell: cell))
    }

    private mutating func clear(_ x: Int, _ y: Int) {
        self[x, y] = Tile(.air)
        if waterLevels.indices.contains(y * width + x) { waterLevels[y * width + x] = 0 }
    }
}

extension Game {
    /// The wall gives way as soon as she breaks into it, or walks in through a cave.
    mutating func listenAtTheWall(_ events: inout [Event]) {
        guard let voice = world.voice, abs(player.position.y - Double(voice.y)) < 9 else { return }
        let feet = player.position, body = Cell(Int(feet.x.rounded(.down)), Int((feet.y - Player.height / 2).rounded(.down)))
        // Rock that is too hard for her gives way just the same: she did what she was told.
        let isBroken = events.contains {
            switch $0 {
            case .broke(let cell, _), .tooHard(let cell): world.hidesFinn(cell)
            default: false
            }
        }
        guard isBroken || world.hidesFinn(body) else { return }
        world.openNursery()
        // Whoever came up through his floor stands on it now.
        let floor = Double(voice.y + 1)
        if abs(feet.x - Double(voice.x) - 0.5) < 3.5 + Player.halfWidth, feet.y > floor, feet.y - Player.height < floor + 1 {
            player.position = Vec2(min(max(feet.x, Double(voice.x) - 3 + Player.halfWidth), Double(voice.x) + 4 - Player.halfWidth), floor)
            player.velocity = .zero
            player.line = nil
        }
        events.append(.nurseryOpened)
    }
}

/// When the small voice is heard, and from where. It belongs to the screen and is never saved.
public struct Voice: Sendable {
    public struct Call: Sendable, Equatable {
        /// The middle of what is calling, in tiles.
        public let place: Vec2
        /// 0 for far away, to 1 for right behind the wall.
        public let nearness: Double
    }

    /// How far it carries, to the side and up or down. Whoever digs down through the first layer passes it.
    static let reach = Vec2(34, 15)
    private var wait = 2.5

    public init() {}

    /// Call once for each drawn frame while she can listen. It never calls into another moment.
    public mutating func update(_ elapsed: Double, _ game: Game) -> Call? {
        let feet = game.player.position
        guard let voice = game.world.voice, feet.y > 3, game.sidePlace == nil else { return nil }
        let place = Vec2(Double(voice.x) + 0.5, Double(voice.y) - 0.5)
        let away = Vec2((place.x - feet.x) / Self.reach.x, (place.y - feet.y) / Self.reach.y)
        let share = (away.x * away.x + away.y * away.y).squareRoot()
        guard share < 1 else { return nil }
        let nearness = max(0, 1 - max(0, abs(place.x - feet.x) + abs(place.y - feet.y) - 3) / 24)
        // Coming closer is answered at once, and staying away is left in peace.
        wait = min(wait - elapsed, 26 - 20 * nearness)
        guard wait <= 0 else { return nil }
        wait = 26 - 20 * nearness
        return Call(place: place, nearness: nearness)
    }
}
