import Foundation

/// The stands, tools and belongings of the neighbours, drawn like those in VillagerTools.swift.
/// A place around the middle.
private func around(_ angle: Double, _ far: Double) -> Point { Point(cos(angle) * far, sin(angle) * far) }

private enum Art {
    static func rod(_ from: Double, _ to: Double, _ width: Double) -> Shape {
        Shape([Point(from, -width / 2), Point(to, -width / 2), Point(to, width / 2), Point(from, width / 2)])
    }
    static let pick = Shape("M-52,6C-28,-14 28,-14 52,6C28,-3 -28,-3 -52,6Z")
    static let lampTop = Shape("M-13,0L13,0L9,-10L-9,-10Z")
    static let fiddle = Shape("M-20,-8C-8,-17 2,-15 8,-9C14,-6 20,-9 28,-12C40,-12 40,12 28,12C20,9 14,6 8,9C2,15 -8,17 -20,8C-24,3 -24,-3 -20,-8Z")
    static let pot = Shape("M-2,-10C10,-26 40,-26 50,-8C54,8 46,22 40,26L10,26C2,22 -6,6 -2,-10Z")
    static let potSpout = Shape("M46,8C60,6 60,-12 74,-20L80,-15C70,-4 70,14 48,20Z")
    static let bird = Shape("M-18,2C-10,-10 6,-12 12,-8C14,-16 26,-16 27,-6L34,-3L27,0C24,12 6,16 -4,11L-24,14Z")
    static let mountain = Shape("M0,0C18,-6 26,-34 38,-42L46,-42C58,-34 68,-6 88,0Z")
    static let snow = Shape("M27,-27L38,-42L46,-42L58,-27L50,-31L45,-24L39,-31L33,-25Z")
    static let bowl = Shape("M-20,-12L20,-12C18,2 10,8 8,10L-8,10C-10,8 -18,2 -20,-12Z")
}

extension Villager {
    /// A crate to sit on.
    func drawSeat(_ mesh: inout Mesh, _ body: @escaping (Point) -> Point) {
        mesh.fill(.kept("M-46,-112L38,-112L38,0L-46,0Z"), .wood, by: body)
        for y in [-76.0, -38] { mesh.stroke([Point(-45, y), Point(37, y)].map(body), .key, 0.6) }
        mesh.fill(.kept("M-50,-120L42,-120L42,-108L-50,-108Z"), .tan, line: 0.8, by: body)
    }

    /// Asleep on the back, in a sling. The head nods with each step.
    func drawBaby(_ mesh: inout Mesh, _ pose: Pose, _ body: @escaping (Point) -> Point) {
        let nod = 0.05 * sin(time * 1.3) + 0.10 * hair.value
        func baby(_ p: Point) -> Point { body(pose.chest(Point(-44, -268) + turned(p, nod))) }
        func cheek(_ p: Point) -> Point { baby(Point(-4, -38) + turned(p, 0.12 + nod)) }
        mesh.round(ellipse(Point(0, 14), 27, 37).map(baby), .mustard)
        mesh.stroke(Shape.kept("M-24,2C-10,10 10,10 25,0").points.map(baby), .key, 0.5)
        mesh.stroke(Shape.kept("M-22,24C-8,33 10,32 24,24").points.map(baby), .key, 0.5)
        mesh.round(ellipse(.zero, 23, 22, detail: 22).map(cheek), look.skin)
        mesh.fill(.kept("M-23,2C-28,-22 -10,-30 4,-27C18,-25 24,-12 22,-4C10,-14 -8,-14 -23,2Z"), .hair, line: 0.8, by: cheek)
        mesh.stroke(Shape.kept("M1,2C4,5 9,5 12,2").points.map(cheek), .key, 1)
        mesh.round(ellipse(Point(4, 9), 4.5, 3, detail: 10).map(cheek), .blush, line: 0)
        mesh.stroke(Shape.kept("M10,11C12,13 15,13 17,11").points.map(cheek), .lip, 0.7)
    }

    /// The things that stand on the ground.
    func drawStand(_ mesh: inout Mesh, _ task: Task, _ yard: @escaping (Point) -> Point) {
        guard case .neighbour(let one) = person else { return }
        let busy = ramp(0.6, 1, engaged)
        func box(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double, _ ink: Ink, line: Double = 0.9) {
            mesh.round([Point(x0, y0), Point(x1, y0), Point(x1, y1), Point(x0, y1)].map(yard), ink, line: line)
        }
        func line(_ points: [Point], _ ink: Ink = .key, _ weight: Double = 0.6) { mesh.stroke(points.map(yard), ink, weight) }
        func dot(_ p: Point, _ r: Double, _ ink: Ink, line: Double = 0.6) { mesh.round(ellipse(p, r, r, detail: r > 8 ? 18 : 10).map(yard), ink, line: line) }
        func table(_ x0: Double, _ x1: Double, _ y: Double, _ ink: Ink = .wood) {
            for (x, out) in [(x0 + 12, -5.0), (x1 - 12, 5)] { mesh.band([Point(x - 5, y + 6), Point(x - 5 + out, 0), Point(x + 5 + out, 0), Point(x + 5, y + 6)].map(yard), .rib, line: 0.8) }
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
        /// A small flame that never keeps still.
        func flame(_ at: Point, _ size: Double) {
            let f = 1 + 0.10 * sin(time * 8.3) + 0.06 * sin(time * 13.1)
            mesh.fill(.kept("M0,8C-13,4 -11,-10 0,-28C11,-10 13,4 0,8Z"), .glowPaper, line: 0) { yard(at + Point($0.x, $0.y * f) * size) }
            mesh.fill(.kept("M0,8C-13,4 -11,-10 0,-28C11,-10 13,4 0,8Z"), .glowCore, line: 0) { yard(at + Point($0.x, $0.y * f) * size * 0.55) }
        }
        func lamp(_ at: Point) {
            box(at.x - 15, at.y - 6, at.x + 15, at.y, .copper, line: 0.8)
            box(at.x - 12, at.y - 40, at.x + 12, at.y - 6, .glowPaper, line: 0.8)
            flame(at + Point(0, -16), 0.6)
            mesh.fill(Art.lampTop, .copper, line: 0.8) { yard(at + Point(0, -40) + $0) }
            line((0...8).map { at + Point(0, -50) + around(.pi + Double($0) * .pi / 8, 12) }, .key, 0.9)
        }

        switch one {
        case .shopkeeper:
            // What is for sale: a lamp, a rope and a good pick.
            table(52, 196, -170)
            box(52, -159, 196, -124, .sash, line: 0.8)
            for x in [88.0, 124, 160] { line([Point(x, -158), Point(x, -125)], .trim, 1.1) }
            lamp(Point(102, -170))
            for (y, r) in [(-177.0, 22.0), (-187, 20), (-197, 18)] { mesh.round(ellipse(Point(146, y), r, 7).map(yard), .straw, line: 0.8); mesh.stroke(ellipse(Point(146, y - 1), r - 7, 3, detail: 12).map(yard), .wood, 0.5, closed: true) }
            let pick = Placement(180, -224, -74)
            mesh.fill(Art.rod(-52, 62, 8), .wood, line: 0.8) { yard(pick($0)) }
            mesh.fill(Art.pick, .steel) { yard(pick(Point(60 - $0.y, $0.x * 0.8))) }
            // A glint, now and then.
            let g = time / 3.4 - (time / 3.4).rounded(.down), shine = max(0, sin(.pi * min(g * 5, 1)))
            if shine > 0.05 { for a in [0.0, .pi / 2] { let way = around(a, 11 * shine); line([Point(202, -300) - way, Point(202, -300) + way], .white, 1.2) } }
        case .oldMiner:
            // The old pick has not been down for years.
            let pick = Placement(-66, -96, -80)
            mesh.fill(Art.rod(-94, 84, 9), .wood, line: 0.8) { yard(pick($0)) }
            mesh.fill(Art.pick, .steel) { yard(pick(Point(82 - $0.y, $0.x))) }
            table(66, 142, -106)
            lamp(Point(120, -106))
            mesh.round(ellipse(Point(86, -110), 9, 3, detail: 12).map(yard), .cream, line: 0.6)
        case .oilGirl:
            // A gear of the lift. It gives a little every time, and no more.
            box(58, -132, 146, -122, .tan); box(66, -122, 76, 0, .rib, line: 0.8); box(128, -122, 138, 0, .rib, line: 0.8)
            let give = 0.10 * exp(-task.since * 6) * sin(task.since * 34) * busy, hub = Point(104, -172)
            mesh.round((0..<48).map { k in
                let a = Double(k) * .pi / 24 + give, r = k % 6 < 3 ? 41.0 : 33
                return yard(hub + around(a, r))
            }, .steel)
            mesh.stroke(ellipse(hub, 24, 24).map(yard), .key, 0.6, closed: true)
            for k in 0..<3 { let a = Double(k) * .pi / 3 + give, way = around(a, 24); line([hub - way, hub + way], .key, 0.8) }
            dot(hub, 8, .copper)
            // One drop.
            let fall = task.since * 4.6 / 0.45
            if fall < 1, busy > 0.9 { dot(lerp(Point(120, -222), Point(118, -204), fall * fall), 3, .mustard, line: 0.5) }
        case .whittler:
            table(66, 122, -120)
            // Two birds are finished.
            for (at, ink) in [(Point(104, -135), Ink.apricot), (Point(150, -14), .tan)] { mesh.fill(Art.bird, ink, line: 0.8) { yard(at + $0 * 0.9) }; dot(at + Point(18, -8), 1.8, .key, line: 0) }
            for k in 0..<6 { let middle = Point(62 + Double(k) * 13, -5); line((0...4).map { middle + around(Double($0) * 1.1 + Double(k), 4.5) }, .straw, 1.3) }
            // A shaving curls away.
            let t = task.since * 1.6
            if t < 0.5, busy > 0.9 {
                let at = Point(96 + 50 * t, -178 - 60 * t + 520 * t * t)
                line((0...6).map { at + around(Double($0) * 0.9 + t * 9, 3 + Double($0) * 0.7) }, .straw, 1.4)
            }
        case .kendamaBoy:
            box(44, -104, 78, 0, .tan); for y in [-70.0, -36] { line([Point(44, y), Point(78, y)]) }
        case .mother:
            // A basket with the washing.
            mesh.fill(.kept("M42,-158L74,-158L70,-90L46,-90Z"), .straw, line: 0.8, by: yard); box(54, -90, 62, 0, .rib, line: 0.8)
            for y in [-142.0, -126, -108] { line([Point(44, y), Point(72, y)], .wood, 0.6) }
        case .noodleCook:
            // A cart with a roof, a pot, bowls and a small curtain that moves with the wind.
            for x in [92.0, 268] { mesh.round(ellipse(Point(x, -34), 34, 34, detail: 26).map(yard), .wood); mesh.round(ellipse(Point(x, -34), 25, 25, detail: 22).map(yard), .fawn, line: 0.7)
                for k in 0..<4 { let a = Double(k) * .pi / 4, way = around(a, 25); line([Point(x, -34) - way, Point(x, -34) + way], .wood, 1.6) }
                dot(Point(x, -34), 7, .gold) }
            for x in [160.0, 292] { box(x, -446, x + 9, -60, .rib, line: 0.8) }
            box(56, -166, 312, -52, .sash)
            for x in [120.0, 184, 248] { line([Point(x, -164), Point(x, -54)], .tartan2, 0.8) }
            box(48, -178, 320, -164, .tan)
            // The pot.
            mesh.fill(.kept("M78,-222L148,-222L142,-178L84,-178Z"), .wood2, by: yard); mesh.round(ellipse(Point(113, -222), 36, 8).map(yard), .apricot, line: 0.8)
            for k in 0..<3 { let x = 100 + 13 * Double(k); line((0...6).map { i -> Point in
                let wave = sin(Double(i) * 1.4 + time * 2 + Double(k))
                return Point(x - 9 + 3 * Double(i), -222 + 2.4 * wave)
            }, .cream, 1.1) }
            steam(Point(100, -232), 1.5); steam(Point(130, -232), 1.3)
            for (x, y) in [(186.0, -188.0), (232, -188), (209, -210), (280, -188)] { mesh.fill(Art.bowl, x == 209 ? .opal : .cream, line: 0.8) { yard(Point(x, y) + $0) } }
            line([Point(265, -206), Point(296, -204)], .rib, 1.4)
            // Four cloths under the roof.
            for k in 0..<4 {
                let x = 78 + 53 * Double(k), blow = 7 * sin(time * 1.5 - Double(k) * 0.7) + 3 * sin(time * 3.7 + Double(k))
                mesh.round([Point(x, -436), Point(x + 50, -436), Point(x + 50 + blow, -382), Point(x + blow, -382)].map(yard), .coat, line: 0.8)
                mesh.stroke(ellipse(Point(x + 25 + blow * 0.5, -409), 12, 12, detail: 16).map(yard), .trim, 1.5, closed: true)
            }
            mesh.fill(.kept("M36,-438L66,-486L304,-486L334,-438Z"), .wood2, by: yard)
            for x in [100.0, 142, 184, 226, 268] { line([Point(x, -484), Point(x + (x - 184) * 0.16, -440)], .key, 0.6) }
        case .bubbleGirl:
            table(44, 92, -108)
            mesh.fill(.kept("M56,-134L82,-134L79,-108L59,-108Z"), .opal, line: 0.8, by: yard)
            // They rise, wobble and are gone.
            for k in 0..<7 {
                let t = worked / 6 + Double(k) / 7, p = t - t.rounded(.down), born = 0.10
                guard busy > 0.9, p > born else { continue }
                let f = (p - born) / (1 - born), r = (13 + 6 * sin(Double(k) * 4.1)) * min(1, f * 8)
                guard f < 0.94 else { continue }
                let drift = Point(12 * sin(f * 9 + Double(k)), 9 * sin(f * 13 + Double(k) * 2))
                let at = Point(110 + 210 * f, -330 - 190 * f) + drift
                let squash = 1 + 0.07 * sin(time * 5 + Double(k))
                mesh.stroke(ellipse(at, r * squash, r / squash, detail: 16).map(yard), .opal, 1.1, closed: true)
                mesh.stroke((0...3).map { yard(at + around(3.6 + Double($0) * 0.3, r * 0.66)) }, .white, 1.1)
            }
        case .painter:
            for (a, b) in [(Point(150, -400), Point(112, 0)), (Point(162, -400), Point(204, 0))] { mesh.band(ribbon([a, b].map(yard), width: { _ in 8 }), .rib, line: 0.8) }
            table(54, 108, -148)
            // The calm bay with the snowy mountain behind it.
            func paper(_ p: Point) -> Point { yard(Point(108, -376) + turned(p, 0.06)) }
            mesh.fill(.kept("M0,0L104,0L104,146L0,146Z"), .white, by: paper)
            mesh.fill(.kept("M7,7L97,7L97,82L7,82Z"), .apricot, line: 0, by: paper)
            mesh.round(ellipse(Point(78, 26), 9, 9).map(paper), .sash, line: 0)
            mesh.fill(Art.mountain, .coat, line: 0.5) { paper(Point(8, 82) + $0) }
            mesh.fill(Art.snow, .white, line: 0) { paper(Point(8, 82) + $0) }
            mesh.fill(.kept("M7,82L97,82L97,138L7,138Z"), .teal, line: 0, by: paper)
            for (x, y) in [(18.0, 94.0), (52, 102), (28, 116), (62, 126)] { mesh.stroke([Point(x, y), Point(x + 24, y)].map(paper), .opal, 1) }
            box(110, -230, 222, -221, .rib, line: 0.8)
        case .teaSeller:
            // A low table with a brass tray, glasses and mint.
            table(62, 176, -152, .tartan2)
            mesh.round(ellipse(Point(119, -154), 56, 7, detail: 24).map(yard), .gold, line: 0.8)
            for (k, x) in [126.0, 144, 162].enumerated() { mesh.fill(.kept("M-7,-22L7,-22L5,0L-5,0Z"), [.moss, .rose, .opal][k], line: 0.6) { yard(Point(x, -156) + $0) }; line([Point(x - 6, -170), Point(x + 6, -170)], .gold, 0.8) }
            for k in 0..<3 { let a = -.pi / 2 + (Double(k) - 1) * 0.5 + 0.05 * sin(time * 1.6 + Double(k)), root = Point(108, -160); mesh.band(ribbon([root, root + around(a, 16), root + around(a, 32)].map(yard), width: { 11 * sin(.pi * (0.1 + 0.85 * $0)) }), .moss, line: 0.6) }
            // Tea in a long thin stream, from the spout to the glass.
            if task.since > 0.25, busy > 0.9, let glass = task.second {
                let from = task.tool(Point(78, -18)), to = glass(Point(6, -24)), wide = 3.4 * ramp(0.25, 0.4, task.since)
                let fall = (0...8).map { i -> Point in 
                    let f = Double(i) / 8, x = lerp(from.x, to.x, f.squareRoot()) + 0.7 * sin(time * 21 + f * 9)
                    return Point(x, lerp(from.y, to.y, f))
                }
                mesh.band(ribbon(fall.map(yard), width: { _ in wide }), .mustard, line: 0.4)
            }
        case .fiddler:
            // The open case, with a few coins in it.
            table(44, 98, -140)
            mesh.fill(.kept("M112,-10L206,-10L212,-52L118,-52Z"), .tartan2, by: yard); mesh.fill(.kept("M104,-18L200,-18L196,0L108,0Z"), .bear2, by: yard)
            for x in [132.0, 148, 170] { mesh.round(ellipse(Point(x, -20), 6, 2.6, detail: 10).map(yard), .gold, line: 0.5) }
        case .florist:
            table(44, 96, -128); table(100, 196, -78)
            for (k, x) in [70.0, 120, 148, 176].enumerated() {
                let low = k == 0 ? -128.0 : -78, high = k == 0 ? 1.4 : 1, ink = [Ink.steel, .copper, .teal, .steel][k], bloom = [Ink.rose, .mustard, .white, .sash][k]
                for j in 0..<3 where k > 0 {
                    let a = -.pi / 2 + (Double(j) - 1) * 0.36 + 0.04 * sin(time * 1.4 + Double(j + k * 3)), root = Point(x, low - 24), tip = root + around(a, 52 + 8 * Double(j % 2))
                    line([root, tip], .moss, 1.4)
                    for q in 0..<5 { let b = Double(q) * 1.257 + Double(k); mesh.round(ellipse(tip + around(b, 6), 5, 5, detail: 8).map(yard), bloom, line: 0.45) }
                    dot(tip, 4, bloom == .mustard ? .rib : .gold, line: 0)
                }
                mesh.fill(.kept("M-13,-30L13,-30L10,0L-10,0Z"), ink, line: 0.8) { yard(Point(x, low) + Point($0.x, $0.y * high)) }
            }
        case .umbrellaMaker:
            // A tall jar of umbrellas that are done, and a pot of oil.
            for (k, ink) in [Ink.sash, .mustard, .plum].enumerated() {
                let lean = Placement(134 + 14 * Double(k), -52, -90 + (Double(k) - 1) * 13)
                mesh.fill(.kept("M0,-7L88,-8L122,0L88,8L0,7Z"), ink, line: 0.8) { yard(lean($0)) }
                mesh.stroke([lean(Point(4, 0)), lean(Point(112, 0))].map(yard), .key, 0.5)
            }
            mesh.fill(.kept("M116,-74L180,-74L174,0L122,0Z"), .coat, by: yard); line([Point(118, -56), Point(178, -56)], .trim, 1.2)
            mesh.fill(.kept("M40,-164L66,-164L70,0L36,0Z"), .tan, line: 0.8, by: yard)
        }
    }

    /// What the near hand holds, or both hands.
    func drawBelongings(_ mesh: inout Mesh, _ task: Task, _ yard: @escaping (Point) -> Point) {
        guard case .neighbour(let one) = person else { return }
        let tool = task.tool
        let grip = tool.at, way = Turn(tool.angle)
        func move(_ p: Point) -> Point { yard(grip + way(p)) }
        func rod(_ from: Double, _ to: Double, _ width: Double, _ ink: Ink) { mesh.fill(Art.rod(from, to, width), ink, line: 0.8, by: move) }

        switch one {
        case .shopkeeper: mesh.fill(.kept("M-14,-8C-4,-14 12,-12 16,-4C20,8 12,20 6,22C-2,16 -10,20 -16,14C-18,6 -18,-2 -14,-8Z"), .cream, line: 0.8, by: move)
        case .oldMiner: mesh.fill(.kept("M-6,-20L22,-20L18,10L-2,10Z"), .teal, line: 0.8, by: move); mesh.stroke([Point(-5, -11), Point(21, -11)].map(move), .trim, 1)
        case .oilGirl:
            mesh.fill(.kept("M10,-8L16,-14L56,-26L60,-22L20,4Z"), .copper, line: 0.8, by: move)
            mesh.fill(.kept("M-6,-10L16,-10L22,26L-12,26Z"), .copper, by: move); mesh.stroke([Point(-9, 12), Point(19, 12)].map(move), .gold, 1)
            mesh.stroke(Shape.kept("M-6,-4C-24,-6 -26,18 -11,20").points.map(move), .key, 1.5)
        case .whittler: rod(-14, 10, 8, .bear2); mesh.fill(.kept("M10,-4L38,-3C36,3 26,5 10,4Z"), .steel, line: 0.7, by: move)
        case .kendamaBoy:
            rod(-20, 34, 7, .rib); mesh.fill(.kept("M22,-20C30,-18 30,18 22,20L12,20C16,8 16,-8 12,-20Z"), .rib, line: 0.8, by: move)
            // The ball rests on the cup, flies, and comes back to it.
            let p = task.since, rest = tool(Point(48, 0)), fly = clamp((p - 0.20) / 0.62), up = 4 * fly * (1 - fly) * 104 * ramp(0.7, 1, engaged)
            let hang = 1 - ramp(0.55, 0.95, engaged), ball = lerp(rest + Point(0, -up), tool(.zero) + Point(16, 44), hang)
            let from = tool(Point(20, 0)), slack = max(0, 70 - length(ball - from)) * 0.5
            mesh.stroke(smooth([from, lerp(from, ball, 0.5) + Point(14 + slack * 0.7, slack), ball], detail: 5).map(yard), .trim, 0.8)
            mesh.round(ellipse(ball, 14, 14).map(yard), .sash)
            mesh.stroke((0...3).map { yard(ball + around(3.6 + Double($0) * 0.35, 9)) }, .rose, 1)
        case .mother:
            rod(-18, 74, 5, .tan)
            // Turns faster and slower with the wind.
            let turn = time * 2.4 + 1.6 * sin(time * 0.7), hub = tool(Point(74, 0))
            for k in 0..<4 {
                let a = turn + Double(k) * .pi / 2
                mesh.fill(.kept("M0,0L30,-4C32,-14 22,-24 12,-22Z"), k % 2 == 0 ? .sash : .gold, line: 0.7) { yard(hub + turned($0, a)) }
            }
            mesh.round(ellipse(hub, 4, 4, detail: 10).map(yard), .white, line: 0.6)
        case .noodleCook:
            rod(-18, 44, 7, .tan)
            // Now and then he lifts some noodles to look at them.
            let end = tool(Point(48, 0))
            if task.since > 0.05 { for k in 0..<5 { mesh.stroke((0...5).map { i in
                let f = Double(i) / 5
                let sway = 2 * sin(time * 4 + f * 4 + Double(k))
                return yard(end + Point(Double(k) * 5 - 8 + sway, f * (8 + 34 * task.since)))
            }, .cream, 1.3) } }
            mesh.round(ellipse(end + Point(2, 2), 15, 7).map(yard), .steel, line: 0.8)
        case .bubbleGirl:
            rod(-6, 32, 5, .tan); mesh.fill(.kept("M30,-10L42,-12L42,8L32,4Z"), .gold, line: 0.7, by: move)
            // One grows at the end of the pipe before it lets go.
            let p = task.since, big = ramp(0.38, 0.72, p) * (p < 0.74 ? 1 : 0)
            if big > 0.05, engaged > 0.95 { mesh.stroke(ellipse(tool(Point(44, -4)) + Point(4 + 12 * big, -6 * big), 15 * big, 15 * big, detail: 18).map(yard), .opal, 1.2, closed: true) }
        case .painter: rod(-20, 24, 4.5, .wood); rod(22, 29, 6, .gold); mesh.fill(.kept("M28,-5C36,-6 42,-2 48,0C42,3 36,6 28,5Z"), .coat, line: 0.6, by: move)
        case .teaSeller:
            mesh.fill(Art.potSpout, .silver, line: 0.9, by: move); mesh.fill(Art.pot, .silver, by: move)
            mesh.fill(.kept("M8,-20C14,-36 34,-36 40,-19Z"), .steel, line: 0.8, by: move); mesh.round(ellipse(Point(24, -36), 4.5, 5, detail: 10).map(move), .gold, line: 0.6)
            mesh.stroke(Shape.kept("M2,-10C-14,-16 -14,16 4,16").points.map(move), .key, 2.4); mesh.stroke(Shape.kept("M2,-10C-14,-16 -14,16 4,16").points.map(move), .gold, 1.2)
            mesh.stroke([Point(0, 2), Point(48, 2)].map(move), .key, 0.5)
        case .fiddler:
            rod(-8, 122, 3.2, .rib); mesh.stroke([Point(2, 5), Point(120, 3)].map(move), .white, 0.9); rod(-6, 4, 9, .hair)
        case .florist:
            mesh.fill(.kept("M-26,-9L20,-24L20,24L-26,9C-30,4 -30,-4 -26,-9Z"), .trim, line: 0.9, by: move)
            for (k, p) in [Point(34, -20), Point(30, 18), Point(46, 4), Point(40, -4), Point(54, -14)].enumerated() {
                let ink = [Ink.sash, .mustard, .rose, .white, .plum][k], at = p + Point(0, 1.5 * sin(time * 1.6 + Double(k)))
                mesh.stroke([Point(16, p.y * 0.4), at].map(move), .moss, 1.4)
                for q in 0..<5 { let b = Double(q) * 1.257 + Double(k); mesh.round(ellipse(at + around(b, 7), 5.5, 5.5, detail: 8).map(move), ink, line: 0.5) }
                mesh.round(ellipse(at, 4, 4, detail: 8).map(move), ink == .mustard ? .rib : .gold, line: 0)
            }
            mesh.stroke([Point(-8, -14), Point(-8, 14)].map(move), .sash, 1.6)
        case .umbrellaMaker:
            // Paper on ribs, seen a little from below. The ribs go round as he turns it.
            let open = ramp(0.45, 0.95, engaged), rim = lerp(13, 86, open), wide = 20 * open, low = lerp(56, 104, open), top = 156.0
            func edge(_ a: Double) -> Point { Point(low + wide * cos(a), rim * sin(a)) }
            let outside: [Point] = smooth([Point(low, -rim), Point(lerp(low, top, 0.55), -rim * 0.78), Point(top - 6, -rim * 0.30), Point(top, 0), Point(top - 6, rim * 0.30), Point(lerp(low, top, 0.55), rim * 0.78), Point(low, rim)], detail: 4)
            mesh.round(outside.map(move), .sash)
            for f in [-0.5, 0.0, 0.5] { mesh.stroke([Point(low + wide, rim * f * 0.9), Point(lerp(low, top, 0.6), rim * f * 0.7), Point(top - 1, 0)].map(move), .key, 0.5) }
            mesh.round((0..<24).map { move(edge(Double($0) * .pi / 12)) }, .ginger2)
            mesh.stroke((0..<24).map { move(Point(low, 0) + (edge(Double($0) * .pi / 12) - Point(low, 0)) * 0.72) }, .trim, 1.6 * open, closed: true)
            for k in 0..<8 { mesh.stroke([Point(low + 6, 0), edge(worked * 0.7 + Double(k) * .pi / 4)].map(move), .key, 0.5) }
            rod(-24, low + 4, 6, .wood); rod(top - 2, top + 12, 5, .gold)
        }
    }

    /// What the far hand holds when it has something of its own.
    func drawSecondBelonging(_ mesh: inout Mesh, _ move: @escaping (Point) -> Point) {
        guard case .neighbour(let one) = person else { return }
        switch one {
        case .whittler:
            mesh.fill(Art.bird, .tan, line: 0.9, by: move)
        case .painter:
            mesh.round(ellipse(Point(8, -4), 34, 11, detail: 22).map(move), .tan, line: 0.9)
            for (k, ink) in [Ink.coat, .sash, .mustard, .white].enumerated() { mesh.round(ellipse(Point(-12 + 13 * Double(k), -7 + 2 * sin(Double(k) * 2)), 5, 2.6, detail: 10).map(move), ink, line: 0.4) }
        case .teaSeller:
            mesh.fill(.kept("M-10,-36L22,-36L17,-3L-5,-3Z"), .opal, line: 0.8, by: move); mesh.fill(.kept("M-8,-24L20,-24L17,-4L-5,-4Z"), .mustard, line: 0, by: move)
            mesh.stroke([Point(-9, -29), Point(21, -29)].map(move), .gold, 0.9)
        case .fiddler:
            mesh.fill(Art.rod(26, 84, 7), .hair, line: 0.7, by: move); mesh.fill(Art.fiddle, .ginger, by: move)
            mesh.fill(.kept("M82,-6C92,-9 98,-2 92,5L84,5Z"), .rib, line: 0.8, by: move)
            for y in [-1.8, 1.8] { mesh.stroke([Point(-8, y), Point(86, y)].map(move), .trim, 0.4) }
            for y in [-6.5, 6.5] { mesh.stroke(Shape.kept("M4,-3C8,-4 6,3 11,2").points.map { move($0 + Point(6, y)) }, .key, 0.7) }
        default: break
        }
    }
}
