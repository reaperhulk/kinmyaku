@testable import GameCore
import Testing
@testable import Scenery

struct GroundMapTests {
    @Test func everySolidTileHasAMaterial() {
        let world = World(seed: 7)
        let map = GroundMap(world, cuts: FreshCuts(), at: 0, rows: 0...world.height)
        #expect(map.texels.count == world.width * (world.height + 1))
        for y in 0..<world.height { for x in 0..<world.width {
            let texel = map.texels[y * world.width + x], material = world[x, y].material
            // The sides and the roof of the peak look like sky.
            if material == .bedrock, SidePlace.around(row: y)?.isInOpenAir == true { continue }
            #expect((texel.x == 0) == (material == .air || material == .boulder))
            #expect(Int(texel.x) <= GroundMaterial.names.count && Int(texel.y) < GroundMaterial.names.count)
        } }
    }

    @Test func theRowsOnScreenMatchTheWholeMountain() {
        let world = World(seed: 7), width = world.width
        let all = GroundMap(world, cuts: FreshCuts(), at: 0, rows: 0...world.height)
        for rows in [-9...9, 100...117, world.height - 5...world.height + 12] {
            let part = GroundMap(world, cuts: FreshCuts(), at: 0, rows: rows)
            #expect(part.texels.count == all.texels.count)
            let seen = max(0, rows.lowerBound - 4) * width ..< min(world.height, rows.upperBound + 5) * width
            #expect(part.texels[seen] == all.texels[seen])
        }
        #expect(GroundMap(world, cuts: FreshCuts(), at: 0, rows: -40 ... -20).texels.allSatisfy { $0 == .zero })
    }

    /// The map reads the mountain's memory in one go. Tile by tile it has to come out the same.
    @Test func theMapShowsWaterWearAndFreshCuts() throws {
        var world = World(seed: 7), cuts = FreshCuts()
        let solid = try #require((20..<40).lazy.flatMap { y in (1..<39).lazy.map { Cell($0, y) } }.first { world[$0.x, $0.y].material == .soil })
        world[solid.x, solid.y].damage = 1
        let air = try #require((20..<40).lazy.flatMap { y in (1..<39).lazy.map { Cell($0, y) } }.first { world[$0.x, $0.y].material == .air })
        world.setWater(air.x, air.y, 8)
        cuts.add(air, at: 5)
        cuts.add(solid, at: 5)
        cuts.add(Cell(3, 300), at: 5)
        let map = GroundMap(world, cuts: cuts, at: 5.2, rows: 26...34)
        #expect(map.hasWater)
        for y in 20...40 { for x in 0..<world.width {
            let tile = world[x, y], open = tile.material == .air || tile.material == .boulder
            #expect(map.texels[y * world.width + x] == SIMD4(
                open ? 0 : GroundMap.ground(tile.material, x, y) + 1, GroundMap.wall(x, y),
                open ? UInt8(world.water(x, y) * 255 / World.fullWater) : UInt8(tile.damage / (tile.material.toughness ?? 1) * 255),
                open ? cuts.freshness(of: Cell(x, y), at: 5.2) : 0), "\(x), \(y)")
        } }
        #expect(map.texels[300 * world.width + 3] == .zero)
    }

    @Test func aCutIsFreshOnlyForAMoment() {
        var cuts = FreshCuts()
        cuts.add(Cell(3, 4), at: 10)
        #expect(cuts.freshness(of: Cell(3, 4), at: 10) == 255)
        #expect(cuts.freshness(of: Cell(3, 4), at: 11) == 0)
        #expect(cuts.freshness(of: Cell(4, 4), at: 10) == 0)
    }
}

struct LampsTests {
    @Test func theLanternComesFirstAndTheRestAreNear() {
        let game = Game(world: World(seed: 7)), spot = SIMD2<Float>(20, -0.5)
        let glows = (0..<30).map { Scenery.Glow(place: SIMD2(Float($0), -1), radius: 3, strength: 0.5) }
        let lamps = Lamps.list(for: game, feet: SIMD2(20, 0), lantern: spot, brightness: 0.9, time: 3, reach: SIMD2(8, 8), glows: glows)
        #expect(lamps.count == Lamps.most)
        #expect(lamps[0].position == spot && lamps[0].strength == 0.9)
        #expect(lamps.dropFirst().allSatisfy { abs($0.position.x - 20) < 9 })
    }

    /// Rock over the lantern would put out the light in the whole cave.
    @Test func theLightStaysOutOfTheRock() {
        var game = Game(world: World(seed: 7))
        var checked = 0
        for y in 3..<game.world.height - 1 { for x in 2..<game.world.width - 2 where !game.world.isSolid(x, y) && game.world.isSolid(x, y + 1) {
            for facing in [-1, 1] where game.world.isSolid(x + facing, y) {
                // Pressed against the wall, with the lantern swinging into it.
                let wall = Double(facing > 0 ? x + 1 : x)
                game.player.position = Vec2(wall - Double(facing) * Player.halfWidth, Double(y + 1))
                let swing = SIMD2(Float(game.player.position.x) + Float(facing) * 0.5, Float(y + 1) - 0.4)
                let light = Lamps.list(for: game, feet: SIMD2(Float(game.player.position.x), Float(y + 1)), lantern: swing, brightness: 1, time: 0, reach: SIMD2(4, 8))[0].position
                #expect(abs(Float(wall) - light.x) >= Lamps.clearance - 0.001)
                #expect(Float(y + 1) - light.y >= Lamps.clearance - 0.001)
                checked += 1
            }
        } }
        #expect(checked > 100)
    }

    /// The map looks its numbers up in a table. They have to be the ones that the rules give.
    @Test func theMapFollowsTheRules() {
        let world = World(seed: 5), map = GroundMap(world, cuts: FreshCuts(), at: 0, rows: 0...world.height)
        for y in 0..<world.height {
            for x in 0..<world.width {
                let material = world[x, y].material, texel = map.texels[y * map.width + x]
                let isOpen = material == .air || material == .boulder
                if material == .bedrock, SidePlace.around(row: y)?.isInOpenAir == true, texel.x == 0 { continue }
                #expect(texel.x == (isOpen ? 0 : GroundMap.ground(material, x, y) + 1) && texel.y == GroundMap.wall(x, y))
            }
        }
    }

    /// The app keeps this many pictures of the ground (`Grounds.slots`), and a place with more could not be drawn.
    private static let slots = 24

    @Test(arguments: 1...12) func fewGroundsAreNeededInOnePlace(_ seed: Int) {
        let world = World(seed: UInt64(seed))
        for row in stride(from: 0, through: world.height, by: 4) {
            let near = GroundMap.grounds(world, near: Float(row))
            #expect(near.count <= Self.slots, "\(near.count) near row \(row)")
            // As far as the tallest screen shows, and four rows on, because the app looks only now and then.
            for step in [-4, 0, 4] {
                let map = GroundMap(world, cuts: FreshCuts(), at: 0, rows: row + step - 9 ... row + step + 9)
                #expect(map.grounds.numbers.allSatisfy(near.contains), "row \(row + step)")
            }
        }
    }

    @Test func theMapNamesAllItsGrounds() {
        let world = World(seed: 3), map = GroundMap(world, cuts: FreshCuts(), at: 0, rows: 50...70)
        for texel in map.texels {
            #expect(texel.x == 0 || map.grounds.contains(Int(texel.x) - 1))
            #expect(map.grounds.contains(Int(texel.y)))
        }
        #expect(GroundMaterial.names.count <= 64)
    }
}
