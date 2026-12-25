import GameCore

/// The hall at the bottom of the mountain, with the great broken bowl. The last repair puts it together.
struct SeamHall: Sendable {
    /// World place of the example scene's zero. The hall is as wide as the mountain, with the bowl in the middle.
    static let offset = SIMD2<Float>(10.4, Float(GroundMap.seamTop) - 2)
    static let top = Float(GroundMap.seamTop)
    static let bottom = Float(GroundMap.seamTop + 8)
    static let bowl = offset + SIMD2(9.6, 6.6)

    let sheet: PartSheet
    private let behind, inFront: Stage
    var stages: [Stage] { [behind, inFront] }
    private let pieces: [(broken: Placement, joined: Placement, part: Part)]
    private let shards: [(Placement, Part)]
    private let whole, light: (Placement, Part)
    private let seams: [(Placement, Part)]
    /// Middle of each pillar, from left to right, and the number of the pillar that each placement belongs to.
    private let pillars: [SIMD2<Float>]
    private let lanterns: [SIMD2<Float>]

    init?(_ sheet: PartSheet?) {
        guard let sheet, let hall = sheet.scenes["the_seam"], let joined = sheet.scenes["the_seam_joined"],
              let sides = sheet.scenes["the_seam_sides"] else { return nil }
        self.sheet = sheet
        func placed(_ placement: Placement) -> (Placement, Part)? {
            guard let part = sheet.parts[placement.part] else { return nil }
            var placement = placement
            placement.x += Self.offset.x
            placement.y += Self.offset.y
            return (placement, part)
        }
        let bowl = hall.filter { $0.piece == "bowl" }.compactMap(placed)
        pieces = zip(bowl.filter { $0.0.part.hasPrefix("great_bowl_") }, joined.compactMap(placed)).map { ($0.0, $1.0, $0.1) }
        shards = bowl.filter { $0.0.part.hasPrefix("shard_") }
        seams = bowl.filter { $0.0.part.hasPrefix("bowl_seam_") }
        guard let whole = bowl.first(where: { $0.0.part == "great_bowl" }),
              let light = bowl.first(where: { $0.0.part == "bowl_light" }),
              pieces.count == 7, seams.count == 7 else { return nil }
        (self.whole, self.light) = (whole, light)

        // The far hall is only seen through the openings in the wall, as in the other caves.
        let still = sides + hall.filter { $0.piece != "bowl" && $0.depth == 1 }
        let columns = Set(still.filter { $0.piece == "pillar" }.map(\.x)).sorted()
        pillars = columns.map { SIMD2($0, 5) + Self.offset }
        lanterns = still.filter { $0.part == "gold_lantern" }.map { SIMD2($0.x, $0.y + 0.9) + Self.offset }
        func stage(_ list: [Placement]) -> Stage {
            Stage(sheet, list, groups: list.map { place in
                guard place.piece == "pillar", let index = columns.firstIndex(of: place.x) else { return 0 }
                return index * 2 + (place.mended ? 2 : 1)
            }, offset: Self.offset)
        }
        let isFloating = { (place: Placement) in ["gold_dust", "paper_crane"].contains { place.part.hasPrefix($0) } }
        behind = stage(still.filter { !isFloating($0) })
        inFront = stage(still.filter(isFloating))
    }

    /// `age` is where the ending is, in seconds. Before it begins everything is broken, and long after it all is mended.
    func addBehind(to picture: inout Scenery.Picture, _ view: View, time: Float, breeze: Breeze, age: Float) {
        let shown = Set([0] + pillars.indices.map { $0 * 2 + (Finale.pillar($0, age) ? 2 : 1) })
        let glow = Finale.light(age)
        picture.batch(.theSeam) { list in
            if glow > 0 { add(light, to: &list, time, opacity: glow * 0.8) }
            behind.add(to: &list, view, time: time, breeze: breeze, where: shown.contains)
            if age < Finale.whole {
                for (index, piece) in pieces.enumerated() {
                    let from = piece.broken.pose(piece.part, time, wind: 0), to = piece.joined.pose(still(piece.part), time, wind: 0)
                    let way = Finale.piece(index, age)
                    let pose = Pose(across: from.across + (to.across - from.across) * way, down: from.down + (to.down - from.down) * way,
                                    origin: from.origin + (to.origin - from.origin) * way)
                    list.append(PartInstance(piece.part, sheet, pose))
                }
                for (index, shard) in shards.enumerated() {
                    // The smallest pieces fly into the bowl and are gone.
                    let way = Finale.piece(index, age)
                    guard way < 0.98 else { continue }
                    var pose = shard.0.pose(shard.1, time, wind: 0)
                    pose.origin += (Self.bowl - pose.origin) * way
                    pose = Pose(across: pose.across * (1 - way), down: pose.down * (1 - way), origin: pose.origin)
                    list.append(PartInstance(shard.1, sheet, pose))
                }
            } else {
                add(whole, to: &list, time)
                for (index, seam) in seams.enumerated() {
                    let shown = Finale.seam(index, age)
                    if shown > 0 { add(seam, to: &list, time, opacity: shown, shines: true) }
                }
            }
        }
        for place in lanterns where view.shows(place, within: 4) {
            picture.glows.append(.init(place: place, radius: 3.4, strength: 0.75))
        }
        for (index, place) in pillars.enumerated() where Finale.pillar(index, age) && view.shows(place, within: 5) {
            picture.glows.append(.init(place: place, radius: 4.6, strength: 0.95))
        }
        let filled: Float = seams.indices.reduce(0) { $0 + Finale.seam($1, age) } / Float(seams.count)
        let warmth: Float = 0.45 + 0.35 * filled + 0.5 * glow
        picture.glows.append(.init(place: Self.bowl, radius: 4 + 4 * glow, strength: warmth))
    }

    func addInFront(to picture: inout Scenery.Picture, _ view: View, time: Float, breeze: Breeze) {
        picture.batch(.theSeam, inFront: true) { inFront.add(to: &$0, view, time: time, breeze: breeze) }
    }

    /// Places that burst with gold between two moments of the ending.
    func sparks(from: Float, to: Float) -> [(middle: SIMD2<Float>, half: SIMD2<Float>)] {
        func passed(_ moment: Float) -> Bool { from < moment && to >= moment }
        var places: [(SIMD2<Float>, SIMD2<Float>)] = passed(Finale.whole) ? [(Self.bowl, SIMD2(2.2, 1.4))] : []
        for (index, seam) in seams.enumerated() where passed(Finale.seamStart(index)) { places.append((SIMD2(seam.0.x, seam.0.y), SIMD2(0.8, 0.6))) }
        for (index, pillar) in pillars.enumerated() where passed(Finale.pillarStart(index)) { places.append((pillar + SIMD2(0, 2.4), SIMD2(1.1, 2.4))) }
        return places
    }

    private func still(_ part: Part) -> Part { part.withoutMotion }

    private func add(_ item: (Placement, Part), to list: inout [PartInstance], _ time: Float, opacity: Float = 1, shines: Bool = false) {
        var instance = PartInstance(item.1, sheet, item.0.pose(item.1, time, wind: 0))
        instance.opacity = opacity
        if shines { instance.flags |= PartInstance.shines }
        list.append(instance)
    }
}

/// When each part of the ending happens, in seconds. They land on the music: a chord as the pieces meet, a note for
/// each seam, and the last chord just after the light has risen.
public enum Finale {
    static let whole: Float = 5.9
    /// The moment the pieces have become one bowl, still with dark cracks.
    public static let joined = whole
    /// The light has risen, and the message can be read.
    public static let end: Float = 11.9

    private static func ease(_ age: Float, _ start: Float, _ length: Float) -> Float {
        let part = min(max((age - start) / length, 0), 1)
        return part * part * (3 - 2 * part)
    }

    static func piece(_ index: Int, _ age: Float) -> Float { ease(age, 2.6 + 0.28 * Float(index), 1.6) }
    static func seamStart(_ index: Int) -> Float { 9.1 + 0.4 * Float(index) }
    static func seam(_ index: Int, _ age: Float) -> Float { ease(age, seamStart(index), 0.35) }
    static func pillarStart(_ index: Int) -> Float { 6.7 + 0.45 * Float(index) }
    static func pillar(_ index: Int, _ age: Float) -> Bool { age >= pillarStart(index) }
    static func light(_ age: Float) -> Float { ease(age, 10.7, 1.2) }

    /// Where the eye is, and how many tiles it takes in from side to side: close to the bowl, then the whole hall.
    public static func camera(_ age: Float) -> (middle: SIMD2<Float>, across: Float) {
        let back = ease(age, 5.9, 3)
        return (SeamHall.bowl - SIMD2(0, 0.6 + 0.3 * back), 7.6 + 5.4 * back)
    }

    /// Nothing in the hall changes after this.
    public static let watched: Double = 13

    /// Where the miner stands to watch, and where Elara sits.
    public static let heart = SeamHall.bowl
    public static let watcher = SIMD2<Float>(SeamHall.offset.x + 6.3, SeamHall.bottom)
    public static let cat = SIMD2<Float>(SeamHall.offset.x + 13.2, SeamHall.bottom)
}
