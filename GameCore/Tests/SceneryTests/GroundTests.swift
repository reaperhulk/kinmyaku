import GameCore
import Testing
@testable import Scenery

struct GroundMapTests {
    @Test func everySolidTileHasAMaterial() {
        let world = World(seed: 7)
        let map = GroundMap(world, cuts: FreshCuts(), at: 0, rows: 0...world.height)
        #expect(map.texels.count == world.width * world.height)
        for y in 0..<world.height { for x in 0..<world.width {
            let texel = map.texels[y * world.width + x], material = world[x, y].material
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

    @Test func aCutIsFreshOnlyForAMoment() {
        var cuts = FreshCuts()
        cuts.add(Cell(3, 4), at: 10)
        #expect(cuts.freshness(of: Cell(3, 4), at: 10) == 255)
        #expect(cuts.freshness(of: Cell(3, 4), at: 11) == 0)
        #expect(cuts.freshness(of: Cell(4, 4), at: 10) == 0)
    }
}

struct LampsTests {
    @Test func theLanternLagsThenCatchesUp() {
        let game = Game(world: World(seed: 7))
        var lamps = Lamps()
        func place(_ feet: SIMD2<Float>) -> Float {
            lamps.list(for: game, feet: feet, time: 0, reach: SIMD2(4, 8))[0].position.x
        }
        lamps.update(feet: SIMD2(20, 0), facing: 1, elapsed: 1 / 120, in: game.world)
        let start = place(SIMD2(20, 0))
        lamps.update(feet: SIMD2(20, 0), facing: -1, elapsed: 1 / 120, in: game.world)
        #expect(abs(place(SIMD2(20, 0)) - start) < 0.1)
        for _ in 0..<240 { lamps.update(feet: SIMD2(20, 0), facing: -1, elapsed: 1 / 120, in: game.world) }
        #expect(abs(start - place(SIMD2(20, 0)) - 0.64) < 0.02)
    }
    /// Rock over the lantern would put out the light in the whole cave.
    @Test func theLanternStaysOutOfTheRock() {
        let world = World(seed: 7)
        var checked = 0
        for y in 3..<world.height - 1 { for x in 2..<world.width - 2 where !world.isSolid(x, y) && world.isSolid(x, y + 1) {
            for facing in [-1, 1] where world.isSolid(x + facing, y) {
                // Running, then pressed against the wall.
                let wall = Float(facing > 0 ? x + 1 : x)
                let stop = wall - Float(facing) * Float(Player.halfWidth)
                var lamps = Lamps()
                for step in 0..<60 {
                    let feet = SIMD2(stop - Float(facing) * max(0, 0.15 - Float(step) * 0.05), Float(y + 1))
                    lamps.update(feet: feet, facing: Float(facing), elapsed: 1 / 120, in: world)
                    #expect(abs(wall - lamps.carried!.x) >= Lamps.clearance - 0.001)
                }
                checked += 1
            }
        } }
        #expect(checked > 100)
    }
}
