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

    /// The ending's night: the same as one sheet of ink behind the far things and another in front of them.
    @Test func darkOverTheSkyIsLikeTwoSheets() {
        let ink = SIMD3<Float>(0.1, 0.2, 0.4), sky = SkyInks.evening.covered(ink, sky: 0.6, far: 0.3)
        for (old, new) in zip(SkyInks.evening.values, sky.values).prefix(8) {
            let old3 = SIMD3(old.x, old.y, old.z), behind = old3 + (ink - old3) * 0.6, both = behind + (ink - behind) * 0.3
            #expect(abs(new.x - both.x) + abs(new.y - both.y) + abs(new.z - both.z) < 0.0001 && new.w == old.w)
        }
        #expect(sky.values[8] == SkyInks.evening.values[8] && sky.values[10] == SIMD4(ink, 0.3))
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

    /// Lets the sky live for some seconds, and returns the kinds of moments, their sounds and the brightest flash.
    private func live(_ scenery: inout Scenery, _ world: World, seconds: Float, y: Float = 0) -> (kinds: [SkyMoments.Kind], sounds: [String], flash: Float) {
        var kinds: [SkyMoments.Kind] = [], sounds: [String] = [], flash: Float = 0, last: SkyMoments.Kind?
        for _ in 0..<Int(seconds * 20) {
            scenery.update(world, player: SIMD2(20, y), speed: 0, elapsed: 0.05)
            let now = scenery.moments.now?.kind
            if let now, now != last { kinds.append(now) }
            last = now
            sounds += scenery.takeSkyCues().map(\.name)
            flash = max(flash, scenery.moments.flash)
        }
        return (kinds, sounds, flash)
    }

    @Test func lightningAndFallingStarsKeepToTheirSkies() throws {
        let game = Game(world: World(seed: 7))
        var scenery = try scenery(game)
        for name in SkyName.allCases {
            scenery.show(SkyState(name), atOnce: true)
            let (kinds, sounds, flash) = live(&scenery, game.world, seconds: 600)
            switch name {
            case .rain:
                #expect((12...45).contains(kinds.count) && Set(kinds) == [.bolt, .farBolt], "\(kinds.count)")
                // The last thunder may still be on its way.
                #expect(sounds.allSatisfy { $0.hasPrefix("thunder") } && abs(sounds.count - kinds.count) <= 1)
                #expect(flash > 0 && flash < 0.25)
            case .night: #expect((7...25).contains(kinds.count) && Set(kinds) == [.star] && Set(sounds) == ["falling_star"] && flash == 0, "\(kinds.count)")
            default: #expect(kinds.isEmpty && sounds.isEmpty, "\(name)")
            }
        }
        // Nobody sees the sky from below.
        scenery.show(SkyState(.rain), atOnce: true)
        _ = live(&scenery, game.world, seconds: 5, y: 40)
        #expect(live(&scenery, game.world, seconds: 300, y: 40).kinds.isEmpty)
    }

    @Test func nothingOfTheOldSkyStaysWhenItChangesAtOnce() throws {
        let game = Game(world: World(seed: 7))
        for kind in ["bolt", "farBolt", "star", "rainbow"] {
            var scenery = try scenery(game)
            scenery.show(SkyState(.rain), atOnce: true)
            scenery.showMoment(kind, age: 0.1)
            scenery.show(SkyState(), atOnce: true)
            #expect(!scenery.moments.needsWeather)
            #expect(live(&scenery, game.world, seconds: 5).sounds.isEmpty)
        }
    }

    @Test func aRainbowWaitsForHerAfterTheRain() throws {
        let game = Game(world: World(seed: 7))
        var scenery = try scenery(game)
        scenery.show(SkyState(.rain), atOnce: true)
        scenery.show(SkyState())
        #expect(live(&scenery, game.world, seconds: 200, y: 40).kinds.isEmpty)
        #expect(scenery.sets(near: 0).contains(.weather))
        let after = live(&scenery, game.world, seconds: 200)
        #expect(after.kinds == [.rainbow] && after.sounds == ["rainbow"])
        #expect(!scenery.sets(near: 0).contains(.weather))
        // Not at night, and not when a game starts.
        for (next, atOnce) in [(SkyName.night, false), (.snow, false), (.day, true)] {
            scenery.show(SkyState(.rain), atOnce: true)
            scenery.show(SkyState(next), atOnce: atOnce)
            #expect(!live(&scenery, game.world, seconds: 60).kinds.contains(.rainbow))
        }
    }

    /// Even when it was already on its way there slowly.
    @Test func atOnceIsAtOnce() throws {
        let game = Game(world: World(seed: 7))
        var slow = try scenery(game), sudden = try scenery(game)
        sudden.show(SkyState(.snow), atOnce: true)
        slow.show(SkyState(.snow))
        slow.update(game.world, player: SIMD2(20, 0), speed: 0, elapsed: 1)
        #expect(slow.picture(game, view, time: 5, blend: 1).sky != sudden.picture(game, view, time: 5, blend: 1).sky)
        slow.show(SkyState(.snow), atOnce: true)
        #expect(slow.picture(game, view, time: 5, blend: 1).sky == sudden.picture(game, view, time: 5, blend: 1).sky)
    }

    @Test func momentsAreDrawnAndCostOnePart() throws {
        let game = Game(world: World(seed: 7))
        for (kind, sky, age) in [("bolt", SkyName.rain, Float(0.1)), ("farBolt", .rain, 0.1), ("star", .night, 0.5), ("rainbow", .day, 20)] {
            var scenery = try scenery(game)
            scenery.show(SkyState(sky), atOnce: true)
            let before = scenery.picture(game, view, time: 5, blend: 1)
            scenery.showMoment(kind, age: age)
            let after = scenery.picture(game, view, time: 5, blend: 1)
            #expect(after.instances.count == before.instances.count + 1 && after.batches.count <= before.batches.count + 1)
            #expect(scenery.moments.needsWeather && (after.sky != before.sky) == (sky == .rain))
        }
    }

    /// The mountain and the roofs hide much of the sky, and lightning that nobody sees is a waste.
    @Test func lightningStrikesWhereTheSkyIsOpen() throws {
        let game = Game(world: World(seed: 7))
        var scenery = try scenery(game)
        scenery.show(SkyState(.rain), atOnce: true)
        for x in stride(from: Float(5), through: 35, by: 5) {
            var things: [PartInstance] = []
            scenery.villageBack.add(to: &things, View(camera: SIMD2(x, -3), reach: SIMD2(6, 6)), time: 0, breeze: nil) { scenery.conditions[$0] == .init() }
            let near = things.filter { $0.flags >> PartInstance.distance <= 101 }
            func isOpen(_ place: SIMD2<Float>) -> Bool { !near.contains { $0.covers(place + SIMD2(x, 0)) } }
            var chosen = 0
            for _ in 0..<200 {
                scenery.showMoment("bolt", age: 0, near: x)
                chosen += isOpen(scenery.moments.now!.place) ? 1 : 0
            }
            // Beside the mountain and the high roofs fewer places are open.
            #expect(chosen > 170, "at \(x): \(chosen) of 200")
        }
    }

    /// The shop is open from the first day, and only one of its two looks shows at a time, whatever the weather.
    @Test func theShopIsAlwaysThereOnce() throws {
        let street = VillageStreet.dressed(try #require(try sheet(.village).scenes["street"]), [.villageSnow: try sheet(.villageSnow)])
        for count in 0...Repair.allCases.count {
            let repairs = Set(Repair.allCases.prefix(count))
            let shown = street.filter { ["shop_worn", "shop_mended", "snow_shop_worn", "snow_shop_mended"].contains($0.placement.part) && $0.condition.strength(repairs, []) { _ in 1 } > 0 }
            let look = count < VillageStreet.smartShop ? "worn" : "mended"
            #expect(shown.map(\.placement.part) == ["shop_\(look)", "snow_shop_\(look)"], "after \(count) repairs")
        }
    }
}
