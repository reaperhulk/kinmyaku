/// An old spring that she lets run again: clay holds its water back in one basin after another, and below them all is a bath.
/// It cannot go wrong. The water always finds its way down, in whatever order she opens the basins, and the spring fills up the rest.
extension SidePlace {
    /// The clay that holds the water back, from the top down.
    public var plugs: [Cell] { Self.plugs[self]! }
    /// The tiles of the bath, row by row.
    public var bath: [Cell] { Self.baths[self]! }
    /// Where the water comes out of the rock.
    public var source: Cell? { Self.sources[self]! }

    private static let plugs = Dictionary(uniqueKeysWithValues: allCases.map { ($0, $0.cells(["k"])) })
    private static let baths = Dictionary(uniqueKeysWithValues: allCases.map { ($0, $0.cells(["T"])) })
    private static let sources = Dictionary(uniqueKeysWithValues: allCases.map { ($0, $0.cells(["W"]).first) })
}

extension Game {
    /// Plugs that are open, and the last step is the water itself, which takes a moment to arrive.
    func springProgress(in place: SidePlace) -> (done: Int, of: Int) {
        let all = place.plugs.count
        return (promises.springs.contains(place) ? all : min(openPlugs(in: place), all - 1), all)
    }

    public func openPlugs(in place: SidePlace) -> Int { place.plugs.count { !world.isSolid($0.x, $0.y) } }

    /// Runs only while somebody is there to see it.
    mutating func runSpring(_ events: inout [Event]) {
        guard let place = sidePlace, let source = place.source else { return }
        let bath = place.bath, brim = bath[0].y
        if !promises.springs.contains(place) {
            let level = bath.reduce(0) { $0 + min(world.water($1.x, $1.y), World.fullWater) }
            if level * 10 >= bath.count * World.fullWater * 9 {
                promises.springs.insert(place)
                events.append(.springReturned(place))
            }
        }
        guard (time / World.flowInterval).rounded(.down) != ((time - Game.step) / World.flowInterval).rounded(.down) else { return }
        // No more than the channels can carry, so that nothing backs up.
        if openPlugs(in: place) == place.plugs.count, world.water(source.x, source.y + 1) == 0, world.water(source.x, source.y + 2) < World.fullWater / 2 {
            world.setWater(source.x, source.y, world.water(source.x, source.y) + 2)
            world.restless.insert(source)
        }
        // What the bath cannot hold runs off between the stones.
        for cell in bath where cell.y == brim && world.water(cell.x, brim) >= World.fullWater && world.water(cell.x, brim - 1) > 0 {
            world.setWater(cell.x, brim - 1, world.water(cell.x, brim - 1) - 1)
        }
    }

    /// For a loaded game, whose places may just have been built again.
    mutating func settleSprings() {
        for place in promises.springs {
            for cell in place.plugs { world[cell.x, cell.y] = Tile(.air); world.disturb(cell) }
            for cell in place.bath { world.setWater(cell.x, cell.y, World.fullWater) }
        }
    }
}
