import GameCore

/// How a villager is built and dressed. The drawings are in VillagerDrawing.swift.
struct VillagerLook: Sendable {
    enum Face: Sendable { case soft, round, long, broad, child }
    enum Hair: Sendable { case none, short, bob, bun, topBun, pigtails, ponytail, longTied, curls, fringe, swept }
    enum Cover: Sendable, Equatable { case none, band(Ink), scarf(Ink), straw, cap(Ink), towel, spots(Ink) }
    enum Beard: Sendable { case none, moustache, full, long, stubble }
    enum Garment: Sendable { case jacket, robe, hakama }
    enum Pattern: Sendable { case plain, stripes(Ink), dots(Ink), checks(Ink), waves(Ink), stars(Ink) }
    enum Sleeve: Sendable { case long, short, rolled }
    enum Shoe: Sendable { case boot, sandal, tabi }
    /// What the arms do when there is nothing to do.
    enum Stance: Sendable { case easy, folded, behind, hip }
    enum Thanks: Sendable { case bow, heart, jump }

    var height = 1.0
    var girth = 1.0
    var head = 1.0
    /// Leans the back forward, in radians.
    var stoop = 0.0
    var face = Face.soft
    var skin = Ink.skin, shade = Ink.skin2
    var hair = Hair.short, hairInk = Ink.hair, hairShine = Ink.streak
    var cover = Cover.none
    var beard = Beard.none
    var wrinkles = false, glasses = false, lashes = false
    var garment = Garment.jacket, cloth = Ink.coat, pattern = Pattern.plain
    var trim = Ink.trim, sash = Ink.sash
    var apron: Ink?
    var sleeve = Sleeve.short
    var legs = Ink.trousers, shoe = Shoe.tabi
    var stance = Stance.easy
    var thanks = Thanks.bow
    /// In a wheeled chair, or on a crate.
    var rolls = false, sits = false
    var isSeated: Bool { rolls || sits }
    var carriesBaby = false
    /// Tiles for each pair of steps, and tiles a second.
    var stride = 0.62, pace = 0.72
}

extension Repair {
    /// Who comes back when this is mended. Everyone has a trade that belongs to the place.
    public var villager: String {
        switch self {
        case .lanterns: "Hotaru"
        case .workshop: "Genzo"
        case .lift: "Riku"
        case .teahouse: "Ume"
        case .bathhouse: "Tamaki"
        case .forge: "Tetsu"
        case .stampOffice: "Fumi"
        case .assayOffice: "Kinji"
        case .storehouse: "Daikichi"
        case .carpenter: "Nao"
        case .toolmaker: "Sayo"
        case .herbGarden: "Midori"
        case .observatory: "Subaru"
        case .glassworks: "Livia"
        case .pottery: "Haru"
        case .windmill: "Fuku"
        case .fishMarket: "Namie"
        case .boathouse: "Tovo"
        case .pagoda: "Jakuen"
        case .festivalHall: "Kanade"
        case .shrine: "Shizuka"
        }
    }

    /// Where they work on the street, in tiles, and which way they face: a step to the left of the door that they look after.
    /// The doors are in the scene `stands` of the village's parts.json. The lanterns have none, so Hotaru stays near the shop.
    var workplace: (x: Double, facing: Double) {
        switch self {
        case .windmill: (-35.7, 1)
        case .boathouse: (-33.1, 1)
        case .fishMarket: (-23.2, 1)
        case .storehouse: (-15.6, 1)
        case .assayOffice: (-6.75, 1)
        case .stampOffice: (-1.25, 1)
        case .teahouse: (2.15, 1)
        case .lanterns: (6.0, 1)
        case .shrine: (9.0, 1)
        case .lift: (14.5, 1)
        case .workshop: (17.3, 1)
        case .forge: (24.4, 1)
        case .carpenter: (29.4, 1)
        case .toolmaker: (33.9, 1)
        case .pottery: (42.4, 1)
        case .glassworks: (45.2, 1)
        case .herbGarden: (48.0, 1)
        case .bathhouse: (54.55, 1)
        case .observatory: (63.4, 1)
        case .festivalHall: (66.75, 1)
        case .pagoda: (73.4, 1)
        }
    }

    var look: VillagerLook {
        switch self {
        // A girl who lights the street with a pole much longer than she is.
        case .lanterns: VillagerLook(
            height: 0.66, head: 1.22, face: .child, hair: .pigtails, hairInk: .bear2, hairShine: .bear, cloth: .sash, pattern: .dots(.trim),
            trim: .trim, sash: .mustard, legs: .coat2, stance: .easy, thanks: .jump, stride: 0.44, pace: 0.8)
        // An old tinkerer who can mend anything but his own glasses.
        case .workshop: VillagerLook(
            height: 0.96, stoop: 0.07, face: .long, hair: .fringe, hairInk: .silver, hairShine: .white, beard: .moustache, wrinkles: true, glasses: true,
            cloth: .trousers2, trim: .straw, sash: .wood, apron: .tan, sleeve: .rolled, legs: .wood2, stance: .behind, stride: 0.5, pace: 0.55)
        // The lift boy, very proud of the cap.
        case .lift: VillagerLook(
            height: 0.94, girth: 0.9, face: .soft, hair: .short, hairInk: .hair, cover: .cap(.sash), cloth: .coat, pattern: .plain,
            trim: .gold, sash: .trim, legs: .dark, shoe: .boot, stance: .easy)
        // The teahouse grandmother.
        case .teahouse: VillagerLook(
            height: 0.86, girth: 1.08, head: 1.06, stoop: 0.12, face: .round, hair: .bun, hairInk: .white, hairShine: .silver, wrinkles: true, garment: .robe,
            cloth: .plum, pattern: .dots(.rose), sash: .straw, apron: .white, sleeve: .long, shoe: .sandal, stance: .folded, stride: 0.38, pace: 0.42)
        // Keeps the bath, with a folded towel on her head.
        case .bathhouse: VillagerLook(
            height: 1.02, girth: 1.28, face: .round, hair: .topBun, hairInk: .hair, hairShine: .coat, cover: .towel, lashes: true, garment: .robe,
            cloth: .teal, pattern: .waves(.trim), sash: .sash, sleeve: .rolled, shoe: .sandal, stance: .hip, stride: 0.5, pace: 0.62)
        // The smith, as gentle as he is large.
        case .forge: VillagerLook(
            height: 1.14, girth: 1.34, face: .broad, skin: .olive, shade: .olive2, hair: .none, hairInk: .hair, cover: .band(.trim), beard: .full, cloth: .wood2,
            trim: .paperOut, sash: .sash, apron: .bear2, sleeve: .rolled, legs: .trousers2, shoe: .boot, stance: .hip, stride: 0.7, pace: 0.66)
        // Looks after the post and its stamps from a wheeled chair.
        case .stampOffice: VillagerLook(
            height: 0.98, face: .soft, hair: .bob, hairInk: .hair, hairShine: .streak, glasses: true, lashes: true, cloth: .mustard, pattern: .checks(.cream),
            trim: .trim, sash: .coat, sleeve: .long, legs: .plum, shoe: .boot, stance: .folded, rolls: true, pace: 0.6)
        // Weighs everything twice.
        case .assayOffice: VillagerLook(
            height: 1.08, girth: 0.86, stoop: 0.05, face: .long, hair: .swept, hairInk: .paperOut, hairShine: .silver, beard: .long, wrinkles: true, garment: .robe,
            cloth: .pine, pattern: .stripes(.pine2), sash: .gold, sleeve: .long, shoe: .sandal, stance: .behind, stride: 0.5, pace: 0.52)
        // Carries two bales, and offers to carry a third.
        case .storehouse: VillagerLook(
            height: 1.06, girth: 1.42, face: .round, hair: .short, hairInk: .bear2, hairShine: .bear, cover: .band(.sash), beard: .stubble, cloth: .straw,
            pattern: .stripes(.tan), trim: .coat, sash: .coat, sleeve: .rolled, legs: .trousers, stance: .hip, stride: 0.6, pace: 0.6)
        // Builds things and sings while she does.
        case .carpenter: VillagerLook(
            height: 1.03, face: .soft, skin: .olive, shade: .olive2, hair: .ponytail, hairInk: .hair, hairShine: .streak, cover: .band(.trim), lashes: true, cloth: .indigo,
            trim: .trim, sash: .mustard, sleeve: .rolled, legs: .tan, stance: .hip, stride: 0.7, pace: 0.85)
        // Puts the edge on every pick.
        case .toolmaker: VillagerLook(
            height: 0.98, girth: 0.96, face: .long, hair: .topBun, hairInk: .wood2, hairShine: .silver, lashes: true, garment: .hakama,
            cloth: .trim, pattern: .stripes(.steel), trim: .sash, sash: .wood2, sleeve: .rolled, legs: .trousers2, shoe: .sandal, stance: .folded)
        // Knows what every leaf is for.
        case .herbGarden: VillagerLook(
            height: 0.88, stoop: 0.14, face: .round, hair: .bun, hairInk: .silver, hairShine: .white, cover: .straw, wrinkles: true, cloth: .moss,
            pattern: .checks(.pine), trim: .cream, sash: .rose, apron: .straw, sleeve: .short, legs: .plum, stance: .folded, stride: 0.42, pace: 0.45)
        // Up all night with the stars, and a little sleepy.
        case .observatory: VillagerLook(
            height: 1.05, girth: 0.88, face: .soft, hair: .swept, hairInk: .coat2, hairShine: .coat, garment: .hakama, cloth: .indigo, pattern: .stars(.gold),
            trim: .steel, sash: .gold, sleeve: .long, legs: .dark, shoe: .sandal, stance: .behind, stride: 0.6, pace: 0.6)
        // A glassblower from across the sea.
        case .glassworks: VillagerLook(
            height: 1.0, girth: 1.06, face: .soft, skin: .fair, shade: .skin2, hair: .curls, hairInk: .ginger, hairShine: .ginger2, cover: .spots(.teal), lashes: true,
            cloth: .rose, trim: .cream, sash: .teal, apron: .bear, sleeve: .rolled, legs: .trousers2, shoe: .boot, stance: .easy, thanks: .heart)
        // A quiet young potter, with clay to the elbows.
        case .pottery: VillagerLook(
            height: 0.97, girth: 0.94, face: .soft, hair: .bob, hairInk: .bear2, hairShine: .bear, cloth: .paperOut, pattern: .plain,
            trim: .cream, sash: .ginger, apron: .rib, sleeve: .rolled, legs: .coat2, stance: .easy)
        // The miller, white with flour, pounding rice cakes for everyone.
        case .windmill: VillagerLook(
            height: 0.95, girth: 1.4, head: 1.04, face: .round, hair: .short, hairInk: .wood2, cover: .scarf(.white), beard: .moustache, cloth: .cream,
            pattern: .dots(.steel), trim: .teal, sash: .teal, sleeve: .rolled, legs: .paperOut, stance: .hip, stride: 0.5, pace: 0.6)
        // The loudest voice on the street, and the best fish.
        case .fishMarket: VillagerLook(
            height: 0.99, girth: 1.16, face: .broad, hair: .bun, hairInk: .hair, hairShine: .coat, cover: .scarf(.coat), lashes: true, cloth: .coat2,
            pattern: .waves(.opal), trim: .sash, sash: .sash, apron: .teal, sleeve: .rolled, legs: .wood2, shoe: .boot, stance: .hip)
        // A boatbuilder who sailed here from Madagascar and stayed.
        case .boathouse: VillagerLook(
            height: 1.09, girth: 1.08, face: .broad, skin: .umber, shade: .umber2, hair: .curls, hairInk: .hair, hairShine: .coat2, beard: .stubble, cloth: .cream,
            pattern: .stripes(.teal), trim: .mustard, sash: .sash, sleeve: .rolled, legs: .trousers, shoe: .sandal, stance: .easy, thanks: .heart, stride: 0.7, pace: 0.75)
        // The keeper of the pagoda's bells.
        case .pagoda: VillagerLook(
            height: 0.99, girth: 1.1, face: .round, skin: .olive, shade: .olive2, hair: .none, wrinkles: true, garment: .robe, cloth: .ginger2,
            trim: .bear2, sash: .bear2, sleeve: .long, shoe: .sandal, stance: .folded, stride: 0.44, pace: 0.45)
        // Plays the great drum.
        case .festivalHall: VillagerLook(
            height: 1.04, girth: 1.05, face: .soft, hair: .ponytail, hairInk: .hair, hairShine: .plum, cover: .band(.sash), cloth: .sash, pattern: .waves(.trim),
            trim: .dark, sash: .dark, sleeve: .rolled, legs: .trim, stance: .easy, stride: 0.7, pace: 0.85)
        // Keeps the shrine swept for the day the gold runs whole again.
        case .shrine: VillagerLook(
            height: 0.98, girth: 0.92, face: .soft, hair: .longTied, hairInk: .hair, hairShine: .streak, lashes: true, garment: .hakama, cloth: .white,
            trim: .sash, sash: .sash, sleeve: .long, legs: .sash, shoe: .sandal, stance: .folded, stride: 0.5, pace: 0.55)
        }
    }
}
