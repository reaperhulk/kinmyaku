import Foundation
@testable import GameCore
import Testing
@testable import Scenery

func sheet(_ scene: SceneName) throws -> PartSheet {
    let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../Assets/World/Parts")
    return try PartSheet(contentsOf: root.appending(path: "\(scene.rawValue)/parts.json").standardizedFileURL)
}

extension PartSheet {
    /// What the shader draws for a part.
    func pieces(of part: PartInstance) -> ArraySlice<PartPiece> {
        let first = Int(part.pieces >> PartInstance.pieceCountBits), count = Int(part.pieces & (1 << PartInstance.pieceCountBits - 1))
        return pieces[first..<first + count]
    }
}

/// The village with the parts of both ends of the street.
func wholeStreet() throws -> PartSheet { try sheet(.village).joined(with: [SceneName.townWest, .townEast].map { ($0, try sheet($0)) }) }

@Suite struct SceneryTests {
    /// Compares with places worked out by Art/world/play.py, which the artwork was judged with.
    @Test func partsMoveTheWayTheyWereDrawn() throws {
        let village = try wholeStreet(), placements = village.scenes["street"]!
        let url = try #require(Bundle.module.url(forResource: "motion", withExtension: "json"))
        let samples = try JSONDecoder().decode([[Float]].self, from: Data(contentsOf: url))
        let view = View(camera: SIMD2(village.home, 0), reach: SIMD2(1000, 1000))
        #expect(samples.count > 300)
        for row in samples {
            let placement = placements[Int(row[0])]
            let family = placements.filter { $0.tag != nil && $0.tag == placement.parent } + [placement]
            let motion = family.compactMap { village.parts[$0.part]?.motion }.joined()
            let bendsAndSways = motion.contains { if case .bend = $0 { true } else { false } }
                && motion.contains { if case .sway = $0 { true } else if case .squash = $0 { true } else { false } }
            var list: [PartInstance] = []
            Stage(village, family).add(to: &list, view, time: row[1], breeze: nil)
            let gap = try #require(list.last).place(SIMD2(row[4], row[5])) - SIMD2(row[2], row[3])
            // Bending and swaying are applied in the other order here, which moves these slightly.
            #expect((gap * gap).sum().squareRoot() < (bendsAndSways ? 0.06 : 0.01),
                    "\(placement.part) at \(row[1]) is off by \(gap)")
        }
    }

    @Test(arguments: SceneName.allCases) func everyPlacementHasItsPart(scene: SceneName) throws {
        let sheet = try sheet(scene)
        // The scenes of the village have parts at both ends of the street too.
        let known = scene == .village ? Set(try wholeStreet().parts.keys).union(["stand"]) : Set(sheet.parts.keys)
        for (name, placements) in sheet.scenes {
            for placement in placements {
                #expect(known.contains(placement.part), "\(name) \(placement.part)")
                if let parent = placement.parent { #expect(placements.contains { $0.tag == parent }) }
            }
        }
        // The simulator takes no higher picture. A phone takes twice that.
        #expect(sheet.height <= 8_192 && sheet.strips.map(\.rows).reduce(0, +) == sheet.height)
        for (name, part) in sheet.parts {
            // What the corners of one part are enough for, unless it is drawn tile by tile. Only a whole part can bend.
            #expect(name == "snow_ground" ? part.pieces.count == Int(part.size.x.rounded()) : (1...4).contains(part.pieces.count))
            if part.motion.contains(where: { if case .bend = $0 { true } else { false } }) { #expect(part.pieces.count == 1) }
            for (index, piece) in part.pieces.enumerated() {
                #expect(piece[0] + piece[2] <= part.pixels.x && piece[1] + piece[3] <= part.pixels.y)
                #expect(piece[4] + piece[2] <= sheet.side && piece[5] + piece[3] <= Float(sheet.height))
                let isApart = part.pieces[..<index].allSatisfy {
                    piece[0] >= $0[0] + $0[2] || $0[0] >= piece[0] + piece[2] || piece[1] >= $0[1] + $0[3] || $0[1] >= piece[1] + piece[3]
                }
                #expect(isApart, "two pieces cover the same place")
            }
        }
    }

    @Test func repeatedPartsFillTheScreen() throws {
        let village = try sheet(.village)
        let sea = village.scenes["street"]!.filter { $0.part == "swell_near" }
        let stage = Stage(village, sea, offset: SIMD2(8, 0))
        for camera: Float in [4, 20, 36] {
            for time: Float in [0, 7.3, 900] {
                var list: [PartInstance] = []
                stage.add(to: &list, View(camera: SIMD2(camera, -0.4), reach: SIMD2(9, 9)), time: time, breeze: nil)
                let spans = list.map { ($0.origin.x + $0.box.x, $0.origin.x + $0.box.x + $0.box.z) }
                #expect(spans.first!.0 <= camera - 9 && spans.last!.1 >= camera + 9)
                for (a, b) in zip(spans, spans.dropFirst()) { #expect(abs(a.1 - b.0) < 0.001) }
            }
        }
    }

    /// The street must show each repair in one state and never both.
    @Test func everyRepairIsSeenBrokenAndMended() throws {
        let street = try #require(try sheet(.village).scenes["street"]), all = try sheets()
        for repair in Repair.allCases {
            for mended in [false, true] { #expect(street.contains { $0.repair == repair && $0.mended == mended }, "\(repair) \(mended)") }
        }
        var game = Game(world: World(seed: 7)), scenery = Scenery(game.world, sheets: all)
        let view = View(camera: SIMD2(20, -2), reach: SIMD2(64, 8)), sets: [SceneName] = [.village, .townWest, .townEast]
        func count(_ game: Game) -> Int { scenery.picture(game, view, time: 5, blend: 1).batches.filter { sets.contains($0.set) }.map(\.range.count).reduce(0, +) }
        let broken = count(game), always = street.filter { $0.repair == nil }.count
        #expect(broken > always / 2)
        for repair in Repair.allCases {
            let before = count(game)
            game.progress.repairs.insert(repair)
            // The ruin of the shrine gives way to its first stage when the first layer is done.
            let ruin = repair == .teahouse ? -1 : repair == .shrine ? 1 : 0
            let change = street.filter { $0.repair == repair }.map { $0.mended ? 1 : -1 }.reduce(0, +) + ruin
            #expect(count(game) == before + change, "\(repair)")
        }
        // Making a repair lights it up for a moment.
        #expect(scenery.picture(game, view, time: 5, blend: 1).glows.isEmpty)
        scenery.mend(.bathhouse)
        scenery.update(game.world, player: SIMD2(20, 0), speed: 0, elapsed: 0.2)
        #expect(!scenery.picture(game, view, time: 5, blend: 1).glows.isEmpty && !scenery.effects.particles.isEmpty)
        for _ in 0..<300 { scenery.update(game.world, player: SIMD2(20, 0), speed: 0, elapsed: 0.01) }
        #expect(scenery.picture(game, view, time: 5, blend: 1).glows.isEmpty && scenery.effects.particles.isEmpty)
    }

    /// Each home belongs to a repair and stands in the same place before and after it.
    @Test func everyHomeComesBackWithARepair() throws {
        let street = try wholeStreet().scenes["street"]!
        let ruins = street.filter { $0.part.hasSuffix("_ruin") }, homes = street.filter { $0.part.hasSuffix("_home") }
        #expect(ruins.count == homes.count && homes.count > 60)
        for home in homes {
            #expect(home.repair != nil && home.mended)
            #expect(ruins.contains { $0.part.dropLast(4) == home.part.dropLast(4) && $0.x == home.x && $0.y == home.y && $0.repair == home.repair && !$0.mended }, "\(home.part) at \(home.x)")
        }
        // Every repair brings back more than its own building.
        for repair in Repair.allCases where repair != .shrine { #expect(homes.contains { $0.repair == repair }, "\(repair)") }
    }

    /// Only one end of the street has to be loaded, and never too late.
    @Test func whatIsNearOnTheStreetIsLoaded() throws {
        var game = Game(world: World(seed: 7))
        let scenery = Scenery(game.world, sheets: try sheets())
        for repairs in [[], Set(Repair.allCases)] {
            game.progress.repairs = repairs
            for x in stride(from: Float(-39), through: 79, by: 2) {
                let sets = scenery.sets(near: 0, column: x, repairs: repairs)
                let picture = scenery.picture(game, View(camera: SIMD2(min(max(x, -31), 71), -2), reach: SIMD2(9, 8)), time: 5, blend: 1)
                #expect(Set(picture.batches.map(\.set)).isSubset(of: sets), "at \(x)")
                #expect(!sets.isSuperset(of: [.townWest, .townEast]))
            }
        }
        #expect(scenery.sets(near: 0).isSuperset(of: [.townWest, .townEast]) && scenery.sets(near: 0, column: 10).isDisjoint(with: [.townWest, .townEast]))
    }

    /// People, water and the mine keep their places.
    @Test func theStreetLeavesRoomToStand() throws {
        let stands = try #require(try sheet(.village).scenes["stands"]), tags = Set(stands.compactMap(\.tag))
        #expect(tags.isSuperset(of: ["mine", "door_shop"]) && tags.count { $0.hasPrefix("gap_") } >= 20)
        for repair in Repair.allCases where repair != .lanterns { #expect(tags.contains("door_\(repair.rawValue)"), "\(repair)") }
        #expect(stands.allSatisfy { $0.tag == "mine" || abs($0.x - 12) > 1 })
    }

    @Test func everyLayerHasRocksOfItsOwn() throws {
        let all = try sheets()
        // Not every mountain has a loose rock below the first rows of every layer.
        func rock(_ layer: Layer, _ world: World) -> Cell? {
            let rows = layer.rawValue * Layer.rows + 8 ..< (layer.rawValue + 1) * Layer.rows
            return rows.lazy.flatMap { y in (0..<world.width).map { Cell($0, y) } }.first { world[$0.x, $0.y].material == .boulder }
        }
        let world = try #require((7...40).lazy.map { World(seed: $0) }.first { world in Layer.allCases.allSatisfy { rock($0, world) != nil } })
        let game = Game(world: world), scenery = Scenery(game.world, sheets: all)
        for layer in Layer.allCases {
            let cell = rock(layer, world)!
            let view = View(camera: SIMD2(Float(cell.x), Float(cell.y)), reach: SIMD2(4, 6)), set = layer == .cedarRoots ? SceneName.common : SceneName(more: layer)
            let kinds = (1...2).map { all[set]!.parts[layer == .cedarRoots ? "boulder_\($0)" : "rock_\(layer.shortName)_\($0)"]! }
            let picture = scenery.picture(game, view, time: 5, blend: 1), middle = SIMD2(Float(cell.x) + 0.5, Float(cell.y) + 0.5)
            #expect(scenery.sets(near: view.camera.y).contains(set))
            #expect(picture.batches.contains { batch in
                batch.set == set && picture.instances[batch.range].contains { rock in
                    abs(rock.origin.x - middle.x) < 0.01 && abs(rock.origin.y - middle.y) < 0.01 && kinds.contains { $0.size == SIMD2(rock.box.z, rock.box.w) }
                }
            })
        }
    }

    @Test func stashesStandUntilTheyAreBroken() throws {
        for layer in Layer.allCases {
            var game = Game(world: World(seed: 7))
            let all = try sheets(), sheet = all[SceneName(more: layer)]!, stash = game.world.stashes.first { Layer.at(depth: $0.cell.y) == layer }!
            var scenery = Scenery(game.world, sheets: all)
            let foot = SIMD2(Float(stash.cell.x) + 0.5, Float(stash.cell.y + 1)), view = View(camera: foot, reach: SIMD2(4, 6))
            func count(_ name: String) -> Int {
                let picture = scenery.picture(game, view, time: 5, blend: 1), part = sheet.parts["stash_\(layer.shortName)\(name)"]!
                var count = 0
                for batch in picture.batches where batch.set == SceneName(more: layer) {
                    for piece in picture.instances[batch.range] where piece.box.z == part.size.x && piece.box.w == part.size.y && abs(piece.origin.x - foot.x) < 1 { count += 1 }
                }
                return count
            }
            #expect(count("") == 1 && count("_open") == 0)
            game.player.position = Vec2(Double(foot.x), Double(foot.y))
            for event in game.advance(Input()) { scenery.handle(event, player: foot, time: 5) }
            scenery.update(game.world, player: foot, speed: 0, elapsed: 0.05)
            #expect(count("") == 0 && count("_open") == 1 && count("_bit_3") > 0)
            scenery.update(game.world, player: foot, speed: 0, elapsed: 2)
            #expect(count("_open") == 1 && count("_bit_3") == 0)
        }
    }

    @Test func everySmallAnimalLivesSomewhere() throws {
        let all = try sheets()
        var seen: [String: Int] = [:], wanted: Set<String> = []
        for layer in Layer.allCases { wanted.formUnion(all[SceneName(more: layer)]!.scenes["life_\(layer.shortName)"]!.compactMap(\.tag)) }
        for seed in 1...12 {
            let world = World(seed: UInt64(seed))
            var places = Creatures.homes(in: world).map { Cell(Int($0.x), Int(($0.y - 0.5).rounded(.down))) }
            for room in Dressing(world, all).rooms {
                for decor in room.decor where wanted.contains(decor.placement.part) {
                    seen[decor.placement.part, default: 0] += 1
                    // Clownfish live in a shoal. The others never sit on each other, or where something bigger lives.
                    guard decor.placement.part != "clownfish" else { continue }
                    #expect(places.allSatisfy { abs($0.x - decor.open.x) >= 2 || abs($0.y - decor.open.y) >= 2 })
                    places.append(decor.open)
                }
            }
        }

        #expect(wanted.count == 17 && wanted.isSubset(of: seen.keys))
    }

    @Test func theLiftHasADoorAtEveryStop() throws {
        var game = Game(world: World(seed: 7))
        let all = try sheets(), scenery = Scenery(game.world, sheets: all), leaf = all[.landings]!.parts["door_leaf"]!
        for stop in LiftStop.allCases.dropFirst() {
            let floor = Float(stop.floor), view = View(camera: SIMD2(4, floor - 1), reach: SIMD2(4, 6))
            func leaves() -> [PartInstance] {
                let picture = scenery.picture(game, view, time: 5, blend: 1)
                #expect(Set(picture.batches.map(\.set)).isSubset(of: scenery.sets(near: floor)))
                return picture.batches.filter { $0.set == .landings }.flatMap { picture.instances[$0.range] }.filter { $0.box.z == leaf.size.x && $0.box.w == leaf.size.y }
            }
            game.progress.repairs = []
            game.player.position = Vec2(2.5, Double(stop.floor))
            let shut = leaves()
            #expect(shut.count == 2 && shut.allSatisfy { abs($0.origin.y - floor) < 0.01 && $0.origin.x > 2 && $0.origin.x < 3 })
            // The Seam always offers the way home.
            if stop != .seam { #expect(shut.allSatisfy { abs($0.axes.x) > 0.8 }) }
            game.progress.repairs = [.lift]
            #expect(leaves().allSatisfy { abs($0.axes.x) < 0.25 })
            game.player.position.x = 8
            #expect(leaves().allSatisfy { abs($0.axes.x) > 0.8 })
        }
        #expect(!scenery.sets(near: 3).contains(.landings))
    }

    @Test func theShrineGrowsAndTheFestivalComes() throws {
        var game = Game(world: World(seed: 7))
        let all = try sheets(), scenery = Scenery(game.world, sheets: all), view = View(camera: SIMD2(20, -2), reach: SIMD2(24, 8))
        /// The names of everything drawn from a set.
        func drawn(_ set: SceneName) -> Set<String> {
            let sheet = all[set]!, picture = scenery.picture(game, view, time: 5, blend: 1)
            #expect(Set(picture.batches.map(\.set)).isSubset(of: scenery.sets(near: 0, repairs: game.progress.repairs)))
            let pieces = Set(picture.batches.filter { $0.set == set }.flatMap { picture.instances[$0.range] }.map(\.pieces))
            return Set(sheet.parts.filter { pieces.contains($0.value.pieceNumbers) }.keys)
        }
        #expect(drawn(.shrine).isEmpty && drawn(.village).contains("shrine_broken"))
        for layer in Layer.allCases {
            for repair in Repair.allCases where repair.layer == layer {
                #expect(drawn(.shrine).filter { $0.hasPrefix("shrine_stage") } == (layer.rawValue == 0 ? [] : ["shrine_stage_\(layer.rawValue)"]))
                game.progress.repairs.insert(repair)
            }
            #expect(!drawn(.village).contains("shrine_broken") && drawn(.shrine).contains("offering_box"))
        }
        #expect(drawn(.shrine).contains("shrine_stage_5") && !drawn(.shrine).contains("blessing_halo") && drawn(.festival).isEmpty)
        game.progress.repairs.insert(.shrine)
        #expect(!drawn(.shrine).contains("shrine_stage_5") && drawn(.shrine).isSuperset(of: ["blessing_halo", "paper_wishes"]))
        #expect(drawn(.village).contains("shrine_mended") && drawn(.festival).isSuperset(of: ["stall_frame", "great_drum", "sea_lantern_1"]))
    }

    private func sheets() throws -> [SceneName: PartSheet] {
        Dictionary(uniqueKeysWithValues: try SceneName.allCases.map { ($0, try sheet($0)) })
    }

    /// Nothing floats, blocks a hidden thing, or stands where the player cannot see it.
    @Test(arguments: 1...12) func decorStandsOnFirmGround(seed: Int) throws {
        let world = World(seed: UInt64(seed)), dressing = Dressing(world, try sheets())
        let hidden = Set(world.hidden.map(\.cell))
        #expect(dressing.rooms.count == Layer.allCases.count * 2)
        for layer in Layer.allCases {
            // Hand-made rooms take some of the caves, and bring things of their own.
            let gates = dressing.gates.gates.count { Layer.at(depth: $0.foot.y) == layer }
            let grown = dressing.rooms.filter { $0.layer == layer }.reduce(gates) { $0 + $1.decor.count }
            let made = world.rooms.compactMap { Room.named($0.name) }.filter { $0.home == layer }.reduce(0) { $0 + $1.scenery.count }
            #expect(grown > 10 && grown + made > 60, "\(layer) has only \(grown) and \(made)")
        }
        for room in dressing.rooms {
            for decor in room.decor {
                #expect(Dressing.isStanding(decor, in: world))
                #expect(Layer.at(depth: decor.open.y) == room.layer)
                #expect(decor.front || !hidden.contains(decor.open) || decor.placement.part == "mushroom_shelf")
            }
        }
    }

    /// Looks all over many mountains, wide open Duo included, and checks every picture.
    @Test(arguments: 1...8) func everyViewCanBeDrawn(seed: Int) throws {
        let game = Game(world: World(seed: UInt64(seed))), scenery = Scenery(game.world, sheets: try sheets())
        var random = SplitMix64(seed: UInt64(seed))
        for _ in 0..<40 {
            let camera = SIMD2(Float.random(in: 4...36, using: &random), Float.random(in: 0...305, using: &random))
            let view = View(camera: camera, reach: SIMD2(8.5, 8.5))
            let picture = scenery.picture(game, view, time: Double.random(in: 0...20_000, using: &random), blend: 0.5)
            #expect(picture.instances.count < 700, "\(picture.instances.count) parts at \(camera)")
            #expect(picture.batches.count <= 20)
            #expect(picture.batches.map(\.range).reduce(0) { $1.lowerBound == $0 ? $1.upperBound : -1 } == picture.instances.count)
            #expect(picture.batches.allSatisfy { scenery.sets(near: camera.y).contains($0.set) })
            for part in picture.instances {
                #expect(part.origin.x.isFinite && part.origin.y.isFinite && part.axes.x.isFinite && part.waves.x.isFinite)
            }
        }
    }

    /// Every stamp room has its large landmark, which is loaded only near the rooms that show it.
    @Test func landmarksLoadNearTheirRooms() throws {
        let world = World(seed: 3), scenery = Scenery(world, sheets: try sheets())
        for placed in world.rooms {
            let room = try #require(Room.named(placed.name)), set = SceneName(marks: room.home)
            guard room.stamp != nil else { continue }
            #expect(room.scenery.contains { $0.set == set.rawValue }, "\(room.name)")
            #expect(scenery.sets(near: Float(placed.corner.y)).contains(set), "\(room.name)")
        }
        for row in stride(from: Float(0), to: 300, by: 10) {
            #expect(scenery.sets(near: row).count { $0.rawValue.hasPrefix("Marks") } <= 2)
        }
    }

    /// A gate stands on firm ground near its border, in a passage that can be walked through.
    @Test(arguments: 1...40) func gatesStandInPassages(seed: Int) {
        let world = World(seed: UInt64(seed))
        for gate in Gates(world, nil).gates {
            let foot = gate.foot
            #expect(abs(foot.y - gate.border * Layer.rows) <= 10 && foot.y < Layer.allCases.count * Layer.rows)
            for x in -1...1 { for y in 0...2 { #expect(!world.isSolid(foot.x + x, foot.y - y)) } }
            #expect(gate.ground.contains { world.isSolid($0.x, $0.y) } && world.isSolid(foot.x, foot.y + 1))
            #expect(gate.tiles.allSatisfy { world.room(at: $0.x, $0.y) == nil })
        }
    }

    /// The last gate is on every mountain, can be reached from above, and leads down into the hall.
    @Test(arguments: 1...(ProcessInfo.processInfo.environment["SEEDS"].flatMap(Int.init) ?? 120)) func everyMountainHasTheLastGate(seed: Int) throws {
        let world = World(seed: UInt64(seed)), hall = Layer.allCases.count * Layer.rows
        let kept = Set(world.hidden.map(\.cell) + world.vents.map(\.cell))
        let gate = try #require(Gates(world, nil, taken: kept).gates.first { $0.border == Layer.allCases.count })
        // Everything that can be got to from the top of the mountain without entering the hall, then from the gate without digging.
        func reach(from start: Cell, _ canEnter: (Cell) -> Bool) -> Set<Cell> {
            var seen: Set<Cell> = [], edge = [start]
            while let cell = edge.popLast() {
                guard (0..<world.width).contains(cell.x), (0..<world.height).contains(cell.y), canEnter(cell), seen.insert(cell).inserted else { continue }
                edge += [Cell(cell.x + 1, cell.y), Cell(cell.x - 1, cell.y), Cell(cell.x, cell.y + 1), Cell(cell.x, cell.y - 1)]
            }
            return seen
        }
        let above = reach(from: Cell(20, 0)) { $0.y < hall && (!world.isSolid($0.x, $0.y) || world[$0.x, $0.y].material.toughness != nil) }
        #expect(above.contains(gate.foot))
        let beyond = reach(from: gate.foot) { !world.isSolid($0.x, $0.y) }
        #expect(beyond.contains { $0.y >= hall }, "no way down")
    }

    /// The bowl starts in pieces, ends whole and shining, and every moment between can be drawn.
    @Test func theEndingMendsTheBowl() throws {
        var game = Game(world: World(seed: 7)), scenery = Scenery(game.world, sheets: try sheets())
        let hall = View(camera: SeamHall.bowl, reach: SIMD2(9, 9))
        func parts() -> Int { scenery.picture(game, hall, time: 3, blend: 1).batches.filter { $0.set == .theSeam }.map(\.range.count).reduce(0, +) }
        let broken = parts()
        #expect(scenery.sets(near: 20, isEndingNear: true).contains(.theSeam) && !scenery.sets(near: 20).contains(.theSeam))
        #expect(scenery.sets(near: 0, isEndingNear: true).isSuperset(of: scenery.sets(near: Finale.camera(0).middle.y)))
        scenery.startFinale()
        #expect(parts() == broken)
        var sparkles = 0, last = Finale.camera(0).across
        for _ in 0..<(13 * 60) {
            scenery.update(game.world, player: Finale.watcher, speed: 0, elapsed: 1 / 60)
            sparkles = max(sparkles, scenery.effects.particles.count)
            let across = Finale.camera(scenery.finale!).across
            #expect(across >= last && across - last < 0.1)
            last = across
            #expect(scenery.sets(near: Finale.camera(scenery.finale!).middle.y).isSuperset(of: [.theSeam, .village]))
        }
        let mended = parts()
        #expect(sparkles > 20 && mended != broken)
        scenery.endFinale()
        #expect(parts() == broken)
        for repair in Repair.allCases { game.progress.repairs.insert(repair) }
        #expect(game.progress.isFinished && parts() == mended)
        #expect(Finale.watcher.y == Float(World.mountainHeight))
    }

    @Test func finnsRoomIsDrawnWhereItOpens() throws {
        var world = World(seed: 7)
        world.openNursery()
        let game = Game(world: world), scenery = Scenery(world, sheets: try sheets()), cell = try #require(world.nursery)
        let picture = scenery.picture(game, View(camera: SIMD2(Float(cell.x), Float(cell.y)), reach: SIMD2(5, 9)), time: 3, blend: 1)
        #expect(picture.batches.contains { $0.set == .nursery } && scenery.sets(near: Float(cell.y)).contains(.nursery))
        #expect(!scenery.sets(near: 200).contains(.nursery))
    }

    @Test func everyHiddenThingHasItsPicture() throws {
        let extras = try sheet(.extras)
        for place in Place.allCases { #expect(extras.parts["sign_\(place.partName)"] != nil) }
        for ability in Ability.allCases { #expect(extras.parts["tool_\(ability.partName)"] != nil) }
        for treasure in Treasure.allCases { #expect(extras.parts["treasure_\(treasure.rawValue)"] != nil) }
    }

    @Test func everyGoldLinkHasItsPieceOfVein() throws {
        let common = try sheet(.common)
        #expect(Scenery.vein(0) == nil)
        for links in 1..<16 {
            let vein = try #require(Scenery.vein(links))
            #expect(links == 5 ? vein.name == "ew" && vein.turns == 1 : true)
            for kind in 1...vein.kinds { #expect(common.parts["vein_\(vein.name)_\(kind)"] != nil) }
        }
    }

    @Test func tunnelsComeAliveSlowly() throws {
        var world = World(width: 40, height: 60, fill: .clay)
        var dressing = Dressing(world, try sheets())
        for x in 1..<39 { world[x, 20] = Tile(.air); dressing.dug(Cell(x, 20), at: 100) }
        func grown(_ time: Double) -> [Float] { (3..<37).compactMap { dressing.growth(at: $0, 20, world, time)?.scale } }
        #expect(grown(101).isEmpty)
        #expect(grown(112).count > 2 && grown(400).count >= grown(112).count)
        #expect(grown(112).reduce(0, +) < grown(400).reduce(0, +))
        for x in 1..<39 { world[x, 19] = Tile(.air); world[x, 21] = Tile(.air) }
        #expect(grown(400).isEmpty)
    }

    @Test(arguments: Layer.allCases) func everyLayerHasItsGrowthAndOre(layer: Layer) throws {
        let extras = try sheet(.extras), common = try sheet(.common), name = CaveStyle.of(layer).growth
        for part in ["floor_1", "floor_2", "floor_3", "ceiling_1", "ceiling_2", "wall_1", "wall_2"] { #expect(extras.parts["grow_\(name)_\(part)"] != nil) }
        for ore in Ore.allCases {
            #expect(common.parts[Effects.piece(ore)] != nil)
            for kind in 1...3 { #expect(common.parts["ore_\(ore)_\(kind)"] != nil) }
        }
    }

    @Test func splashesEndAndNeverPileUp() {
        let world = World(width: 9, height: 40, fill: .soil)
        var effects = Effects()
        for step in 0..<600 {
            effects.handle(.broke(Cell(4, 5), .soil), player: SIMD2(4.5, 5))
            effects.update(elapsed: 1 / 120, world: world, player: SIMD2(4.5, 5))
            #expect(effects.particles.count <= Effects.most, "step \(step)")
        }
        for _ in 0..<240 { effects.update(elapsed: 1 / 120, world: world, player: SIMD2(4.5, 5)) }
        #expect(effects.particles.isEmpty)
    }

    @Test func aBlastShowsItsPicturesInTurnAndIsOver() {
        var effects = Effects(), seen: [Int] = []
        effects.handle(.exploded(Cell(4, 5)), player: SIMD2(4.5, 5))
        effects.handle(.stomped(Cell(4, 5)), player: SIMD2(4.5, 5))
        #expect(effects.bursts.count == 2)
        for _ in 0..<60 {
            if let burst = effects.bursts.first(where: { $0.part == "blast" }), let now = burst.now, seen.last != now.picture { seen.append(now.picture) }
            effects.update(elapsed: 1 / 120, world: World(width: 9, height: 9), player: SIMD2(4.5, 5))
        }
        #expect(seen == [1, 2, 3, 4] && effects.bursts.isEmpty)
    }

    @Test func instancesMatchTheShader() {
        #expect(MemoryLayout<PartInstance>.stride == 80 && MemoryLayout<PartPiece>.stride == 32)
    }
}

struct CameraTests {
    @Test func theStreetIsLongerThanTheMountainIsWide() {
        for reach in [Float(4), 9, 14, 26] {
            // Along the street it follows her to both ends.
            #expect(View.column(feet: SIMD2(-39, 0), reach: reach) == -40 + reach)
            #expect(View.column(feet: SIMD2(79, -2), reach: reach) == 80 - reach)
            // In the mountain it never looks past the sides, unless the screen is wider.
            #expect(View.column(feet: SIMD2(1, 30), reach: reach) == (reach < 20 ? reach : 20))
            // On the way down it never jumps.
            var last = View.column(feet: SIMD2(12, 0), reach: reach)
            for step in 0...200 {
                let next = View.column(feet: SIMD2(12, Float(step) * 0.05), reach: reach)
                #expect(abs(next - last) < 0.15)
                last = next
            }
        }
    }
}
