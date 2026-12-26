/// The last door in the mountain. In the hall of the great bowl, where the gold comes down to the floor, there is a wall that nobody else
/// would look at twice. It opens when Finn says so, and so do the doors behind it. Each is smaller than the one before, and behind
/// the smallest is something that he has for her.
///
/// Nobody mentions it, before or after, and nothing in the game needs it.
extension SidePlace {
    /// The doors that open when Finn says so, from the entrance on, and the tiles that each one shuts.
    public var finnsDoors: [[Cell]] { Self.wordDoors[self]! }
    /// Where the pebble lies.
    public var gift: Cell? { Self.gifts[self]! }

    private static let wordDoors = Dictionary(uniqueKeysWithValues: allCases.map { place in (place, "XYZ".map { place.cells([$0]) }.filter { !$0.isEmpty }) })
    private static let gifts = Dictionary(uniqueKeysWithValues: allCases.map { ($0, $0 == .finnsDoors ? $0.cells(["*"]).first : nil) })
}

/// The door he is talking to and since when. It is over in a moment, so it is never saved.
public struct FinnsWord: Codable, Sendable, Equatable {
    public internal(set) var door: Cell?
    var since = 0.0
}

extension KeyedDecodingContainer {
    func decode(_: FinnsWord.Type, forKey key: Key) throws -> FinnsWord { FinnsWord() }
}
extension KeyedEncodingContainer {
    mutating func encode(_: FinnsWord, forKey key: Key) throws {}
}

extension Game {
    /// How long a door thinks about it, in seconds, how long it takes to open after that, and how near she has to bring him, in tiles.
    static let thinking = 0.9, rolling = 0.5, earshot = 2.8

    /// What stands for the hall's door among the things that have been opened.
    public static var finnsWay: Cell { Cell(Int(SidePlace.finnsDoors.home.x), LiftStop.seam.floor - 1) }
    public var isFinnsWayOpen: Bool { world.opened.contains(Self.finnsWay) }

    func isNearFinnsWay(_ reach: Double) -> Bool {
        let p = player.position, home = SidePlace.finnsDoors.home
        return abs(p.x - home.x) < reach && abs(p.y - home.y) < 1
    }

    /// The hall's door as long as it is shut and he is anywhere in the hall. He has noticed it.
    var unopenedWay: Cell? {
        progress.finds.contains(.finn) && !isFinnsWayOpen && world.hasStreet && World.isSeam(row: Int(player.position.y - 0.5)) ? Self.finnsWay : nil
    }

    /// How far a door has opened, from 0 to 1.
    public func opening(of door: Cell) -> Double {
        guard finnsWord.door == door else { return 0 }
        return min(max(0, (time - finnsWord.since - Self.thinking) / Self.rolling), 1)
    }

    mutating func listenToFinn(_ events: inout [Event]) {
        guard progress.finds.contains(.finn) else { return }
        let p = player.position
        if let gift = sidePlace?.gift, !progress.finds.contains(.pebble), abs(p.x - Double(gift.x) - 0.5) < 0.6, abs(p.y - Double(gift.y) - 1) < 0.6 {
            progress.finds.insert(.pebble)
            events.append(.found(.pebble))
        }
        let shut = sidePlace?.finnsDoors.first { world.isSolid($0[0].x, $0[0].y) }
        let isNear = shut.map { abs(p.x - Double($0[0].x) - 0.5) < Self.earshot } ?? (unopenedWay != nil && isNearFinnsWay(Self.earshot))
        guard isNear, let door = shut?.last ?? unopenedWay else { finnsWord = FinnsWord(); return }
        if finnsWord.door != door { finnsWord = FinnsWord(door: door, since: time) }
        guard opening(of: door) >= 1 else { return }
        if let shut { for cell in shut { world[cell.x, cell.y] = Tile(.air) } } else { world.opened.append(door) }
        finnsWord = FinnsWord()
        events.append(.obeyed(door))
    }
}
