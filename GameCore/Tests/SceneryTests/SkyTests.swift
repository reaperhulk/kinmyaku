import Foundation
@testable import GameCore
import Testing
@testable import Scenery

@Suite struct SkyTests {
    private let world = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../Assets/World").standardizedFileURL
    private func skies() throws -> Skies { try JSONDecoder().decode(Skies.self, from: Data(contentsOf: world.appending(path: "skies.json"))) }
    private func scenery(_ game: Game) throws -> Scenery {
        Scenery(game.world, sheets: Dictionary(uniqueKeysWithValues: try SceneName.allCases.map { ($0, try sheet($0)) }), skies: try skies())
    }
    private let view = View(camera: SIMD2(20, -2), reach: SIMD2(5, 8))

    @Test func everySkyHasItsInks() throws {
        let skies = try skies(), weather = try sheet(.weather)
        #expect(Set(skies.inks.keys) == Set(SkyName.allCases) && Set(skies.falling.keys) == [.rain, .snow, .blossom, .autumn])
        #expect(skies.inks[.evening] == .evening)
        for inks in skies.inks.values {
            #expect(inks.values.count == 11)
            #expect(zip(inks.values, inks.values.dropFirst()).prefix(7).allSatisfy { $0.w <= $1.w } && inks.values[0].w == 0 && inks.values[7].w == 1)
        }
        for falling in skies.falling.values { #expect(falling.parts.allSatisfy { weather.parts[$0] != nil }) }
    }

    @Test(arguments: SkyName.allCases) func everySkyIsLoadedAndDrawn(name: SkyName) throws {
        let game = Game(world: World(seed: 7))
        var scenery = try scenery(game)
        #expect(SkyState(name).name == name)
        scenery.show(SkyState(name), atOnce: true)
        #expect(scenery.skyName == name)
        let picture = scenery.picture(game, view, time: 9, blend: 1), sets = Set(picture.batches.map(\.set))
        #expect(sets.isSubset(of: scenery.sets(near: 0)))
        #expect(picture.sky == (try skies()).inks[name])
        #expect(sets.contains(.weather) == (name != .evening) && sets.contains(.villageSnow) == (name == .snow))
        // Down in the mountain there is no weather, and its pictures need not be there.
        #expect(!scenery.sets(near: 60).contains(.weather) && !scenery.sets(near: 60).contains(.villageSnow))
    }

    @Test func theSkyChangesSlowly() throws {
        let game = Game(world: World(seed: 7))
        var scenery = try scenery(game)
        let evening = scenery.picture(game, view, time: 9, blend: 1).sky
        scenery.show(SkyState(.snow))
        #expect(scenery.sets(near: 0).contains(.villageSnow))
        #expect(scenery.picture(game, view, time: 9, blend: 1).sky == evening)
        var last = evening
        for step in 1...600 {
            scenery.update(game.world, player: SIMD2(20, 0), speed: 0, elapsed: 0.05)
            let sky = scenery.picture(game, view, time: 9, blend: 1).sky
            #expect(zip(sky.values, last.values).allSatisfy { a, b in ((a - b) * (a - b)).sum() < 0.0001 }, "a jump at \(step)")
            last = sky
        }
        #expect(last == (try skies()).inks[.snow])
        scenery.show(SkyState(.evening), atOnce: true)
        #expect(!scenery.sets(near: 0).contains(.villageSnow))
    }

    @Test func snowAndPuddlesDoNotHangOverHoles() throws {
        var game = Game(world: World(seed: 7))
        func covers(_ game: Game, _ name: SkyName) throws -> [PartInstance] {
            var scenery = try scenery(game)
            scenery.show(SkyState(name), atOnce: true)
            let picture = scenery.picture(game, View(camera: SIMD2(20, 0), reach: SIMD2(22, 4)), time: 9, blend: 1)
            return picture.batches.filter { !$0.inFront && $0.set == (name == .snow ? .villageSnow : .weather) }
                .flatMap { picture.instances[$0.range] }.filter { $0.origin.y > 0.05 && $0.origin.y < 0.2 }
        }
        let before = try (covers(game, .snow), covers(game, .rain))
        #expect(before.0.count > 20 && before.1.count > 10)
        for x in 8..<16 { game.world[x, 0] = Tile(.air) }
        for (name, count) in [(SkyName.snow, before.0.count), (.rain, before.1.count)] {
            let left = try covers(game, name)
            #expect(left.count < count)
            let sheet = try sheet(name == .snow ? .villageSnow : .weather)
            for part in left {
                // The middle of what is drawn, because each tile of the snow is one piece of a long strip.
                let pieces = sheet.pieces(of: part).map(\.corner)
                let middle = (pieces.map(\.x).min()! + pieces.map { $0.x + $0.z }.max()!) / 2
                #expect(!(8..<15.9).contains(part.origin.x + part.axes.x * (part.box.x + part.box.z * middle)), "\(name) at \(part.origin)")
            }
        }
    }

    @Test func theClockChoosesTheSky() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        func state(_ month: Int, _ day: Int, _ hour: Int, year: Int = 2027) -> SkyState {
            SkyState(at: calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!, calendar)
        }
        #expect(state(7, 1, 0).hour == .night && state(7, 1, 12).hour == .day && state(7, 1, 5).hour == .dawn)
        // It is dark earlier in winter.
        #expect(state(12, 20, 18).hour == .night && state(6, 20, 18).hour == .evening)
        #expect(state(12, 25, 9).weather == .snow && state(4, 5, 12).trees == .cherry && state(11, 10, 12).trees == .maple)
        var seen: Set<SkyName> = []
        for day in 1...28 { for month in 1...12 { for hour in 0..<24 {
            let state = state(month, day, hour)
            seen.insert(state.name)
            if state.weather == .snow { #expect([12, 1, 2].contains(month) && state.trees == .pine) }
        } } }
        #expect(seen == Set(SkyName.allCases))
    }
}
