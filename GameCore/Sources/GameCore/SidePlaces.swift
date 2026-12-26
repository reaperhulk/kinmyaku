import Foundation

/// Places beside the mountain, each behind a doorway in the street. They are drawn by hand like the rooms, from files in `Places/`.
///
/// They lie in the same grid of tiles, far below the Seam and with solid rock around them, so that everything that works in the
/// mountain works there too. The raw values are the names of the files. They are in every save, so they stay as they are.
public enum SidePlace: String, Codable, Sendable, ByCase {
    case lanternPath = "lantern_path", hotSpring = "hot_spring", climbingKiln = "climbing_kiln", tideCave = "tide_cave", walledGarden = "walled_garden"
    /// Behind the last door in the Seam. See FinnsDoors.swift.
    case finnsDoors = "finns_doors"
    case bellHall = "bell_hall"
    /// Under the open sky. See Winds.swift.
    case windyPeak = "windy_peak"

    /// Raise this whenever a place is changed or added. A save with older ones gets the new ones when it loads.
    static let newestPlan = 8
    /// Solid rows below the Seam and between two places, and the most rows that a place can have. Together they
    /// are a multiple of 12, so that the openings in the walls meet the distant views behind them.
    static let gap = 16, mostRows = 32

    /// Kept, because rows are looked up for every tile, and `allCases` makes a new list each time.
    private static let all = allCases
    private var index: Int { Self.all.firstIndex(of: self)! }

    /// The first of its rows.
    public var top: Int { World.mountainHeight + Self.gap + index * (Self.mostRows + Self.gap) }
    public var rows: Range<Int> { top..<(top + Self.mostRows) }

    /// The place that a row belongs to, or nil in the mountain and between places.
    public static func at(row: Int) -> SidePlace? {
        let below = row - World.mountainHeight - gap
        guard below >= 0, below % (mostRows + gap) < mostRows, below / (mostRows + gap) < all.count else { return nil }
        return all[below / (mostRows + gap)]
    }

    /// The same for its rock as well, halfway to its neighbours.
    public static func around(row: Int) -> SidePlace? {
        let below = row - World.mountainHeight - gap / 2
        guard below >= 0 else { return nil }
        return all[min(below / (mostRows + gap), all.count - 1)]
    }

    /// Daylight, wind and no walls.
    public var isInOpenAir: Bool { self == .windyPeak }

    public var title: String {
        switch self {
        case .lanternPath: "The Lantern Path"
        case .hotSpring: "The Old Spring"
        case .climbingKiln: "The Climbing Kiln"
        case .tideCave: "The Tide Cave"
        case .walledGarden: "The Walled Garden"
        case .finnsDoors: "Finn's Door"
        case .bellHall: "The Bell Hall"
        case .windyPeak: "The Windy Peak"
        }
    }

    /// The layer whose rock and caves it looks like.
    public var look: Layer { room.home }

    /// Who has to be back in the village for its doorway to be open.
    public var opener: Repair {
        switch self {
        case .lanternPath: .lanterns
        case .hotSpring: .bathhouse
        case .climbingKiln: .pottery
        case .tideCave: .boathouse
        case .walledGarden: .herbGarden
        case .finnsDoors: .shrine
        case .bellHall: .pagoda
        case .windyPeak: .windmill
        }
    }

    /// All but one have their doorway in the street. Finn's is in the hall of the great bowl.
    public var isInStreet: Bool { self != .finnsDoors }
    /// Where she comes out.
    public var home: Vec2 { isInStreet ? Vec2(door, 0) : Vec2(door, Double(LiftStop.seam.floor)) }

    /// Where its doorway stands in the street, or in the hall.
    public var door: Double {
        switch self {
        case .lanternPath: 20.4
        case .hotSpring: 47.75
        case .climbingKiln: 41.2
        case .tideCave: -37.4
        case .walledGarden: 50.2
        case .finnsDoors: 37
        case .bellHall: 76.6
        case .windyPeak: -33.45
        }
    }

    public var room: Room { Self.drawings[self]! }

    private static let drawings: [SidePlace: Room] = Dictionary(uniqueKeysWithValues: allCases.map { place in
        guard let url = Bundle.module.url(forResource: "Places/\(place.rawValue)", withExtension: "json"), let data = try? Data(contentsOf: url),
              let room = try? JSONDecoder().decode(Room.self, from: data) else { fatalError("\(place.rawValue) cannot be read") }
        return (place, room)
    })

    /// Its top left corner. It stands in the middle of the grid.
    public var corner: Cell { Cell((40 - room.width) / 2, top) }
    /// Every tile with the given characters, in the world.
    func cells(_ marks: Set<Character>) -> [Cell] { room.cells(marks).map { Cell(corner.x + $0.x, corner.y + $0.y) } }
    /// Where she comes in, which is the lowest where the way goes up, and then every other way out.
    public var doorways: [Cell] { Self.doorways[self]! }
    /// The stone lanterns, from the top row down.
    public var lanterns: [Cell] { Self.lanterns[self]! }

    /// The tiles that are shut until every lantern burns.
    public var gates: [Cell] { Self.gates[self]! }

    private static let gates = Dictionary(uniqueKeysWithValues: allCases.map { ($0, $0.cells(["B"])) })
    private static let doorways = Dictionary(uniqueKeysWithValues: allCases.map { ($0, $0 == .climbingKiln || $0 == .windyPeak ? $0.cells(["D"]).reversed() : $0.cells(["D"])) })
    private static let lanterns = Dictionary(uniqueKeysWithValues: allCases.map { ($0, $0.cells(["L"])) })
}

extension World {
    /// Rows of the mountain with the Seam, which is all that there was before there were other places.
    public static let mountainHeight = Layer.rows * Layer.allCases.count + seamHeight
    /// All rows with the places beside the mountain.
    public static let fullHeight = SidePlace.allCases.last!.rows.upperBound + SidePlace.gap

    /// True for the hall at the bottom of the mountain and the rock under it.
    public static func isSeam(row: Int) -> Bool { (Layer.rows * Layer.allCases.count..<mountainHeight + SidePlace.gap / 2).contains(row) }

    /// Builds every place in the rock below the mountain.
    mutating func layPlaces() {
        for place in SidePlace.allCases { build(place.room, at: place.corner) }
    }
}

/// A way between the street and a place.
public enum Doorway: Hashable, Sendable {
    case into(SidePlace), home(from: SidePlace)
}

extension Game {
    /// The place she is in, if she is not in the village or the mountain.
    public var sidePlace: SidePlace? { SidePlace.at(row: Int(player.position.y)) }

    /// How deep she is, in tiles below the village or below the doorway of a place.
    public var depth: Int {
        let row = Int(player.position.y)
        return max(0, sidePlace.map { row - $0.doorways[0].y - 1 } ?? row)
    }

    public func isOpen(_ place: SidePlace) -> Bool {
        place.isInStreet ? world.hasStreet && progress.repairs.contains(place.opener) : isFinnsWayOpen
    }

    /// The doorway she is standing at, if any.
    public var doorway: Doorway? {
        guard player.grounded || isAtSurface else { return nil }
        let p = player.position
        if isAtSurface { return SidePlace.allCases.first { $0.isInStreet && isOpen($0) && abs($0.door - p.x) < 0.8 }.map(Doorway.into) }
        if isFinnsWayOpen, isNearFinnsWay(0.8) { return .into(.finnsDoors) }
        guard let place = sidePlace else { return nil }
        return place.doorways.contains { abs(Double($0.x) + 0.5 - p.x) < 0.9 && abs(Double($0.y + 1) - p.y) < 0.1 } ? .home(from: place) : nil
    }

    /// Goes through the doorway she is standing at.
    @discardableResult
    public mutating func enter() -> Bool {
        switch doorway {
        case .into(let place): stand(in: place)
        case .home(let place): stand(at: place.home)
        case nil: return false
        }
        return true
    }

    /// For a loaded game, whose places may just have been built again.
    mutating func settlePlaces() {
        openGates()
        settleSprings()
        hideFinnsJars()
        openHatches()
        openFloors()
        let p = player.position, isBelow = p.y > Double(World.mountainHeight), column = Int(p.x.rounded(.down))
        // Whoever stood where there is rock now is back at the entrance.
        guard isBelow, sidePlace == nil || world.isSolid(column, Int(p.y - 0.1)) || world.isSolid(column, Int(p.y - Player.height + 0.1)) else { return }
        if let place = SidePlace.at(row: Int(p.y)) { stand(in: place) } else { stand(at: villageSpot) }
    }

    /// Puts her at the entrance of a place, as if she had just come through its doorway.
    mutating func stand(in place: SidePlace) {
        let cell = place.doorways[0]
        stand(at: Vec2(Double(cell.x) + 0.5, Double(cell.y + 1)))
    }

    private mutating func stand(at feet: Vec2) {
        player.position = feet
        player.velocity = .zero
        player.grounded = true
        player.wall = 0
        player.line = nil
        player.breath = Feel.breath
    }
}
