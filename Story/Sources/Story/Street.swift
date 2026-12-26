import Foundation
import GameCore
import Scenery

/// The village street, with every building in the state that a scene wants.
struct Street: Sendable {
    enum State: Sendable { case whole, broken, mended }

    private enum Kind: Int { case broken = 1, mended, mover, whole }

    private let sky: Stage
    /// Runs of parts from one set, back to front.
    private let runs: [(set: SceneName, stage: Stage)]
    private let grass: Stage
    private let common: PartSheet, story: PartSheet
    /// The middle of each building and half its size.
    let buildings: [Repair: [(middle: SIMD2<Float>, half: SIMD2<Float>)]]

    init(_ sheets: [SceneName: PartSheet]) {
        guard let middle = sheets[.village], let story = sheets[.story], let common = sheets[.common], let places = middle.scenes["street"] else {
            fatalError("The story needs the village, the common parts and its own")
        }
        let village = middle.joined(with: [SceneName.townWest, .townEast].map { ($0, sheets[$0]) })
        (self.common, self.story) = (common, story)
        let afar = (places.lastIndex { $0.depth < 1 } ?? -1) + 1
        let distance = places[..<afar]
        sky = Stage(village, Array(distance), groups: distance.map { place in place.repair.map { Self.group($0, place.mended ? .mended : .broken) } ?? 0 })

        var buildings: [Repair: [(SIMD2<Float>, SIMD2<Float>)]] = [:]
        var runs: [(set: SceneName, places: [Placement], groups: [Int])] = []
        func add(_ set: SceneName, _ place: Placement, _ group: Int) {
            if runs.last?.set != set { runs.append((set, [], [])) }
            runs[runs.count - 1].places.append(place)
            runs[runs.count - 1].groups.append(group)
        }
        // What lies on the ground.
        var grass: [Placement] = []
        for place in places[afar...] {
            if place.isInFront { grass.append(place); continue }
            guard let repair = place.repair else {
                add(.village, place, place.stage.map(Self.shop) ?? Self.group(place))
                continue
            }
            let isBuilding = place.isBuilding
            add(.village, place, Self.group(repair, !place.mended ? .broken : isBuilding ? .mended : .mover))
            guard isBuilding, let part = village.parts[place.part] else { continue }
            let half = part.size * place.scale / 2
            buildings[repair, default: []].append((SIMD2(place.x, place.y - half.y), half))
            var whole = place
            whole.part = place.part[..<place.part.lastIndex(of: "_")!] + "_whole"
            if story.parts[whole.part] != nil {
                add(.story, whole, Self.group(repair, .whole))
            } else {
                add(.village, place, Self.group(repair, .whole))
            }
        }
        self.runs = runs.map { ($0.set, Stage($0.set == .story ? story : village, $0.places, groups: $0.groups)) }
        self.grass = Stage(village, grass, groups: grass.map(Self.group))
        self.buildings = buildings
    }

    private static func group(_ repair: Repair, _ kind: Kind) -> Int { Repair.allCases.firstIndex(of: repair)! * 5 + kind.rawValue }

    /// What was built over the crack.
    private static let mine = -3
    private static func group(_ always: Placement) -> Int { always.part.hasPrefix("mine_") ? mine : 0 }

    /// 1a2f5c in the light of a lantern.
    private static let dark = SIMD3<Float>(26 * 1.02, 47 * 0.99, 92 * 0.92) / 255

    /// The shop has two looks and no repair, so it goes along with the workshop.
    private static func shop(_ stage: Int) -> Int { -1 - stage }

    /// - Parameter night: how dark the sky behind the village is, from 0 to 1.
    func add(to picture: inout Scenery.Picture, _ view: View, _ time: Float, night: Float = 0, hasMine: Bool = true, behind: (inout Scenery.Picture) -> Void = { _ in },
             state: (Repair) -> State) {
        var shown: Set<Int> = [0, Self.shop(state(.workshop) == .broken ? 0 : 1)]
        if hasMine { shown.insert(Self.mine) }
        for repair in Repair.allCases {
            switch state(repair) {
            case .broken: shown.insert(Self.group(repair, .broken))
            case .mended: shown.formUnion([Self.group(repair, .mended), Self.group(repair, .mover)])
            case .whole: shown.formUnion([Self.group(repair, .whole), Self.group(repair, .mover)])
            }
        }
        // Part of the dark lies behind the far things and part in front, so that the moon and the snow on the mountain still stand out.
        let front = 0.5 * night
        if night > 0 { picture.sky = picture.sky.covered(Self.dark, sky: 1 - (1 - night) / (1 - front), far: front) }
        let first = picture.instances.count
        sky.add(to: &picture, .village, view, time: time, breeze: nil) { shown.contains($0) ? 1 : 0 }
        if night > 0 {
            // All of them as far away as can be, the moon too, so that the dark covers them alike.
            for index in first..<picture.instances.count { picture.instances[index].flags = picture.instances[index].flags & 127 | 127 << PartInstance.distance }
        }
        behind(&picture)
        for run in runs { run.stage.add(to: &picture, run.set, view, time: time, breeze: nil) { shown.contains($0) ? 1 : 0 } }
        grass.add(to: &picture, .village, inFront: true, view, time: time, breeze: nil) { shown.contains($0) ? 1 : 0 }
    }
}

/// Pieces that fly from one place. Their paths depend only on the time, so any moment can be drawn at once.
struct Burst: Sendable {
    enum Kind: Sendable { case dust, rubble, gold }
    var kind: Kind
    var time: Double
    var middle, half: SIMD2<Float>
    var count: Int
    var power: Float = 1

    func add(to list: inout [PartInstance], _ common: PartSheet, at now: Double) {
        let age = Float(now - time)
        guard age > 0, age < 3 else { return }
        let seed = Int(time * 100) + Int(middle.x * 31)
        for i in 0..<count {
            func any(_ salt: Int, _ low: Float, _ high: Float) -> Float { mix(low, high, roll(seed + i * 17, salt)) }
            var place = middle + half * SIMD2(any(1, -1, 1), any(2, -1, 1))
            let life: Float, part: String, scale: Float
            switch kind {
            case .dust:
                life = any(3, 1.0, 2.0)
                let far = 1 - exp(-3 * age)
                place = SIMD2(place.x + any(4, -1, 1) * far * power, middle.y + half.y - 0.1 - any(5, 0.1, 0.8) * far * power)
                (part, scale) = ("puff_\(1 + i % 3)", any(6, 0.35, 0.75) * (0.5 + 0.7 * min(age * 2, 1)) * min(1, (life - age) * 2.5))
            case .rubble:
                life = any(3, 0.6, 1.1)
                place += SIMD2(any(4, -2.6, 2.6), any(5, -5, -1.5)) * power * age + SIMD2(0, 7 * age * age)
                (part, scale) = ("chip_\(1 + i % 4)", any(6, 0.25, 0.5) * min(1, (life - age) * 5))
            case .gold:
                life = any(3, 0.9, 2.4)
                place += SIMD2(any(4, -0.6, 0.6), any(5, -2.4, -0.5)) * power * (1 - exp(-1.4 * age))
                (part, scale) = (i % 3 == 0 ? "piece_gold" : "glint", any(6, 0.25, 0.6) * min(1, age * 6) * min(1, (life - age) * 2))
            }
            guard age < life, scale > 0.01, let shape = common.parts[part] else { continue }
            list.append(PartInstance(shape, common, at: place, scale: scale, angle: any(7, -3, 3) + any(8, -3, 3) * age))
        }
    }
}
