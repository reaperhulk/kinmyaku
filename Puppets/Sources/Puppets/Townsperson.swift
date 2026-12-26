import GameCore

/// Anybody who can be met on the street.
public enum Townsperson: Sendable, Hashable, CaseIterable {
    /// Comes back when a building is mended, and looks after it.
    case keeper(Repair)
    /// Everybody else.
    case neighbour(Neighbour)

    public static let allCases = Repair.allCases.map(Townsperson.keeper) + Neighbour.allCases.map(Townsperson.neighbour)
    var index: Int { Self.allCases.firstIndex(of: self)! }

    public var name: String {
        switch self { case .keeper(let repair): repair.villager; case .neighbour(let one): one.name }
    }

    /// A word for file names, such as the sounds of their work.
    public var id: String {
        switch self { case .keeper(let repair): repair.rawValue; case .neighbour(let one): one.rawValue }
    }

    /// Which of the wordless voices speaks for them: elder, man, woman or child.
    public var voice: String { look.face == .child ? "child" : look.wrinkles ? "elder" : look.lashes ? "woman" : "man" }

    public func isHere(_ repairs: Set<Repair>) -> Bool {
        switch self {
        case .keeper(let repair): repairs.contains(repair)
        case .neighbour(let one): repairs.count >= one.repairs
        }
    }

    var look: VillagerLook {
        switch self { case .keeper(let repair): repair.look; case .neighbour(let one): one.look }
    }
    var workplace: (x: Double, facing: Double) {
        switch self { case .keeper(let repair): repair.workplace; case .neighbour(let one): (one.place, 1) }
    }
    var stroke: (period: Double, at: Double) {
        switch self { case .keeper(let repair): repair.stroke; case .neighbour(let one): one.stroke }
    }
    var laidDown: (tool: Placement, second: Placement?) {
        switch self { case .keeper(let repair): repair.laidDown; case .neighbour(let one): one.laidDown }
    }
    func task(_ t: Double) -> Task {
        switch self { case .keeper(let repair): repair.task(t); case .neighbour(let one): one.task(t) }
    }
}

/// People who do not belong to one of the buildings. Four of them never left. The others come when they hear that the
/// village is being mended.
public enum Neighbour: String, Sendable, Hashable, CaseIterable {
    case shopkeeper, oldMiner, oilGirl, whittler
    case kendamaBoy, mother, noodleCook, bubbleGirl, painter, teaSeller, fiddler, florist, umbrellaMaker

    public var name: String {
        switch self {
        case .shopkeeper: "Kiku"
        case .oldMiner: "Yasu"
        case .oilGirl: "Mio"
        case .whittler: "Toku"
        case .kendamaBoy: "Kota"
        case .mother: "Chie"
        case .noodleCook: "Bunta"
        case .bubbleGirl: "Suzu"
        case .painter: "Ren"
        case .teaSeller: "Amina"
        case .fiddler: "Eoin"
        case .florist: "Hana"
        case .umbrellaMaker: "Wen"
        }
    }

    /// How many buildings have to be mended before they come.
    public var repairs: Int {
        switch self {
        case .shopkeeper, .oldMiner, .oilGirl, .whittler: 0
        case .kendamaBoy: 2
        case .mother: 4
        case .noodleCook: 6
        case .bubbleGirl: 8
        case .painter: 10
        case .teaSeller: 12
        case .fiddler: 14
        case .florist: 16
        case .umbrellaMaker: 18
        }
    }

    /// Where they stay on the street, in tiles: in the gaps between the houses, clear of the stalls of the festival.
    var place: Double {
        switch self {
        case .fiddler: -29.5
        case .painter: -26.1
        case .florist: -10.8
        case .mother: -9.3
        case .noodleCook: -3.6
        case .teaSeller: 0.3
        case .whittler: 4.75
        case .shopkeeper: 7.1
        case .oldMiner: 13.45
        case .oilGirl: 16.0
        case .kendamaBoy: 27.2
        case .umbrellaMaker: 38.3
        case .bubbleGirl: 59.2
        }
    }

    var look: VillagerLook {
        switch self {
        // Never closed the shop, not for one day.
        case .shopkeeper: VillagerLook(
            height: 0.97, girth: 1.12, face: .round, hair: .topBun, hairInk: .bear2, hairShine: .ginger, cover: .band(.mustard), lashes: true, cloth: .pine,
            pattern: .checks(.moss), trim: .mustard, sash: .sash, apron: .trim, sleeve: .rolled, legs: .trousers2, shoe: .sandal, stance: .hip)
        // Went down every day for fifty years, and now looks after the way in.
        case .oldMiner: VillagerLook(
            height: 0.98, girth: 1.12, stoop: 0.06, face: .broad, hair: .fringe, hairInk: .white, hairShine: .silver, cover: .cap(.wood2), beard: .full, wrinkles: true,
            cloth: .trousers, trim: .paperOut, sash: .bear, sleeve: .rolled, legs: .wood2, shoe: .boot, sits: true)
        // Has oiled a lift that does not move, every day since it stopped.
        case .oilGirl: VillagerLook(
            height: 0.72, head: 1.18, face: .child, hair: .bob, hairInk: .hair, hairShine: .streak, cover: .band(.sash), cloth: .coat, trim: .gold, sash: .mustard,
            sleeve: .rolled, legs: .wood2, shoe: .boot, thanks: .jump, stride: 0.46, pace: 0.85)
        // Stayed for the view, he says.
        case .whittler: VillagerLook(
            height: 0.93, girth: 0.94, stoop: 0.12, face: .long, hair: .none, hairInk: .white, hairShine: .silver, cover: .straw, beard: .long, wrinkles: true, cloth: .tan, pattern: .stripes(.wood),
            trim: .trim, sash: .pine, sleeve: .short, legs: .trousers, shoe: .sandal, sits: true)
        case .kendamaBoy: VillagerLook(
            height: 0.70, head: 1.2, face: .child, hair: .short, hairInk: .hair, hairShine: .streak, cloth: .mustard, pattern: .stripes(.ginger),
            trim: .coat, sash: .coat, legs: .trousers2, shoe: .sandal, thanks: .jump, stride: 0.45, pace: 0.9)
        case .mother: VillagerLook(
            height: 0.99, face: .soft, hair: .bun, hairInk: .hair, hairShine: .coat, lashes: true, garment: .robe, cloth: .opal, pattern: .dots(.white),
            trim: .teal, sash: .rose, sleeve: .long, shoe: .sandal, carriesBaby: true, stride: 0.44, pace: 0.5)
        case .noodleCook: VillagerLook(
            height: 1.03, girth: 1.3, head: 1.03, face: .broad, hair: .short, hairInk: .hair, cover: .band(.white), beard: .stubble, cloth: .white,
            pattern: .plain, trim: .sash, sash: .coat, apron: .coat, sleeve: .rolled, legs: .trousers2, shoe: .boot, stance: .hip)
        case .bubbleGirl: VillagerLook(
            height: 0.64, head: 1.24, face: .child, hair: .topBun, hairInk: .bear2, hairShine: .ginger, garment: .robe, cloth: .rose, pattern: .dots(.cream),
            trim: .cream, sash: .teal, sleeve: .short, shoe: .sandal, thanks: .jump, stride: 0.36, pace: 0.7)
        // Paints the same mountain every day, and it is never the same.
        case .painter: VillagerLook(
            height: 1.07, girth: 0.86, face: .long, hair: .longTied, hairInk: .wood2, hairShine: .silver, cover: .cap(.plum), beard: .moustache, cloth: .trim,
            pattern: .dots(.teal), trim: .plum, sash: .plum, sleeve: .rolled, legs: .indigo, shoe: .boot, stance: .behind)
        // Came from Morocco with a teapot, looking for the end of the road.
        case .teaSeller: VillagerLook(
            height: 1.01, girth: 1.05, face: .soft, skin: .umber, shade: .umber2, hair: .bun, hairInk: .hair, hairShine: .plum, cover: .scarf(.mustard), lashes: true,
            garment: .robe, cloth: .indigo, pattern: .stars(.trim), trim: .gold, sash: .gold, sleeve: .long, shoe: .sandal, thanks: .heart, stride: 0.5, pace: 0.6)
        // Came from Ireland for one evening, and missed the boat on purpose.
        case .fiddler: VillagerLook(
            height: 1.05, face: .soft, skin: .fair, shade: .skin2, hair: .swept, hairInk: .ginger, hairShine: .ginger2, cover: .cap(.moss), beard: .full, cloth: .pine,
            pattern: .checks(.moss), trim: .cream, sash: .bear2, sleeve: .rolled, legs: .bear2, shoe: .boot, thanks: .heart, stride: 0.66, pace: 0.8)
        case .florist: VillagerLook(
            height: 0.94, girth: 1.02, face: .round, skin: .olive, shade: .olive2, hair: .curls, hairInk: .bear2, hairShine: .bear, cover: .spots(.rose), lashes: true,
            cloth: .plum, pattern: .plain, trim: .rose, sash: .moss, apron: .moss, sleeve: .rolled, legs: .coat2, shoe: .boot, thanks: .heart)
        case .umbrellaMaker: VillagerLook(
            height: 0.96, girth: 0.92, stoop: 0.08, face: .long, hair: .swept, hairInk: .silver, hairShine: .white, beard: .moustache, wrinkles: true, garment: .hakama,
            cloth: .teal, pattern: .waves(.trim), trim: .trim, sash: .plum, sleeve: .rolled, legs: .coat2, shoe: .sandal, stance: .folded, stride: 0.48, pace: 0.5)
        }
    }
}
