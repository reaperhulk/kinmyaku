import Foundation

/// The miner's drawings, after `heroine()` in Art/styles/draw.py, cut at the joints.
/// An adult about five and a half heads tall. Body pieces have their origin between the feet.
/// Head pieces use the coordinates of draw.py and have their origin at the neck.
enum MinerArt {
    /// Heights of the main joints.
    static let hips = -214.0, waist = -254.0, neck = -332.0
    static let ballOfFoot = 30.0, sole = 24.0

    static let headScale = 0.63
    private static let headOrigin = Point(226, 166)
    static func onHead(_ x: Double, _ y: Double) -> Point { (Point(x, y) - headOrigin) * headScale }
    private static func head(_ path: String) -> Shape { Shape(path, origin: headOrigin, scale: headScale) }
    private static func headLine(_ path: String) -> [Point] { outline(path, origin: headOrigin, scale: headScale) }

    static let coat = Shape(
        "M-9,-337C-28,-330 -36,-306 -32,-286C-29,-272 -22,-264 -22,-254C-23,-238 -33,-222 -37,-184"
            + "C-14,-178 14,-178 37,-185C36,-216 26,-238 24,-254C25,-268 35,-280 34,-296C32,-312 22,-326 12,-337Z")
    static let hem = Shape("M-36,-193C-14,-187 14,-187 36,-194L37,-185C14,-178 -14,-178 -37,-184Z")
    static let collar = Shape("M0,-338C9,-318 16,-292 13,-256L23,-255C30,-288 25,-316 12,-338Z")
    static let coatEdge = Shape("M12,-244C16,-226 20,-206 21,-183L30,-184C29,-206 26,-226 22,-244Z")
    static let sash = Shape("M-24,-264C-8,-259 10,-259 25,-265L27,-243C10,-237 -10,-237 -25,-242Z")
    static let strap = outline("M-24,-322C-6,-318 10,-300 14,-276")
    static let basket = Shape(
        "M-34,-318C-34,-296 -32,-262 -30,-238C-44,-232 -62,-234 -74,-242C-80,-268 -82,-292 -80,-312C-66,-306 -48,-308 -34,-318Z")
    static let weave = [-292, -274, -256].map { outline("M-80,\($0)C-66,\($0 + 8) -48,\($0 + 8) -33,\($0)") }
    /// Lumps of ore showing over the basket's rim, in the order they appear as it fills.
    static let load = [Point(-60, -317), Point(-46, -320), Point(-72, -317), Point(-54, -329), Point(-66, -328)]

    static let neckSkin = Shape("M-10,-352L-11,-326C-3,-318 8,-320 13,-330L11,-352Z")
    static let neckLines = [[Point(-10, -352), Point(-11, -326)], [Point(11, -352), Point(13, -330)]]
    static let face = head(
        "M206,96C206,70 230,62 252,66C270,73 276,92 278,108C281,114 285,119 283,124C282,128 278,127 277,131"
            + "C279,135 279,138 276,141C278,150 270,161 258,162C234,160 212,140 206,112Z")
    static let cap = head(
        "M282,96C284,62 256,36 220,38C178,40 158,76 156,118C156,132 160,146 170,154C190,164 206,160 213,144"
            + "C206,128 212,110 226,97C242,100 254,94 260,82C266,90 274,96 282,96Z")
    static let capLine = headLine(
        "M157,118C158,76 178,40 220,38C256,36 284,62 282,96C274,96 266,90 260,82C254,94 242,100 226,97C212,110 206,128 213,144")
    static let parting = headLine("M202,108C198,130 197,148 190,162")
    static let headband = [onHead(192, 58), onHead(220, 68), onHead(252, 70), onHead(281, 84)]
    static let headbandEdges = ribbon(smooth(headband), width: { _ in 6.5 })

    static let blush = ellipse(onHead(246, 138), 6, 3.4)
    static let eye = onHead(257, 113)
    static let lid = headLine("M242,114C246,103 262,100 271,109")
    static let shut = headLine("M243,112C249,119 261,119 270,112")
    static let happy = headLine("M243,116C250,106 262,106 270,115")
    static let brow = headLine("M242,96C250,89 262,89 271,94")
    static let smile = headLine("M260,146C265,150 270,150 275,145")
    static let firm = headLine("M262,147C267,146 272,146 275,146")
    static let open = head("M262,144C266,143 272,143 276,144C276,152 264,154 262,144Z")

    /// Ankle at 0,0 and the sole at y 24.
    static let foot = Shape("M-14,-20C-16,-4 -17,8 -16,24L49,24C49,14 42,9 30,7C20,4 15,-6 13,-20Z")
    static let soleLine = [Point(-15, 16), Point(48, 17)]

    /// The pickaxe's handle runs along x from the leading hand.
    static let handle = Shape("M-84,-5.5L126,-4.5L126,4.5L-84,5.5Z")
    static let pickHead = Shape(outline("M-82,26C-54,-16 54,-16 82,26C38,5 -38,5 -82,26Z").map { Point(124 - $0.y, $0.x) })
    static let pickCollar = Shape("M107,-10L127,-10L127,10L107,10Z")
    static let pickTip = Point(98, 82)
    static let secondGrip = Point(-58, 0)

    static let lanternScale = 0.34
    static let lanternPaper = Shape("M-30,-68C-66,-48 -66,48 -30,68L30,68C66,48 66,-48 30,-68Z")
    static let lanternCore = Shape("M-14,-68C-32,-40 -32,40 -14,68L14,68C32,40 32,-40 14,-68Z")
    static let lanternTop = Shape("M-32,-78L32,-78L34,-64L-34,-64Z")
    static let lanternFoot = Shape("M-34,64L34,64L32,78L-32,78Z")
    static let lanternRibs = (-3...3).map { i -> [Point] in
        let y = Double(i) * 17, w = 57 - 1.45 * Double(i * i)
        return [Point(-w, y), Point(0, y + 6), Point(w, y)]
    }

    /// Purple streaks painted on the crown, as the edges of bands.
    static let crownStreaks: [(edges: [Point], ink: Ink)] = {
        func streak(_ a: Point, _ b: Point, _ c: Point, _ d: Point, _ width: Double, _ ink: Ink) -> (edges: [Point], ink: Ink) {
            let line = (0..<12).map { i -> Point in
                let t = Double(i) / 11, u = 1 - t
                let p = a * (u * u * u) + b * (3 * u * u * t) + c * (3 * u * t * t) + d * (t * t * t)
                return onHead(p.x, p.y)
            }
            return (ribbon(line, width: { width * headScale * pow(sin(.pi * ($0 * 0.93 + 0.05)), 0.7) }), ink)
        }
        return [
            streak(Point(226, 44), Point(190, 58), Point(168, 98), Point(166, 186), 12, .streak),
            streak(Point(244, 42), Point(272, 54), Point(278, 74), Point(280, 90), 9, .streak),
            streak(Point(236, 50), Point(214, 64), Point(198, 92), Point(190, 176), 11, .streak),
            streak(Point(214, 44), Point(184, 58), Point(172, 100), Point(178, 186), 6, .streak2),
            streak(Point(256, 48), Point(266, 58), Point(271, 70), Point(271, 84), 5, .streak2),
            streak(Point(196, 48), Point(170, 70), Point(160, 100), Point(158, 170), 7, .streak),
        ]
    }()

    /// Where a lock of hair grows, how it falls, and the streaks along it.
    struct Lock {
        struct Streak { let shift: Double, width: Double, from: Double, to: Double, ink: Ink }
        let root: Point, length: Double, from: Double, to: Double, width: Double
        let streaks: [Streak]
    }
    /// Lengths reach a little past the shoulders. Change them all together to change the haircut.
    static let locks: [Lock] = {
        let one = [Lock.Streak(shift: 0.18, width: 5.5, from: 0, to: 0.95, ink: .streak), .init(shift: -0.26, width: 3.4, from: 0.1, to: 0.85, ink: .streak)]
        let two = [Lock.Streak(shift: 0.10, width: 6.5, from: 0, to: 0.97, ink: .streak), .init(shift: -0.24, width: 3.2, from: 0.05, to: 0.8, ink: .streak2)]
        let three = [Lock.Streak(shift: -0.12, width: 5, from: 0, to: 0.9, ink: .streak)]
        return [
            Lock(root: onHead(172, 84), length: 104, from: 126, to: 90, width: 27, streaks: two),
            Lock(root: onHead(166, 104), length: 100, from: 112, to: 86, width: 28, streaks: three),
            Lock(root: onHead(176, 126), length: 88, from: 100, to: 84, width: 26, streaks: one),
            Lock(root: onHead(168, 80), length: 98, from: 132, to: 93, width: 25, streaks: one),
            Lock(root: onHead(164, 100), length: 92, from: 116, to: 89, width: 26, streaks: two),
            Lock(root: onHead(168, 122), length: 80, from: 104, to: 86, width: 25, streaks: three),
            Lock(root: onHead(178, 138), length: 68, from: 96, to: 84, width: 22, streaks: two),
            Lock(root: onHead(192, 146), length: 58, from: 90, to: 82, width: 17, streaks: three),
        ]
    }()
    /// The first locks hang behind the body and the rest in front of the coat.
    static let locksBehind = 3
}
