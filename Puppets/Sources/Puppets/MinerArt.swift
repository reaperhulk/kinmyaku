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
    /// The cloth that holds Finn, over the shoulder and round the waist.
    static let shoulderTie = outline("M-40,-312C-26,-330 0,-332 12,-308C18,-292 18,-276 12,-262")
    static let waistTie = outline("M-40,-262C-20,-254 10,-252 32,-258")
    static let basket = Shape(
        "M-34,-318C-34,-296 -32,-262 -30,-238C-44,-232 -62,-234 -74,-242C-80,-268 -82,-292 -80,-312C-66,-306 -48,-308 -34,-318Z")
    static let weave = [-292, -274, -256].map { outline("M-80,\($0)C-66,\($0 + 8) -48,\($0 + 8) -33,\($0)") }
    /// Lumps of ore showing over the basket's rim, in the order they appear as it fills.
    static let load = [Point(-60, -317), Point(-46, -320), Point(-72, -317), Point(-54, -329), Point(-66, -328)]

    static let neckSkin = Shape("M-10,-352L-11,-326C-3,-318 8,-320 13,-330L11,-352Z")
    static let neckLines = [[Point(-10, -352), Point(-11, -326)], [Point(11, -352), Point(13, -330)]]
    static let face = head(
        "M206,104C202,72 226,52 250,53C270,56 277,84 278,108C281,114 285,119 283,124C282,128 278,127 277,131"
            + "C279,135 279,138 276,142C277,152 269,163 256,164C234,163 212,144 206,112Z")
    /// Full hair, parted and swept back so that the whole forehead shows.
    static let cap = head(
        "M274,66C268,36 240,22 210,26C168,32 144,70 143,116C142,140 148,160 164,168C186,176 204,168 212,152"
            + "C205,136 206,118 215,104C222,92 226,78 240,70C250,64 262,62 274,66Z")
    static let capLine = Array(headLine(
        "M144,122C143,74 168,32 210,26C240,22 268,36 274,66C262,62 250,64 240,70C226,78 222,92 215,104C206,118 205,136 212,152").dropFirst(4).dropLast(2))
    static let parting = headLine("M246,30C240,42 239,54 242,68")
    /// The band is tied over the crown, behind the hairline.
    static let headband = [onHead(150, 88), onHead(178, 62), onHead(216, 47), onHead(262, 42)]
    static let headbandEdges = ribbon(smooth(headband), width: { _ in 6.5 })

    static let blush = ellipse(onHead(246, 138), 6, 3.4)
    static let eye = onHead(257, 113)
    static let lid = headLine("M242,114C246,103 262,100 271,109")
    static let shut = headLine("M243,112C249,119 261,119 270,112")
    static let happy = headLine("M243,116C250,106 262,106 270,115")
    static let brow = headLine("M243,98C251,92 262,91 271,96")
    static let smile = head("M247,138C256,144 268,144 278,137C279,149 270,157 262,156C253,155 248,147 247,138Z")
    static let teeth = head("M250,141C258,145.5 268,145.5 276.5,140.5C275,147 269,149.5 263,149.5C257,149 252,146 250,141Z")
    static let firm = headLine("M262,147C267,146 272,146 275,146")
    static let open = head("M262,144C266,143 272,143 276,144C276,152 264,154 262,144Z")

    /// Ankle at 0,0 and the sole at y 24.
    static let foot = Shape("M-14,-20C-16,-4 -17,8 -16,24L49,24C49,14 42,9 30,7C20,4 15,-6 13,-20Z")
    /// Drawn in place of the boot when they sit with their feet in a bath.
    static let bareFoot = Shape("M-9,-20C-10,-7 -15,3 -14,13C-13,20 -6,21 3,20C12,18 22,21 38,22C46,22 47,14 40,11C28,8 14,2 10,-20Z")
    static let toes = [[Point(36, 13), Point(34, 18)], [Point(31, 12), Point(29.5, 17)]]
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

    /// Colour painted on the crown, as the edges of bands. The roots stay dark.
    static let crownStreaks: [(edges: [Point], ink: Ink)] = {
        func streak(_ a: Point, _ b: Point, _ c: Point, _ d: Point, _ width: Double, _ ink: Ink) -> (edges: [Point], ink: Ink) {
            let line = (0..<14).map { i -> Point in
                let t = Double(i) / 13, u = 1 - t
                let p = a * (u * u * u) + b * (3 * u * u * t) + c * (3 * u * t * t) + d * (t * t * t)
                return onHead(p.x, p.y)
            }
            // Roots start wide at the parting. Lights swell in the middle.
            let swell = ink == .hair ? { (t: Double) in (1 - t) * min(1, 0.15 + t * 7) } : { (t: Double) in pow(sin(.pi * (t * 0.96 + 0.02)), 0.8) }
            return (ribbon(line, width: { width * headScale * swell($0) }), ink)
        }
        return [
            streak(Point(190, 36), Point(164, 54), Point(150, 84), Point(147, 128), 22, .hair),
            streak(Point(206, 33), Point(180, 50), Point(164, 82), Point(164, 138), 24, .hair),
            streak(Point(222, 33), Point(196, 54), Point(182, 86), Point(182, 142), 24, .hair),
            streak(Point(238, 34), Point(214, 56), Point(200, 88), Point(200, 146), 24, .hair),
            streak(Point(254, 38), Point(236, 56), Point(222, 78), Point(208, 124), 24, .hair),
            streak(Point(236, 40), Point(248, 44), Point(256, 52), Point(262, 66), 22, .hair),
            streak(Point(190, 48), Point(166, 72), Point(152, 108), Point(160, 168), 9, .streak),
            streak(Point(212, 50), Point(184, 74), Point(170, 114), Point(180, 172), 10, .streak),
            streak(Point(234, 54), Point(206, 80), Point(194, 116), Point(200, 166), 8, .streak),
            streak(Point(204, 56), Point(180, 80), Point(166, 118), Point(170, 164), 4, .streak2),
            streak(Point(250, 60), Point(230, 74), Point(218, 92), Point(208, 126), 4, .streak2),
        ]
    }()

    /// Where a lock of hair grows, how it falls, and how it waves.
    struct Lock {
        let root: Point, length: Double, from: Double, to: Double, width: Double
        /// How far the wave swings, how many times, and where it starts.
        let wave: Double, turns: Double, phase: Double
        /// How far down the dark root reaches, from 0 to 1.
        let dark: Double
    }
    /// Lengths reach the upper chest. Change them all together to change the haircut.
    static let locks: [Lock] = [
        // Behind the body.
        Lock(root: onHead(170, 82), length: 112, from: 122, to: 86, width: 38, wave: 7, turns: 1.6, phase: 0.2, dark: 0.30),
        Lock(root: onHead(178, 100), length: 114, from: 104, to: 84, width: 38, wave: 7, turns: 1.5, phase: 2.0, dark: 0.55),
        Lock(root: onHead(192, 126), length: 100, from: 90, to: 80, width: 34, wave: 6, turns: 1.4, phase: 4.0, dark: 0.75),
        // In front of the coat.
        Lock(root: onHead(166, 78), length: 104, from: 126, to: 92, width: 32, wave: 7.5, turns: 1.7, phase: 1.1, dark: 0.24),
        Lock(root: onHead(166, 100), length: 104, from: 110, to: 88, width: 33, wave: 8, turns: 1.6, phase: 3.0, dark: 0.22),
        Lock(root: onHead(174, 116), length: 102, from: 100, to: 85, width: 33, wave: 7.5, turns: 1.6, phase: 5.0, dark: 0.26),
        Lock(root: onHead(186, 126), length: 95, from: 95, to: 83, width: 30, wave: 7, turns: 1.5, phase: 0.6, dark: 0.22),
        Lock(root: onHead(200, 128), length: 86, from: 92, to: 81, width: 24, wave: 6, turns: 1.5, phase: 2.4, dark: 0.18),
        // On the far side of her face, over the far shoulder.
        Lock(root: onHead(234, 134), length: 72, from: 82, to: 92, width: 23, wave: 5, turns: 1.4, phase: 3.6, dark: 0.5),
    ]
    static let locksBehind = 0..<3, locksInFront = 3..<8, lockBeyond = 8..<9
}
