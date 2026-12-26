import Foundation
import GameCore

/// Light, air and small moments that the game is whole without. A phone with little room to spare leaves some of them out.
public enum Flourish: String, ByCase, Sendable {
    /// Lanterns light the walls behind them at dusk and at night.
    case lanternLight
    /// The moon and the low sun lie on the sea.
    case seaPath
    /// The mountain turns red at dawn.
    case redFuji
    /// Fireworks over the festival on a clear night.
    case fireworks
    /// The gold in mended roofs catches the light now and then.
    case goldGleam
    /// Lamps in the caves throw leaves, ice, stars, grass or water on the walls.
    case wallLight
    /// Light falls through the great distances behind the caves.
    case beams

    var set: SceneName {
        switch self {
        case .lanternLight, .seaPath, .redFuji, .fireworks, .goldGleam: .villageFlourishes
        case .wallLight, .beams: .caveFlourishes
        }
    }
}

// MARK: The village

extension VillageStreet {
    /// How large the light of each kind of lantern is, and which of the drawings it takes.
    private static let lanterns: [String: (part: String, scale: Float)] = [
        "lantern_small": ("light_lamp", 0.8), "lantern_big": ("light_lamp", 1), "stone_lamp": ("light_small", 1), "gift_lantern": ("light_small", 0.8),
        "paper_lamp_1": ("light_small", 0.9), "paper_lamp_2": ("light_small", 0.9), "stall_lamp": ("light_small", 0.8),
    ]

    /// The street with everything that its flourishes add to it.
    static func adorned(_ street: [Item], _ sheet: PartSheet?) -> [Item] {
        guard let sheet else { return street }
        func scene(_ name: String, _ flourish: Flourish, _ look: (Placement) -> Look) -> [Item] {
            (sheet.scenes[name] ?? []).map { placement in
                var item = Item(placement, look(placement))
                item.condition.flourish = flourish
                return item
            }
        }
        var list: [Item] = []
        for item in street {
            // The far bank stands in front of the path on the water.
            if item.placement.part == "far_row_1_ruin", !list.contains(where: { $0.condition.flourish == .seaPath }) {
                list += scene("paths", .seaPath) { $0.part.hasPrefix("path_moon") ? .moon : .risingSun }
                list += scene("paths", .seaPath) { $0.part.hasPrefix("path_moon") ? .moon : .settingSun }.filter { $0.condition.look == .settingSun }
            }
            list.append(item)
            if item.placement.part == "fuji" { list += scene("dawn", .redFuji) { _ in .risingSun } }
        }
        for item in street where item.placement.depth == 1 {
            guard let light = lanterns[item.placement.part] else { continue }
            var glow = item
            glow.placement = Placement(light.part, x: item.placement.x, y: item.placement.y, phase: item.placement.phase, scale: light.scale)
            glow.condition.look = .lamplit
            glow.condition.flourish = .lanternLight
            list.append(glow)
        }
        return list
    }
}

/// Shots over the festival. They go up in threes, with a pause for the smoke to clear.
struct Fireworks: Sendable {
    private struct Shot { let number: Int, age: Float }
    static let rise: Float = 1.1, life: Float = 4.6
    /// Seconds between two shots, and how many of them there are before one is left out.
    private static let apart: Float = 2.6, group = 4
    private(set) var clock: Float = 0

    /// Starts them at a certain moment, for previews.
    mutating func show(at time: Float) { clock = time }
    /// Returns what is heard of the shots that burst in this time.
    mutating func update(_ elapsed: Float) -> [SceneSounds.Cue] {
        let before = Set(shots.filter { $0.age < Self.rise }.map(\.number))
        clock = (clock + elapsed).truncatingRemainder(dividingBy: 3600)
        return shots.filter { $0.age >= Self.rise && before.contains($0.number) }.map {
            SceneSounds.Cue(name: "firework_\(1 + $0.number % 3)", volume: 0.35, side: 0.6 * Self.side($0.number))
        }
    }
    static let files: Set<String> = ["firework_1", "firework_2", "firework_3"]

    /// From -1 at the left to 1 at the right.
    private static func side(_ number: Int) -> Float { scatter(number, 1, 76) * 2 - 1 }

    private var shots: [Shot] {
        let last = Int(clock / Self.apart)
        return (max(0, last - 2)...last).filter { $0 % Self.group != Self.group - 1 }.compactMap { number in
            let age = clock - Float(number) * Self.apart - 0.8 * scatter(number, 0, 76)
            return age >= 0 && age < Self.life ? Shot(number: number, age: age) : nil
        }
    }

    /// How much they light up the sky. It swells and fades slowly.
    var flash: Float {
        shots.reduce(0) { total, shot in
            let age = shot.age - Self.rise
            return age < 0 ? total : max(total, 0.09 * min(1, age * 5) * exp(-age * 1.6))
        }
    }

    func add(to picture: inout Scenery.Picture, _ sheet: PartSheet, _ view: View, strength: Float) {
        picture.batch(.villageFlourishes) { list in
            for shot in shots {
                let side = Self.side(shot.number), high = scatter(shot.number, 2, 76)
                // The higher the screen, the higher they climb.
                let top = SIMD2(view.camera.x + side * min(view.reach.x * 0.75, 5), min(-3.6, view.camera.y - view.reach.y * (0.52 + 0.22 * high)))
                let age = shot.age - Self.rise
                if age < 0 {
                    guard let spark = sheet.parts["firework_spark"] else { continue }
                    let left = -age / Self.rise
                    var instance = PartInstance(spark, sheet, at: top + SIMD2(0.12 * sin(shot.age * 9), left * left * (-0.8 - top.y)), scale: 0.5 + 0.5 * left)
                    instance.flags |= PartInstance.sky | PartInstance.heavenly
                    instance.opacity = strength
                    list.append(instance)
                } else {
                    guard let burst = sheet.parts["firework_\(1 + shot.number * 3 % 4)"] else { continue }
                    let old = age / (Self.life - Self.rise), size = (1.15 + 0.55 * scatter(shot.number, 3, 76)) * (1 - 0.85 * exp(-age * 5) + 0.12 * old)
                    var instance = PartInstance(burst, sheet, at: top + SIMD2(0, 0.45 * old * old), scale: size)
                    instance.flags |= PartInstance.sky | PartInstance.heavenly
                    instance.opacity = strength * min(1, (1 - old) * 1.7)
                    list.append(instance)
                }
            }
        }
    }
}

extension Scenery {
    struct Gleam { let x, y, phase, scale: Float }

    static func gleams(_ sheet: PartSheet?) -> [(Repair, Gleam)] {
        (sheet?.scenes["gleams"] ?? []).compactMap { spot in spot.repair.map { ($0, Gleam(x: spot.x, y: spot.y, phase: spot.phase, scale: spot.scale)) } }
    }

    /// Stars of light on the gold of what is mended. Each shows for a moment, every nine seconds or so.
    func addGleams(_ repairs: Set<Repair>, _ view: View, _ t: Float, to picture: inout Picture) {
        guard let sheet = flourishSheets[.villageFlourishes], let part = sheet.parts["gleam"] else { return }
        picture.batch(.villageFlourishes) { list in
            for (repair, spot) in gleams {
                guard repairs.contains(repair), view.shows(SIMD2(spot.x, spot.y), within: 0.5) else { continue }
                let beat = t / (8 + 3 * spot.phase) + spot.phase * 7, within = (beat - beat.rounded(.down)) * 9
                guard within < 1 else { continue }
                list.append(PartInstance(part, sheet, at: SIMD2(spot.x, spot.y), scale: spot.scale * sin(within * .pi), angle: 0.5 * within - 0.25))
            }
        }
    }

    /// What the lamps of the caves throw on the walls around them, in pieces that keep clear of the rock.
    func addWallLight(_ rooms: [Dressing.Room], _ world: World, _ view: View, _ t: Float, to picture: inout Picture) {
        guard let sheet = flourishSheets[.caveFlourishes] else { return }
        func isClear(_ place: SIMD2<Float>, _ half: SIMD2<Float>) -> Bool {
            (-1...1).allSatisfy { row in (-1...1).allSatisfy { column in
                let point = place + half * SIMD2(Float(column), Float(row))
                return !world.isSolid(Int(point.x.rounded(.down)), Int(point.y.rounded(.down)))
            } }
        }
        let hung = rooms.flatMap { room in
            room.decor.compactMap { decor -> Glow? in
                guard let light = decor.light, light.radius > 3 else { return nil }
                let place = SIMD2(decor.placement.x, decor.placement.y + light.down)
                return view.shows(place, within: light.radius) && isShown(decor, world) ? Glow(place: place, radius: light.radius, strength: light.strength) : nil
            }
        }
        picture.batch(.caveFlourishes) { list in
            for lamp in hung + madeRooms.lamps(in: view) {
                let (column, row) = (Int(lamp.place.x * 4), Int(lamp.place.y * 4)), name = Layer.at(depth: Int(lamp.place.y)).shortName
                for index in 0..<12 {
                    // Round the lamp in steps that never line up.
                    let angle = Float(index) * 2.4 + 6.28 * scatter(column, row, 80), far = lamp.radius * (0.16 + 0.065 * Float(index))
                    let place = lamp.place + SIMD2(cos(angle), sin(angle) * 0.8) * far
                    guard view.shows(place, within: 1.4), let part = sheet.parts["spot_\(name)_\(1 + index % 3)"],
                          // The farther from the lamp, the larger, but no larger than the rock leaves room for.
                          let size = [1.1 + far * 0.25, 0.9, 0.6].first(where: { isClear(place, part.size * $0 * 0.48) }) else { continue }
                    let phase = scatter(column, index, 81)
                    let spot = Placement("", x: place.x, y: place.y, phase: phase, scale: size)
                    var instance = PartInstance(part, spot.pose(part, t, wind: 0))
                    instance.flags |= PartInstance.onWall
                    instance.opacity = (0.75 + 0.25 * sin(t * (0.5 + 0.2 * phase) + 6.28 * phase)) * min(1, 1.3 - far / lamp.radius)
                    list.append(instance)
                }
            }
        }
    }

    /// Beams that come and go in the distance behind one layer. Rows are those of the distant view that they fall through.
    func addBeams(_ layer: Layer, _ rows: ClosedRange<Float>, _ view: View, _ t: Float, to picture: inout Picture) {
        guard let sheet = flourishSheets[.caveFlourishes], let part = sheet.parts["beam_\(layer.shortName)"] else { return }
        picture.batch(.caveFlourishes) { list in
            for index in 0..<4 {
                // Four of them share 24 tiles, and come round again on the other side.
                let along = Float(index) * 6 + 3 * scatter(index, Int(rows.lowerBound), 83) - view.camera.x * 0.35
                let x = view.camera.x - 12 + along - (along / 24).rounded(.down) * 24, beat = scatter(index, Int(rows.lowerBound), 84)
                var instance = PartInstance(part, sheet, at: SIMD2(x, rows.lowerBound), scale: 5.5 + 2 * beat)
                instance.flags |= PartInstance.beyond | PartInstance.shines
                instance.waves = SIMD2(rows.lowerBound, rows.upperBound)
                instance.opacity = 0.55 + 0.45 * sin(t * (0.16 + 0.08 * beat) + 6.28 * beat)
                list.append(instance)
            }
        }
    }
}
