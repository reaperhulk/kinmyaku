import Foundation
@testable import GameCore
import Testing
@testable import Scenery

@Suite struct FlourishTests {
    private let sets: Set<SceneName> = [.villageFlourishes, .caveFlourishes]
    private let view = View(camera: SIMD2(20, -2), reach: SIMD2(7, 8))

    private func scenery(_ game: Game, _ sky: SkyState = SkyState()) throws -> Scenery {
        var scenery = Scenery(game.world, sheets: Dictionary(uniqueKeysWithValues: try SceneName.allCases.map { ($0, try sheet($0)) }))
        scenery.show(sky, atOnce: true)
        return scenery
    }
    private func mended(_ repairs: Set<Repair> = Set(Repair.allCases)) -> Game {
        var game = Game(world: World(seed: 7))
        game.progress.repairs = repairs
        return game
    }
    /// How many parts one flourish draws by itself.
    private func count(_ flourish: Flourish, _ scenery: Scenery, _ game: Game, _ view: View) -> Int {
        var scenery = scenery
        scenery.flourishes = [flourish]
        return scenery.picture(game, view, time: 9, blend: 1).batches.filter { $0.set == flourish.set }.reduce(0) { $0 + $1.range.count }
    }

    @Test func withoutThemNothingOfThemIsDrawnOrLoaded() throws {
        let game = mended()
        for sky in [SkyName.night, .dusk, .dawn] {
            var scenery = try scenery(game, SkyState(sky))
            scenery.flourishes = []
            scenery.showFireworks(at: 9)
            for row: Float in stride(from: -2, to: 300, by: 22) {
                let view = View(camera: SIMD2(20, row), reach: SIMD2(7, 8))
                #expect(scenery.picture(game, view, time: 9, blend: 1).batches.allSatisfy { !sets.contains($0.set) })
                #expect(scenery.sets(near: row).isDisjoint(with: sets))
            }
        }
    }

    @Test func eachIsLoadedWhereItIsDrawn() throws {
        let game = mended(), scenery = try scenery(game, SkyState(.night))
        for row in stride(from: Float(-8), to: 306, by: 6) {
            for reach in [SIMD2<Float>(4, 8.6), SIMD2(8.6, 4)] {
                let drawn = Set(scenery.picture(game, View(camera: SIMD2(20, row), reach: reach), time: 9, blend: 1).batches.map(\.set)).intersection(sets)
                #expect(drawn.isSubset(of: scenery.sets(near: row)), "row \(row)")
            }
        }
    }

    @Test func eachHasItsOwnHour() throws {
        let game = mended()
        func hours(_ flourish: Flourish) throws -> [SkyName] {
            try [SkyName.dawn, .day, .evening, .dusk, .night, .rain].filter { sky in
                var scenery = try scenery(game, SkyState(sky))
                scenery.showFireworks(at: 9)
                return count(flourish, scenery, game, view) > 0
            }
        }
        #expect(try hours(.lanternLight) == [.dusk, .night])
        #expect(try hours(.seaPath) == [.dawn, .evening, .dusk, .night])
        #expect(try hours(.redFuji) == [.dawn])
        #expect(try hours(.fireworks) == [.night])
    }

    @Test func lightAndGoldComeWithTheRepairs() throws {
        let broken = mended([]), lit = mended([.lanterns]), whole = mended(), night = try scenery(broken, SkyState(.night))
        #expect(count(.lanternLight, night, lit, view) > count(.lanternLight, night, broken, view))
        #expect(count(.fireworks, night, lit, view) == 0)
        // Over ten seconds some of the gold shines, and none of it does while all is broken.
        func gleams(_ game: Game) -> Int {
            stride(from: 0.0, to: 10, by: 0.5).reduce(0) { total, time in
                var night = night
                night.flourishes = [.goldGleam]
                return total + night.picture(game, view, time: time, blend: 1).batches.filter { $0.set == .villageFlourishes }.reduce(0) { $0 + $1.range.count }
            }
        }
        #expect(gleams(broken) == 0 && gleams(whole) > 0)
    }

    /// The light of the lamps belongs on the wall, so no piece of it lies over rock. And every place has some.
    @Test func lampsLightTheWallsAndNotTheRock() throws {
        let game = mended()
        var scenery = try scenery(game), found: Set<Layer> = []
        scenery.flourishes = [.wallLight]
        for row in stride(from: Float(8), to: 300, by: 8) {
            let picture = scenery.picture(game, View(camera: SIMD2(20, row), reach: SIMD2(20, 4)), time: 9, blend: 1)
            for batch in picture.batches where batch.set == .caveFlourishes {
                for spot in picture.instances[batch.range] {
                    #expect(!game.world.isSolid(Int(spot.origin.x), Int(spot.origin.y)) && spot.flags & PartInstance.onWall != 0)
                    found.insert(Layer.at(depth: Int(spot.origin.y)))
                }
            }
        }
        #expect(found == Set(Layer.allCases))
    }

    @Test func fireworksAreHeardOnceEachAndNeverFlicker() throws {
        let game = mended()
        var scenery = try scenery(game, SkyState(.night)), heard = 0, last = Fireworks(), sharpest: Float = 0
        for _ in 0..<(60 * 26) {
            scenery.update(game.world, player: SIMD2(12, 0), speed: 0, elapsed: 1 / 60, repairs: game.progress.repairs)
            heard += scenery.takeSkyCues().filter { $0.name.hasPrefix("firework") }.count
            let before = last.flash
            _ = last.update(1 / 60)
            sharpest = max(sharpest, abs(last.flash - before))
        }
        // Ten times 2.6 seconds, and every fourth is a pause.
        #expect((6...8).contains(heard))
        #expect(sharpest < 0.02)
        #expect(Fireworks.files.isSubset(of: SceneSounds.files))
    }
}
