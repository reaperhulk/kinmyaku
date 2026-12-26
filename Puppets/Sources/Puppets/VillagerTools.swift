import Foundation
import GameCore

/// Benches, stands and tools. Everything is drawn beside a villager who works facing right, in the lengths of `Task`.
private enum ToolArt {
    /// A handle along x, from the first hand's grip.
    static func rod(_ from: Double, _ to: Double, _ width: Double) -> Shape {
        Shape([Point(from, -width / 2), Point(to, -width / 2), Point(to, width / 2), Point(from, width / 2)])
    }
    static let hammer = Shape("M44,-19L62,-19L62,19L44,19Z"), sledge = Shape("M58,-25L88,-25L88,25L58,25Z")
    static let mallet = Shape("M76,-46C92,-49 106,-49 118,-46L118,46C106,49 92,49 76,46Z")
    static let anvil = Shape("M56,-152L128,-152C146,-151 156,-146 160,-140C146,-134 128,-132 120,-124L116,-104L132,-88L132,-78L62,-78L62,-88L78,-104L76,-126L56,-134Z")
    static let anvilFoot = Shape("M54,-78L140,-78L146,0L48,0Z")
    static let saw = Shape("M10,-9L88,-3L90,9L10,16Z"), sawGrip = Shape("M-16,-9L14,-11L14,14L-12,15C-20,8 -20,-2 -16,-9Z")
    static let pickHead = Shape("M-46,2C-24,-14 24,-14 48,2C24,-4 -24,-4 -46,2Z")
    static let can = Shape("M-14,14L30,14L34,58L-18,58Z"), spout = Shape("M30,46L36,32L66,10L74,14L42,50Z")
    static let rose = Shape("M62,4L76,16L70,22L57,10Z")
    static let fish = Shape("M-50,-2C-34,-28 14,-34 44,-10C52,-18 62,-26 72,-28C68,-14 68,-2 74,14C62,12 52,4 44,-2C16,18 -30,18 -50,-2Z")
    static let fishBelly = Shape("M-48,0C-28,18 16,17 42,-1C14,6 -22,8 -48,0Z")
    static let bale = Shape("M-46,-24C-52,-14 -52,14 -46,24L46,24C52,14 52,-14 46,-24Z")
    static let broom = Shape("M176,-9L196,-12L264,-34L270,-14L271,8L268,28L196,12L176,9Z")
    static let mortar = Shape("M66,-112L168,-112C166,-78 158,-58 146,-46L154,0L80,0L88,-46C76,-58 68,-78 66,-112Z")
    static let hull = Shape("M66,-96C80,-146 104,-170 142,-174L264,-168C260,-120 250,-86 228,-66L98,-66Z")
    static let bell = Shape("M72,-160C70,-190 82,-204 104,-204C126,-204 138,-190 136,-160L142,-152L66,-152Z")
    static let paper = Shape("M14,-184L52,-184L56,-172L12,-172Z")
}

extension Villager {
    private typealias Art = ToolArt

    /// The things that stand on the ground.
    func drawBench(_ mesh: inout Mesh, _ task: Task, _ yard: @escaping (Point) -> Point) {
        guard case .keeper(let repair) = person else { return drawStand(&mesh, task, yard) }
        let busy = ramp(0.6, 1, engaged)
        func box(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double, _ ink: Ink, line: Double = 0.9) {
            mesh.round([Point(x0, y0), Point(x1, y0), Point(x1, y1), Point(x0, y1)].map(yard), ink, line: line)
        }
        func line(_ points: [Point], _ ink: Ink = .key, _ weight: Double = 0.6) { mesh.stroke(points.map(yard), ink, weight) }
        /// A workbench with splayed legs.
        func table(_ x0: Double, _ x1: Double, _ y: Double, _ ink: Ink = .wood) {
            for (x, out) in [(x0 + 12, -5.0), (x1 - 12, 5)] { mesh.band([Point(x - 5, y + 6), Point(x - 5 + out, 0), Point(x + 5 + out, 0), Point(x + 5, y + 6)].map(yard).quad, .rib, line: 0.8) }
            box(x0 + 10, y * 0.42, x1 - 10, y * 0.42 + 7, .rib, line: 0.7)
            box(x0, y, x1, y + 11, ink)
        }
        func steam(_ at: Point, _ amount: Double) {
            for k in 0..<2 {
                let t = time * 0.45 + Double(k) * 0.5, p = t - t.rounded(.down)
                let wisp = (0...6).map { i -> Point in
                    let f = Double(i) / 6
                    return at + Point(Double(k) * 12 - 6 + 5 * sin(time * 1.6 - f * 5 + Double(k) * 2) * f, -30 * f - 26 * p)
                }
                mesh.band(ribbon(wisp.map(yard), width: { 7 * sin(.pi * $0) * sin(.pi * p) * amount }), .white, line: 0)
            }
        }
        /// Small things that fly from a blow and fall.
        func sparks(_ at: Point, _ ink: Ink, count: Int, speed: Double, size: Double) {
            let t = task.since * 1.6
            guard t < 0.42, busy > 0.9 else { return }
            for k in 0..<count {
                let a = -.pi * (0.10 + 0.80 * (Double(k) + 0.5) / Double(count)), v = speed * (0.7 + 0.3 * sin(Double(k) * 5.1 + worked.rounded(.down)))
                let p = at + Point(cos(a), sin(a)) * v * t + Point(0, 420 * t * t)
                mesh.round(ellipse(p, size * (1 - t * 1.8), size * (1 - t * 1.8), detail: 6).map(yard), ink, line: 0)
            }
        }

        switch repair {
        case .lanterns:
            // A little box of wicks and matches.
            box(70, -30, 108, 0, .wood); line([Point(70, -20), Point(108, -20)])
            // A tall jar to stand the pole in.
            mesh.fill(.kept("M42,-118L60,-118L64,0L38,0Z"), .teal, by: yard); line([Point(41, -96), Point(61, -96)], .trim, 1)
            box(80, -40, 88, -30, .white, line: 0.6); box(92, -38, 100, -30, .sash, line: 0.6)
        case .workshop:
            table(54, 142, -178)
            box(100, -200, 132, -178, .copper); line([Point(108, -200), Point(108, -178)]); line([Point(124, -200), Point(124, -178)])
            // The peg that is being knocked in.
            box(80, -190 + 5 * (1 - min(1, task.since * 3)), 88, -178, .gold, line: 0.6)
            sparks(Point(84, -186), .glowCore, count: 4, speed: 150, size: 3)
        case .lift:
            // A winch: the rope winds round the drum as the handle turns.
            mesh.fill(.kept("M68,-262L88,-262L108,0L48,0Z"), .wood, line: 1, by: yard)
            line([Point(58, -88), Point(98, -88)]); line([Point(62, -44), Point(102, -44)])
            box(62, -272, 94, -260, .wood2)
            let a = atan2(task.tool.at.y + 224, task.tool.at.x - 78)
            mesh.round(ellipse(Point(78, -224), 25, 25, detail: 24).map(yard), .straw)
            for r in [18.0, 11] { mesh.stroke(ellipse(Point(78, -224), r, r, detail: 20).map(yard), .wood, 0.6, closed: true) }
            mesh.band(ribbon([Point(78, -224), Point(78, -224) + Point(cos(a), sin(a)) * length(task.tool.at - Point(78, -224))].map(yard), width: { _ in 8 }), .steel, line: 0.8)
            mesh.round(ellipse(Point(78, -224), 6, 6, detail: 12).map(yard), .gold, line: 0.7)
        case .teahouse:
            table(62, 124, -156)
            mesh.round(ellipse(Point(110, -176), 16, 14).map(yard), .wood2); line([Point(96, -186), Point(104, -204), Point(118, -204), Point(124, -186)], .wood, 1.6)
            steam(Point(110, -192), 1)
        case .bathhouse:
            mesh.fill(.kept("M60,-88L158,-88L150,0L68,0Z"), .apricot, by: yard)
            for x in [78.0, 96, 114, 134] { line([Point(x, -86), Point(lerp(x, 109, 0.12), 0)], .key, 0.45) }
            for y in [-66.0, -20] { line([Point(63, y), Point(155, y)], .wood2, 1.5) }
            mesh.round(ellipse(Point(109, -88), 49, 8, detail: 24).map(yard), .opal)
            let s = sin(2 * .pi * worked / 2.6)
            mesh.stroke(ellipse(Point(92 + 6 * s, -88), 14, 3, detail: 14).map(yard), .white, 0.6, closed: true)
            steam(Point(96, -100), 1.3); steam(Point(126, -100), 1.1)
        case .forge:
            mesh.fill(Art.anvilFoot, .wood, by: yard); line([Point(52, -20), Point(143, -20)], .wood2, 1.6)
            mesh.fill(Art.anvil, .steel, by: yard); line([Point(62, -142), Point(122, -142)], .key, 0.4)
            sparks(Point(104, -164), .glowCore, count: 9, speed: 330, size: 4.4)
        case .stampOffice:
            // A desk that a chair fits under, with the letters.
            box(18, -170, 112, -160, .wood); box(92, -160, 102, 0, .rib)
            mesh.fill(Art.paper, .white, line: 0.7, by: yard)
            box(64, -180, 90, -170, .sash, line: 0.8)
            for k in 0..<3 { box(94, -176 - Double(k) * 6, 112, -170 - Double(k) * 6, k == 1 ? .mustard : .white, line: 0.5) }
            // The print stays on the letter for a while.
            if task.since < 1, busy > 0.5 { mesh.round(ellipse(Point(36, -177), 7, 3.4, detail: 10).map(yard), .sash, line: 0) }
        case .assayOffice:
            table(66, 130, -170)
            // The hook for the scales.
            box(118, -300, 125, -170, .wood, line: 0.8); box(66, -300, 128, -293, .wood, line: 0.8); line([Point(72, -293), Point(72, -281)], .key, 0.9)
            for (k, ink) in [Ink.copper, .silver, .amethyst, .gold].enumerated() {
                let p = Point(78 + 14 * Double(k), -177)
                mesh.round([Point(-7, 6), Point(-5, -4), Point(1, -8), Point(7, -2), Point(6, 6)].map { yard(p + $0) }, ink, line: 0.6)
            }
        case .storehouse:
            for (x, y) in [(84.0, -24.0), (180, -24), (132, -72), (88, -116)] where !(x == 88 && engaged > 2) {
                let p = Placement(x + (x == 88 ? 8 : 0), y)
                drawBale(&mesh) { yard(p($0)) }
            }
        case .carpenter:
            for x in [74.0, 152] { mesh.band(ribbon([Point(x, -160), Point(x - 16, 0)].map(yard), width: { _ in 9 }), .rib, line: 0.8); mesh.band(ribbon([Point(x, -160), Point(x + 16, 0)].map(yard), width: { _ in 9 }), .rib, line: 0.8) }
            box(50, -172, 180, -158, .tan); line([Point(56, -166), Point(174, -165)], .wood, 0.5)
            // Sawdust under the blade.
            mesh.fill(.kept("M64,0C74,-14 92,-16 106,0Z"), .straw, line: 0.6, by: yard)
            for k in 0..<4 { let t = worked * 1.4 + Double(k) * 0.25, p = t - t.rounded(.down); if busy > 0.9 { mesh.round(ellipse(Point(82 + 4 * sin(Double(k) * 9), -156 + 150 * p * p), 2.4, 2.4, detail: 6).map(yard), .straw, line: 0) } }
        case .toolmaker:
            box(56, -168, 146, -112, .steel); box(62, -112, 140, 0, .wood); line([Point(62, -56), Point(140, -56)])
            box(56, -178, 146, -166, .paperOut)
            let s = 14 * sin(2 * .pi * worked / 1.5)
            if busy > 0.9 { for k in 0..<3 { mesh.stroke([Point(84 + s + Double(k) * 14, -181), Point(92 + s + Double(k) * 14, -181)].map(yard), .opal, 0.7) } }
        case .herbGarden:
            table(38, 98, -94)
            for (k, ink) in [Ink.copper, .teal].enumerated() {
                let x = 118 + 44 * Double(k)
                for (j, tilt) in [-0.5, 0, 0.5].enumerated() {
                    let bend = tilt + 0.08 * sin(time * 1.5 + Double(j + k * 2)), tip = Point(x + 34 * sin(bend), -46 - 46 * cos(bend))
                    mesh.band(ribbon([Point(x, -44), lerp(Point(x, -44), tip, 0.5) + Point(3, 0), tip].map(yard), width: { 9 * sin(.pi * (0.15 + 0.8 * $0)) }), .moss, line: 0.6)
                    if j == 1 { mesh.round(ellipse(tip, 7, 7, detail: 10).map(yard), k == 0 ? .rose : .streak2, line: 0.6) }
                }
                mesh.fill(Shape([Point(x - 20, -46), Point(x + 20, -46), Point(x + 14, 0), Point(x - 14, 0)]), ink, by: yard)
            }
            // Water from the can. It starts and stops with the pour.
            let rose = task.tool(Point(70, 14)), pour = 1 - task.since
            if pour > 0.55, busy > 0.9 { for k in 0..<6 {
                let t = time * 1.9 + Double(k) / 6, p = t - t.rounded(.down), from = rose + Point(Double(k % 3) * 3 - 3, 0)
                let at = from + Point(26 * p, (-50 - from.y) * p * p), next = from + Point(26 * (p + 0.06), (-50 - from.y) * (p + 0.06) * (p + 0.06))
                mesh.stroke([at, next].map(yard), .opal, 0.9)
            } }
        case .observatory:
            table(54, 124, -164, .wood2)
            mesh.fill(.kept("M66,-176L118,-176L122,-165L62,-165Z"), .coat2, line: 0.7, by: yard)
            for p in [Point(76, -171), Point(90, -169), Point(104, -172)] { mesh.round(ellipse(p, 2, 1.6, detail: 6).map(yard), .gold, line: 0) }
        case .glassworks:
            // A forked stick for the pipe.
            mesh.fill(.kept("M58,-200L63,-190L68,-200L72,-198L66,-182L67,0L59,0L60,-182L54,-198Z"), .wood, line: 0.8, by: yard)
            // A small stove with an open mouth, where the glass is kept hot.
            mesh.fill(.kept("M112,-116C114,-150 186,-150 188,-116L194,0L106,0Z"), .copper, by: yard)
            mesh.fill(.kept("M128,-20C126,-74 174,-74 172,-20Z"), .glowPaper, line: 0.9, by: yard)
            let f = 1 + 0.10 * sin(time * 7.1) + 0.06 * sin(time * 11.7)
            mesh.fill(.kept("M136,-20C136,-54 164,-54 164,-20Z"), .glowCore, line: 0) { yard(Point($0.x, -20 + ($0.y + 20) * f)) }
            for y in [-92.0, -112] { line([Point(112, y), Point(188, y)], .key, 0.45) }
        case .pottery:
            box(67, -166, 81, -20, .wood); mesh.round(ellipse(Point(74, -20), 38, 10, detail: 20).map(yard), .rib)
            mesh.round(ellipse(Point(74, -172), 40, 9, detail: 20).map(yard), .paperOut)
        case .windmill:
            mesh.fill(Art.mortar, .tan, by: yard); line([Point(72, -84), Point(162, -84)], .wood, 0.7)
            let press = busy * 9 * (1 - ramp(0, 0.45, task.since))
            mesh.round(ellipse(Point(117, -113), 43, 11, detail: 20).map(yard), .wood2, line: 0.7)
            mesh.fill(.kept("M80,-110C84,-134 104,-138 118,-137C134,-137 150,-132 154,-110C140,-104 94,-104 80,-110Z"), .white, line: 0.8) { yard(Point(117 + ($0.x - 117) * (1 + press * 0.008), min($0.y + press, -106))) }
            sparks(Point(117, -128), .white, count: 5, speed: 130, size: 3.4)
        case .fishMarket:
            mesh.fill(.kept("M56,-160L156,-160L148,-124L64,-124Z"), .tan, by: yard); line([Point(60, -142), Point(152, -142)])
            for x in [72.0, 134] { box(x, -124, x + 9, 0, .rib, line: 0.8) }
            for (k, x) in [82.0, 108, 132].enumerated() {
                let tail = 0.12 * sin(time * 2.2 + Double(k)), p = Placement(x, -164, -78)
                mesh.fill(Art.fish, k == 1 ? .rose : .steel, line: 0.7) { yard(p(turned($0 * 0.5, tail))) }
            }
        case .boathouse:
            for x in [114.0, 216] { mesh.fill(Shape([Point(x - 18, 0), Point(x, -72), Point(x + 18, 0)]), .rib, line: 0.8, by: yard) }
            mesh.fill(Art.hull, .sash, by: yard)
            mesh.fill(.kept("M74,-114L253,-108C249,-94 241,-78 228,-66L98,-66C86,-76 78,-94 74,-114Z"), .trim, line: 0.7, by: yard)
            for y in [-146.0, -128] { line([Point(88 + (y + 146) * -0.45, y), Point(260, y + 4)], .key, 0.5) }
            // The pot of paint, on a stool.
            table(36, 78, -124); box(44, -152, 70, -124, .wood2); line([Point(44, -152), Point(70, -152)], .mustard, 1.6)
        case .pagoda:
            table(64, 144, -146, .tartan2)
            // The bell swells a hair as it sings, and rings run out from it.
            let ring = busy > 0.9 ? max(0, 1 - task.since * 1.3) : 0, hum = 1 + 0.02 * ring * sin(time * 60)
            mesh.fill(Art.bell, .gold) { yard(Point(104 + ($0.x - 104) * hum, $0.y)) }
            line([Point(74, -168), Point(134, -168)], .copper, 1); line([Point(80, -186), Point(128, -186)], .copper, 0.7)
            if ring > 0.02 { for k in 0..<2 {
                let r = 44 + 70 * (1 - ring) + Double(k) * 16
                for side in [-0.5, 0.5] { mesh.stroke((0...6).map { i in
                    let a = -.pi / 2 + side * 1.6 + (Double(i) / 6 - 0.5) * 0.8
                    return yard(Point(104, -176) + Point(cos(a), sin(a)) * r)
                }, .gold, 1.1 * ring) }
            } }
        case .festivalHall:
            mesh.fill(.kept("M78,-150L92,-150L70,0L56,0Z"), .wood2, line: 0.9, by: yard); mesh.fill(.kept("M140,-150L154,-150L176,0L162,0Z"), .wood2, line: 0.9, by: yard)
            box(70, -96, 162, -86, .wood2)
            let hit = busy > 0.9 ? 1 - ramp(0, 0.35, task.since) : 0
            func drum(_ p: Point) -> Point { yard(Point(118, -196) + turned(p * (1 + 0.02 * hit * sin(time * 70)), -0.25)) }
            mesh.fill(.kept("M-50,-34C-18,-46 26,-46 56,-34L56,40C26,52 -18,52 -50,40Z"), .sash, by: drum)
            for y in [-30.0, 36] { for x in Swift.stride(from: -40.0, through: 46, by: 14) { mesh.round(ellipse(Point(x, y + (abs(x - 3) < 30 ? (y < 0 ? -6 : 6) : 0)), 2.2, 2.2, detail: 6).map(drum), .gold, line: 0) } }
            mesh.round(ellipse(Point(3, -36), 54, 13, detail: 24).map(drum), .cream)
            mesh.stroke(ellipse(Point(3, -36), 22, 5, detail: 16).map(drum), .sash, 0.9, closed: true)
        case .shrine:
            box(80, -150, 88, 0, .rib, line: 0.8)
            // Leaves that gather in front of the broom, and one that will not stay.
            for (k, p) in [Point(150, -4), Point(166, -7), Point(180, -4), Point(160, -14), Point(173, -14)].enumerated() {
                let stir = busy * 5 * sin(2 * .pi * worked / 2.4 + Double(k)), turn = Placement(p.x + stir, p.y, Double(k) * 47 + stir * 3)
                mesh.fill(.kept("M-9,0C-4,-7 4,-7 10,0C4,6 -4,6 -9,0Z"), k % 2 == 0 ? .ginger2 : .sash, line: 0.5) { yard(turn($0)) }
            }
            let t = time / 6 - (time / 6).rounded(.down), leaf = Placement(210 - 50 * t + 14 * sin(t * 14), -330 * (1 - t) - 4, 60 * sin(t * 11))
            if t < 0.97 { mesh.fill(.kept("M-8,0C-4,-6 4,-6 9,0C4,5 -4,5 -8,0Z"), .ginger2, line: 0.5) { yard(leaf($0)) } }
        }
    }

    private func drawBale(_ mesh: inout Mesh, _ move: @escaping (Point) -> Point) {
        mesh.fill(ToolArt.bale, .straw, by: move)
        for x in [-26.0, 0, 26] { mesh.stroke([Point(x, -24), Point(x + 2, 0), Point(x, 24)].map(move), .wood, 1.4) }
        for y in [-10.0, 6] { mesh.stroke([Point(-46, y), Point(46, y + 2)].map(move), .tan, 0.5) }
    }

    /// What the near hand holds, or both hands.
    func drawTool(_ mesh: inout Mesh, _ task: Task, _ yard: @escaping (Point) -> Point) {
        guard case .keeper(let repair) = person else { return drawBelongings(&mesh, task, yard) }
        let tool = task.tool
        let grip = tool.at, way = Turn(tool.angle)
        func move(_ p: Point) -> Point { yard(grip + way(p)) }
        func rod(_ from: Double, _ to: Double, _ width: Double, _ ink: Ink) { mesh.fill(Art.rod(from, to, width), ink, line: 0.8, by: move) }
        func line(_ points: [Point], _ ink: Ink = .key, _ weight: Double = 0.6) { mesh.stroke(points.map(move), ink, weight) }

        switch repair {
        case .lanterns:
            rod(-46, 196, 6.5, .tan)
            // The flame stays upright, whatever the pole does.
            let tip = tool(Point(200, 0)), f = 1 + 0.12 * sin(time * 9) + 0.08 * sin(time * 14.3), sway = 2 * sin(time * 5)
            for (ink, s) in [(Ink.glowPaper, 1.0), (.glowCore, 0.55)] {
                mesh.fill(.kept("M0,8C-13,4 -11,-10 0,-28C11,-10 13,4 0,8Z"), ink, line: s == 1 ? 0.6 : 0) { yard(tip + Point($0.x * s + sway * max(0, -$0.y) / 24, $0.y * s * f)) }
            }
        case .workshop: rod(-14, 46, 7, .wood); mesh.fill(Art.hammer, .steel, by: move)
        case .lift: mesh.round(ellipse(.zero, 7, 7, detail: 12).map(move), .wood, line: 0.8)
        case .teahouse:
            mesh.fill(.kept("M-36,-4L34,-4L30,6L-32,6Z"), .tartan2, by: move)
            for x in [-20.0, 2, 20] {
                mesh.fill(Shape([Point(x - 7, -17), Point(x + 7, -17), Point(x + 5, -4), Point(x - 5, -4)]), x == 2 ? .opal : .cream, line: 0.7, by: move)
                let t = time * 0.5 + x, p = t - t.rounded(.down)
                let wisp = (0...4).map { i in tool(Point(x, -19)) + Point(3 * sin(time * 2 + Double(i) + x), -Double(i) * 5 - 10 * p) }
                mesh.band(ribbon(wisp.map(yard), width: { 4 * sin(.pi * $0) * sin(.pi * p) }), .white, line: 0)
            }
        case .bathhouse: rod(-16, 150, 7, .tan); mesh.fill(.kept("M150,-15L186,-17L186,17L150,15Z"), .tan, by: move)
        case .forge: rod(-20, 62, 9, .wood); mesh.fill(Art.sledge, .wood2, by: move); line([Point(64, -25), Point(64, 25)], .steel, 0.8)
        case .stampOffice:
            mesh.fill(.kept("M-6,-16C-7,-24 7,-24 6,-16L5,6L-5,6Z"), .wood, line: 0.8, by: move); mesh.fill(.kept("M-11,6L11,6L12,17L-12,17Z"), .wood2, line: 0.8, by: move)
        case .assayOffice:
            rod(-44, 44, 5, .gold); mesh.round(ellipse(.zero, 6, 6, detail: 12).map(move), .gold, line: 0.7)
            for side in [-1.0, 1] {
                // The pans hang straight down.
                let end = tool(Point(side * 42, 0)), sway = 2 * sin(time * 1.7 + side)
                let pan = end + Point(sway, 46)
                mesh.stroke([pan + Point(-15, 0), end, pan + Point(15, 0)].map(yard), .key, 0.5)
                mesh.round([Point(-17, 0), Point(17, 0), Point(9, 8), Point(-9, 8)].map { yard(pan + $0) }, .gold, line: 0.8)
                let ink: Ink = side < 0 ? .amethyst : .steel
                mesh.round([Point(-7, 0), Point(-5, -9), Point(2, -11), Point(7, -4), Point(7, 0)].map { yard(pan + $0) }, ink, line: 0.6)
            }
        case .storehouse: drawBale(&mesh, move)
        case .carpenter: mesh.fill(Art.saw, .steel, line: 0.8, by: move); mesh.fill(Art.sawGrip, .wood, by: move)
            line((0...12).map { i -> Point in
                let along = Double(i) * 6, tooth = i % 2 == 0 ? 15.0 : 19
                return Point(14 + along, tooth - along * 0.08)
            }, .key, 0.5)
        case .toolmaker: mesh.fill(Art.pickHead, .steel, by: move); mesh.fill(.kept("M-8,-14L8,-14L8,1L-8,1Z"), .wood2, line: 0.8, by: move)
        case .herbGarden:
            line([Point(-10, 18), Point(-8, 0), Point(8, -4), Point(24, 0), Point(27, 18)], .key, 2.3); line([Point(-10, 18), Point(-8, 0), Point(8, -4), Point(24, 0), Point(27, 18)], .copper, 1.1)
            mesh.fill(Art.spout, .copper, by: move); mesh.fill(Art.rose, .gold, line: 0.7, by: move); mesh.fill(Art.can, .copper, by: move); line([Point(-15, 26), Point(31, 26)], .gold, 0.9)
        case .observatory:
            mesh.fill(.kept("M-14,-5L24,-5L24,5L-14,5Z"), .wood2, line: 0.8, by: move); mesh.fill(.kept("M22,-7.5L58,-7.5L58,7.5L22,7.5Z"), .gold, line: 0.8, by: move); mesh.fill(.kept("M56,-10L86,-11L86,11L56,10Z"), .tartan2, line: 0.8, by: move)
            line([Point(80, -11), Point(80, 11)], .gold, 1.2)
        case .glassworks:
            rod(-24, 104, 5.5, .steel)
            // The glass swells with each breath, and turns.
            let big = lerp(13, 27, task.since), middle = tool(Point(104 + big * 0.85, 0))
            mesh.round(ellipse(middle, big * (1 + 0.03 * sin(time * 6)), big).map(yard), .glowPaper)
            mesh.round(ellipse(middle + Point(0, 1), big * 0.62, big * 0.62).map(yard), .glowCore, line: 0)
            let a = time * 2.6
            mesh.stroke((0...5).map { yard(middle + Point(cos(a + Double($0) * 0.25), sin(a + Double($0) * 0.25)) * big * 0.78) }, .white, 1)
        case .pottery:
            // The pot grows between the hands, then settles back to a lump of clay.
            let tall = task.since * ramp(0.5, 1, engaged), high = lerp(22, 62, tall)
            let sides = (0...7).map { i -> (Double, Double) in
                let f = Double(i) / 7, lip = 30 * max(0, f - 0.8)
                let pot = 11 + 9 * sin(.pi * (0.15 + f * 0.75)) + lip, lump = 17 * (1 - 0.5 * f * f)
                return (lerp(lump, pot, ramp(0, 0.6, tall)), 10 - f * high)
            }
            let wobble = 0.8 * sin(time * 17)
            let one: [Point] = sides.map { side in Point(wobble - side.0, side.1) }
            let other: [Point] = sides.reversed().map { side in Point(wobble + side.0, side.1) }
            mesh.band((one + other).map(move), .copper)
            for (k, f) in [0.25, 0.5, 0.75].enumerated() {
                let r = sides[Int(f * 7)], turn = time * 1.8 + Double(k) * 0.3
                let shift = (turn - turn.rounded(.down) - 0.5) * r.0
                line([Point(shift - 5, r.1), Point(shift + 5, r.1 + 1)], .rib, 0.8)
            }
        case .windmill: rod(-22, 78, 8.5, .wood); mesh.fill(Art.mallet, .tan, by: move); for y in [-36.0, 36] { line([Point(76, y), Point(118, y)], .wood, 0.8) }
        case .fishMarket:
            // Its tail still flaps.
            let flap = 0.20 * sin(time * 6) * max(0, sin(time * 1.1))
            func alive(_ p: Point) -> Point { move(turned(p, flap * clamp(p.x / 60) + flap * 0.2 * clamp(-p.x / 50))) }
            mesh.fill(Art.fish, .rose, by: alive); mesh.fill(Art.fishBelly, .cream, line: 0, by: alive); mesh.stroke(Art.fish.points.map(alive), .key, 1, closed: true)
            mesh.stroke([Point(-28, -14), Point(-23, -2), Point(-28, 9)].map(alive), .key, 0.6); mesh.round(ellipse(Point(-37, -6), 3, 3, detail: 8).map(alive), .dark, line: 0)
            mesh.fill(.kept("M-14,-23C-4,-36 12,-36 20,-25Z"), .nose, line: 0.7, by: alive)
        case .boathouse: rod(-22, 30, 7, .wood); mesh.fill(.kept("M28,-11L48,-13L48,13L28,11Z"), .steel, line: 0.8, by: move); mesh.fill(.kept("M48,-12L64,-9L66,8L48,12Z"), .mustard, line: 0.8, by: move)
        case .pagoda: rod(-14, 34, 6, .wood); mesh.round(ellipse(Point(38, 0), 8, 7, detail: 12).map(move), .sash, line: 0.8)
        case .festivalHall: rod(-16, 66, 8, .tan)
        case .shrine:
            rod(-24, 184, 7, .tan); mesh.fill(Art.broom, .straw, by: move)
            for y in [-16.0, -5, 5, 15] { line([Point(200, y * 0.5), Point(264, y * 1.5)], .wood, 0.6) }
            for x in [182.0, 194] { line([Point(x, -11), Point(x, 11)], .sash, 1.1) }
        }
    }

    /// What the far hand holds when it has a tool of its own.
    func drawSecond(_ mesh: inout Mesh, _ task: Task, _ yard: @escaping (Point) -> Point) {
        guard let second = task.second else { return }
        func move(_ p: Point) -> Point { yard(second(p)) }
        guard case .keeper(let repair) = person else { return drawSecondBelonging(&mesh, move) }
        switch repair {
        case .forge:
            // Tongs, with a bar that glows.
            for y in [-4.0, 4] { mesh.band(ribbon([Point(-18, y * 1.6), Point(16, y * 0.4), Point(30, -y)].map(move), width: { _ in 4.5 }), .wood2, line: 0.7) }
            mesh.fill(.kept("M24,-6L62,-6L62,5L24,5Z"), .glowPaper, line: 0.8, by: move); mesh.fill(.kept("M40,-3L60,-3L60,2L40,2Z"), .glowCore, line: 0, by: move)
        case .festivalHall: mesh.fill(ToolArt.rod(-16, 66, 8), .tan, line: 0.8, by: move)
        default: break
        }
    }
}

private extension Array where Element == Point {
    /// Four corners in turn, as the two sides that `band` wants.
    var quad: [Point] { [self[0], self[1], self[2], self[3]] }
}
