import Foundation
import GameCore

/// Cloth between two edges that were worked out for this frame. `u` runs across it from -1 to 1 and `v` down it from 0 to 1.
private struct Drape {
    let left: [Point], right: [Point]

    func at(_ u: Double, _ v: Double) -> Point {
        let last = left.count - 1, place = clamp(v) * Double(last), i = min(Int(place), last - 1), t = place - Double(i)
        return lerp(lerp(left[i], left[i + 1], t), lerp(right[i], right[i + 1], t), (u + 1) / 2)
    }

    func patch(_ u: ClosedRange<Double>, _ v: ClosedRange<Double>, _ ink: Ink, line: Double = 0, detail: Int = 6, _ mesh: inout Mesh) {
        let down = (0...detail).map { lerp(v.lowerBound, v.upperBound, Double($0) / Double(detail)) }
        mesh.band(down.map { at(u.lowerBound, $0) } + down.reversed().map { at(u.upperBound, $0) }, ink, line: line)
    }

    /// A band across the cloth that sags a little in the middle.
    func belt(_ v: ClosedRange<Double>, sag: Double = 0.01, _ ink: Ink, line: Double, _ mesh: inout Mesh) {
        let across = (0...6).map { lerp(-1.03, 1.03, Double($0) / 6) }
        func row(_ v: Double) -> [Point] { across.map { at($0, v + sag * (1 - $0 * $0)) } }
        mesh.band(row(v.lowerBound) + row(v.upperBound).reversed(), ink, line: line)
    }

    func pattern(_ pattern: VillagerLook.Pattern, rows: Int, detail: Int = 6, _ mesh: inout Mesh) {
        switch pattern {
        case .plain: break
        case .stripes(let ink):
            for i in 0..<5 { let u = -0.84 + 0.42 * Double(i); patch((u - 0.05)...(u + 0.05), 0...1, ink, detail: detail, &mesh) }
        case .checks(let ink):
            for i in 0..<3 { let u = -0.62 + 0.62 * Double(i); patch((u - 0.09)...(u + 0.09), 0...1, ink, detail: detail, &mesh) }
            for i in 0..<rows { let v = (Double(i) + 0.5) / Double(rows); patch(-1...1, (v - 0.16 / Double(rows))...(v + 0.16 / Double(rows)), ink, detail: 1, &mesh) }
        case .dots(let ink):
            each(rows) { mesh.round(ellipse($0, 2.7 * $1, 2.7 * $1, detail: 8), ink, line: 0) }
        case .stars(let ink):
            each(rows) { place, size in
                mesh.round((0..<8).map { k in
                    let a = Double(k) * .pi / 4, r = (k % 2 == 0 ? 5.0 : 1.7) * size
                    return place + Point(cos(a), sin(a)) * r
                }, ink, line: 0)
            }
        case .waves(let ink):
            each(rows) { place, size in
                for r in [7.0, 3.6] { mesh.stroke((0...6).map { k in
                    let a = .pi + Double(k) * .pi / 6
                    return place + Point(cos(a) * r, sin(a) * r * 0.9 + 3) * size
                }, ink, 0.34) }
            }
        }
    }

    /// Places spread over the cloth, shifted in every second row.
    private func each(_ rows: Int, _ draw: (Point, Double) -> Void) {
        let scale = length(at(1, 0.5) - at(-1, 0.5)) / 60
        for row in 0..<rows {
            for column in 0..<3 {
                let u = -0.62 + 0.62 * Double(column) + (row % 2 == 0 ? 0 : 0.31)
                if u < 0.85 { draw(at(u, (Double(row) + 0.5) / Double(rows)), min(1.1, scale)) }
            }
        }
    }

    func edges(_ mesh: inout Mesh) {
        mesh.stroke(left + [at(-0.5, 1), at(0, 1), at(0.5, 1)] + right.reversed(), .key, 1, closed: true)
    }
}

/// Head pieces have their origin at the neck. They keep the proportions of the miner's head.
private enum HeadArt {
    static func face(_ face: VillagerLook.Face) -> Shape { faces[face]! }
    private static let faces: [VillagerLook.Face: Shape] = [
        .soft: Shape("M-14,-40C-16,-66 2,-78 18,-77C32,-75 35,-58 35,-42C38,-38 41,-34 39,-30C38,-27 36,-28 35,-24C36,-21 36,-19 34,-15C35,-7 28,0 18,0C4,-1 -10,-14 -14,-36Z"),
        .round: Shape("M-16,-40C-18,-68 2,-79 18,-78C33,-76 37,-58 36,-42C39,-39 43,-34 41,-30C40,-27 37,-28 37,-24C39,-20 38,-17 37,-13C37,-1 28,6 16,6C-2,6 -15,-9 -17,-34Z"),
        .long: Shape("M-14,-42C-16,-68 2,-79 18,-78C31,-76 34,-60 34,-46C39,-40 47,-33 44,-28C42,-25 37,-27 35,-23C37,-20 37,-17 34,-13C35,-3 30,7 21,7C6,5 -9,-12 -14,-36Z"),
        .broad: Shape("M-15,-42C-17,-68 2,-79 18,-78C32,-76 36,-60 35,-44C40,-39 45,-35 43,-29C41,-25 37,-26 37,-22C39,-18 38,-15 37,-11C38,0 31,7 20,8C4,8 -11,-4 -15,-32Z"),
        .child: Shape("M-16,-38C-18,-68 2,-80 18,-79C34,-77 38,-56 36,-38C39,-36 41,-33 39,-29C38,-27 36,-27 36,-24C37,-20 36,-17 35,-13C33,-3 26,2 15,2C0,2 -13,-10 -16,-34Z"),
    ]
    /// The back of the head. In the colour of the skin it is a bald head.
    static let skull = Shape("M28,-70C20,-86 2,-91 -12,-88C-34,-84 -45,-66 -43,-44C-42,-28 -34,-14 -20,-8L-6,-14C-10,-34 0,-60 28,-70Z")
    static let short = Shape("M32,-60C31,-83 10,-94 -9,-91C-34,-87 -47,-68 -45,-43C-44,-30 -37,-19 -28,-13C-22,-12 -19,-19 -18,-28C-13,-32 -12,-44 -6,-52C0,-62 5,-66 13,-68C21,-69 27,-66 32,-60Z")
    static let full = Shape("M32,-59C30,-84 9,-95 -11,-92C-37,-88 -50,-66 -48,-40C-48,-22 -43,-9 -32,-5C-22,-3 -13,-11 -11,-19C-15,-31 -12,-42 -5,-51C0,-59 5,-65 13,-68C21,-70 27,-66 32,-59Z")
    static let bob = Shape("M34,-52C34,-82 12,-96 -10,-93C-38,-89 -52,-66 -51,-38C-51,-20 -51,-10 -47,2C-34,9 -16,8 -5,1C-9,-12 -11,-28 -7,-44C6,-50 20,-53 34,-52Z")
    static let swept = Shape("M36,-66C32,-90 10,-99 -10,-95C-38,-90 -52,-68 -50,-42C-50,-26 -52,-12 -58,-2C-44,-2 -28,-4 -18,-14C-14,-22 -17,-30 -13,-38C-9,-52 0,-64 14,-66C22,-68 30,-70 36,-66Z")
    static let curls = Shape("M34,-58C44,-70 34,-86 22,-86C18,-100 -2,-104 -10,-96C-26,-102 -42,-92 -42,-80C-56,-76 -62,-58 -53,-48C-62,-38 -58,-20 -46,-18C-42,-6 -26,-4 -20,-14C-14,-20 -15,-30 -12,-40C-8,-52 2,-62 14,-64C22,-65 28,-62 34,-58Z")
    /// Only the sides and the back are left.
    static let fringe = Shape("M-20,-58C-36,-62 -48,-54 -46,-40C-45,-24 -36,-10 -24,-8C-16,-9 -14,-18 -16,-26C-12,-34 -12,-50 -20,-58Z")
    static let shine: [[Point]] = [
        outline("M8,-86C-10,-84 -28,-72 -33,-52"), outline("M18,-80C2,-78 -14,-68 -21,-50"), outline("M-14,-85C-30,-78 -40,-64 -40,-46")]

    static let scarf = Shape("M34,-56C36,-82 12,-98 -10,-95C-40,-91 -54,-68 -49,-42C-26,-50 10,-60 34,-56Z")
    static let straw = Shape("M-68,-56C-40,-78 -14,-100 0,-113C18,-102 46,-80 64,-58C30,-47 -30,-45 -68,-56Z")
    static let strawLines = [outline("M0,-113C-8,-90 -22,-66 -36,-52"), outline("M0,-113C2,-90 0,-66 -2,-49"), outline("M0,-113C12,-92 24,-70 34,-52")]
    static let cap = Shape("M33,-60C32,-86 12,-98 -10,-95C-36,-91 -50,-76 -47,-54C-22,-62 8,-66 33,-60Z")
    static let brim = Shape("M12,-65C30,-69 50,-62 57,-52C44,-54 28,-56 13,-56Z")
    static let towel = Shape("M-30,-106L16,-110L21,-90L-28,-86Z")
    static let bandLine = smooth([Point(-48, -48), Point(-28, -58), Point(2, -65), Point(34, -62)], detail: 4)

    static let brow = outline("M10,-45C16,-49 23,-49.5 29,-46"), oldBrow = outline("M9,-45C16,-51 25,-50 31,-44")
    static let lid = outline("M10,-33C12,-40 23,-42 29,-36")
    static let shut = outline("M11,-34C15,-29.5 23,-29.5 28,-34")
    static let happy = outline("M10.5,-31.5C15,-38.5 23,-38.5 28.5,-32")
    static let smile = Shape("M14,-17.5C20,-14 27,-14 33,-18C34,-10 28,-5 23,-5.5C17,-6 14,-11 14,-17.5Z")
    static let teeth = Shape("M16,-15.8C21,-13 27,-13 32,-16.2C31,-12.5 27,-10.8 23,-11C19,-11.2 17,-13 16,-15.8Z")
    static let grin = outline("M15,-16C20,-11.5 27,-11.5 32,-16")
    static let beardLines = ["M2,-6L8,6", "M12,-2L16,12", "M24,0L24,13"].map { outline($0) }
    static let wrinkles = ["M6,-31C4,-29 3,-27 3,-25", "M10,-24C7,-22 5,-20 5,-17", "M12,-61C18,-63 25,-62 30,-59"].map { outline($0) }
    static let beard = Shape("M-14,-32C-12,-24 -8,-19 0,-18C8,-19 14,-24 22,-24C29,-25 34,-24 38,-20C42,-2 36,18 20,22C2,22 -13,2 -14,-32Z")
    static let long = Shape("M6,-6C14,-4 26,-4 35,-9C38,8 34,34 24,56C14,40 6,16 6,-6Z")
    static let moustache = Shape("M36,-22C30,-27 22,-26 16,-22C10,-18 5,-18 1,-20C4,-11 14,-9 22,-13C28,-12 38,-12 43,-18C40,-18 38,-20 36,-22Z")
}

extension Villager {
    /// Whether any of the drawing can lie in these columns.
    func isSeen(in columns: ClosedRange<Double>) -> Bool {
        max(x, benchPlace) + Self.widest > columns.lowerBound && min(x, benchPlace) - Self.widest < columns.upperBound
    }
    /// The drawing ends less than this many tiles from the feet or from the bench.
    static let widest = 1.3

    /// How wide somebody looks who is turning round.
    private var narrow: Double { max(0.36, abs(turn)) }

    /// A limb where it belongs on screen, and how much of its full width is seen. Whoever turns round gets narrow, and so do
    /// upright limbs, but not those that point across.
    private func limb(_ root: Point, _ joint: Point, _ end: Point, _ body: (Point) -> Point) -> (limb: Limb, size: Double) {
        let limb = Limb(root: body(root), joint: body(joint), end: body(end))
        let before = length(joint - root) + length(end - joint), after = length(limb.joint - limb.root) + length(limb.end - limb.joint)
        return (limb, look.height * min(1, narrow * before * look.height / (after + 1e-6)))
    }

    /// Replaces the mesh with the current pose, in the same tile coordinates as the game.
    public func draw(into mesh: inout Mesh) {
        mesh.clear()
        guard opacity > 0 else { return }
        let pose = pose, scale = look.height
        let mirror = (turn < 0 ? -1.0 : 1) * narrow
        let ground = Point(x, -hopHeight) * Puppet.unitsPerTile
        /// Places for the body, and for the bench, which stays where it is when they walk away.
        func body(_ p: Point) -> Point { ground + Point(p.x * mirror, p.y) * scale }
        let bench = Point(benchPlace, 0) * Puppet.unitsPerTile
        func yard(_ p: Point) -> Point { bench + Point(p.x * person.workplace.facing, p.y) * scale }

        // Whoever works holds the tools in front of them, and whoever leaves walks in front of the tools.
        let holds = engaged > 0.45
        if !holds { drawBench(&mesh, pose.task, yard); drawSecond(&mesh, pose.task, yard); drawTool(&mesh, pose.task, yard) }
        if look.rolls { drawChairBack(&mesh, body) }
        if look.sits { drawSeat(&mesh, body) }
        if look.carriesBaby { drawBaby(&mesh, pose, body) }
        drawBackHair(&mesh, pose, body)
        drawArm(&mesh, 1, pose, body)
        drawLegs(&mesh, pose, body)
        drawBody(&mesh, pose, body)
        if look.rolls { drawChairFront(&mesh, body) }
        drawHead(&mesh, pose, body)
        if holds {
            drawBench(&mesh, pose.task, yard)
            drawSecond(&mesh, pose.task, yard)
            if case .second = pose.task.far { drawHand(&mesh, 1, pose, body) }
            drawTool(&mesh, pose.task, yard)
            if case .second = pose.task.far {} else { drawHand(&mesh, 1, pose, body) }
        }
        drawArm(&mesh, 0, pose, body)
    }

    // MARK: Body

    private static let neck = Shape("M-12,-350L-13,-322C-4,-314 10,-315 17,-324L15,-350Z")

    private struct Row { let y: Double, middle: Double, half: Double }

    private func drawBody(_ mesh: inout Mesh, _ pose: Pose, _ body: @escaping (Point) -> Point) {
        let g = look.girth, belly = max(0, g - 1) * 22
        let hem: Double = switch look.garment { case .jacket: -160; case .robe: -40; case .hakama: -188 }
        var rows = [Row(y: -326, middle: 3, half: 11), Row(y: -319, middle: 3, half: 21), Row(y: -306, middle: 3, half: 27 + 3 * g),
                    Row(y: -284, middle: 3 + belly * 0.3, half: 21 + 11 * g), Row(y: -258, middle: 2 + belly * 0.8, half: 12 + 17 * g),
                    Row(y: -240, middle: 1 + belly, half: 7 + 20 * g), Row(y: -214, middle: belly * 0.8, half: 9 + 24 * g)]
        let feet = [foot(0, pose).ankle.x, foot(1, pose).ankle.x]
        if look.garment != .hakama {
            let wide = max(9 + 26 * g, abs(feet[0] - feet[1]) / 2 * (look.garment == .robe ? 1 : 0.4) + 22)
            for y in Swift.stride(from: -188.0, through: hem, by: 28) {
                let t = clamp((y + 214) / (hem + 214 + 1e-6))
                rows.append(Row(y: y, middle: lerp(belly * 0.7, (feet[0] + feet[1]) / 2 * (look.garment == .robe ? 0.8 : 0.3), t), half: lerp(9 + 25 * g, wide, t)))
            }
        } else { rows.append(Row(y: hem, middle: belly * 0.7, half: 10 + 26 * g)) }

        // Only what is needed for each point of the cloth, so that the whole pose is not carried along.
        let hips = pose.hips, back = pose.back, trailing = self.cloth.value, sink = pose.hips.y - Self.hips.y, isSeated = look.isSeated
        // Above the hips the cloth goes with the back. Below, it hangs and swings behind the step.
        func place(_ p: Point) -> Point {
            guard p.y > Self.hips.y else { return body(back(p)) }
            let low = p.y - Self.hips.y, trail = trailing * low * 0.22
            return body(Point(hips.x * (1 - low / 200) + p.x + trail, p.y + sink * (isSeated ? 1 : max(0, 1 - low / 160))))
        }
        let left = smooth(rows.map { Point($0.middle - $0.half, $0.y) }, detail: 2), right = smooth(rows.map { Point($0.middle + $0.half, $0.y) }, detail: 2)
        let cloth = Drape(left: left.map(place), right: right.map(place))
        // `v` counts rows, so find a height among them.
        func v(_ y: Double) -> Double {
            let i = left.lastIndex { $0.y <= y } ?? 0
            guard i < left.count - 1 else { return 1 }
            return (Double(i) + (y - left[i].y) / (left[i + 1].y - left[i].y)) / Double(left.count - 1)
        }

        mesh.fill(Self.neck, look.shade, line: 0.8) { body(back($0)) }
        cloth.patch(-1...1, 0...1, look.cloth, detail: left.count - 1, &mesh)
        cloth.pattern(look.pattern, rows: look.garment == .robe ? 8 : 5, &mesh)
        if look.garment == .robe {
            cloth.belt(v(-52)...1, look.trim, line: 0.6, &mesh)
        } else if look.garment == .jacket { cloth.belt(v(-172)...1, look.trim, line: 0.6, &mesh) }
        // The front edge of the coat, open below the sash.
        let below = min(1, v(-236))
        if look.garment != .hakama { mesh.stroke([cloth.at(0.42, below), cloth.at(0.46, lerp(below, 1, 0.5)), cloth.at(0.38, 1)], .key, 0.6) }

        // Skin at the throat, then the collar crossing left over right.
        mesh.round([cloth.at(-0.55, 0), cloth.at(0.9, 0), cloth.at(0.62, v(-300)), cloth.at(0.36, v(-284))], look.shade, line: 0)
        func collar(_ u: [(Double, Double)]) {
            let line = smooth(u.map { cloth.at($0.0, v($0.1)) }, detail: 5)
            mesh.band(ribbon(line, width: { _ in 9.5 * look.height }), look.trim, line: 0.6)
        }
        collar([(0.92, -325), (0.78, -304), (0.44, -280), (0.10, -256)])
        collar([(-0.62, -325), (-0.10, -302), (0.34, -278), (0.62, -254)])

        cloth.edges(&mesh)
        if let apron = look.apron {
            let end = look.garment == .robe ? -84.0 : -150
            cloth.patch(-0.42...0.96, v(-246)...min(1, v(end)), apron, line: 0.8, detail: 8, &mesh)
            mesh.stroke([cloth.at(-0.1, min(1, v(end - 26))), cloth.at(0.62, min(1, v(end - 26)))], .key, 0.45)
        }
        let sash = look.garment == .robe ? -264.0 : -256
        cloth.belt(v(sash)...v(-233), look.sash, line: 0.9, &mesh)
        if look.garment == .robe, look.apron == nil { mesh.stroke([cloth.at(-1, v(-248)), cloth.at(0, v(-246)), cloth.at(1, v(-248))], look.trim, 0.7) }
    }

    /// Where a foot is. Flat on the ground for over half of each step, so it never slides.
    func foot(_ i: Int, _ pose: Pose) -> (ankle: Point, toe: Double, line: Double) {
        if look.rolls { return (Point(i == 0 ? 60 : 68, -44), 0, 0) }
        if look.sits { return (Point(i == 0 ? 46 : 64, -22), 0, 0) }
        let phase = (stride + (i == 0 ? 0 : 0.5)).truncatingRemainder(dividingBy: 1), down = 0.58, on = phase < down
        let reachOver = look.stride * Puppet.unitsPerTile * down / look.height
        let along = on ? 0.5 - phase / down : ramp(down, 1, phase) - 0.5
        let up = on ? 0 : sin(.pi * (phase - down) / (1 - down))
        let toe = on ? 24 * pow(clamp((phase / down - 0.72) / 0.28), 2) - 14 * pow(clamp(1 - phase / down * 6), 2) : lerp(24, -14, ramp(down, 1, phase))
        var ankle = lerp(Point(i == 0 ? -12 : 15, -22), Point(along * reachOver + 3, -22 - 24 * up), walk)
        ankle.y -= walk * max(0, toe) * 0.5
        // A child who jumps for joy leaves the ground.
        if look.thanks == .jump { ankle.y -= max(0, Self.hips.y - pose.hips.y) * 0.9 }
        return (ankle, toe * walk, along)
    }

    private func drawLegs(_ mesh: inout Mesh, _ pose: Pose, _ body: @escaping (Point) -> Point) {
        if look.garment == .hakama { return drawHakama(&mesh, pose, body) }
        for i in [1, 0] {
            let foot = foot(i, pose), hip = pose.hips + Point(i == 0 ? -8 : 10, 6)
            let bones = reach(from: hip, to: foot.ankle, 86, 84, bend: -1)
            let (limb, size) = limb(hip, bones.joint, bones.end, body), g = lerp(1, look.girth, 0.6)
            if look.garment == .jacket {
                let width = Limb.width(47 * g * size, 37 * g * size, (look.shoe == .boot ? 29 : 25) * size, swell: 0.04)
                mesh.limb(limb.cloth(to: look.shoe == .boot ? 1.7 : 1.92, cap: true, width: width), i == 0 ? look.legs : look.legs.darker, creased: true)
            } else {
                // Bare from the knee down, as far as the robe shows it.
                let width = Limb.width(28 * g * size, 24 * g * size, 15 * size, swell: 0.16)
                mesh.limb(limb.cloth(from: 0.7, width: width), i == 0 ? look.skin : look.shade, line: 0.8)
            }
            drawFoot(&mesh, foot, (limb, size), near: i == 0, body)
        }
    }

    private static let boot = Shape("M-14,-20C-16,-4 -17,8 -16,22L46,22C46,12 40,8 28,6C19,3 14,-6 13,-20Z")
    private static let tabi = Shape("M-10,-14C-12,0 -14,8 -13,19C4,22 26,22 40,19C42,12 36,7 27,5C17,1 11,-4 10,-14Z")
    private static let sole = Shape("M-16,17L42,17L42,22L-16,22Z")

    private func drawFoot(_ mesh: inout Mesh, _ foot: (ankle: Point, toe: Double, line: Double), _ leg: (limb: Limb, size: Double)?, near: Bool, _ body: (Point) -> Point) {
        let ankle = foot.ankle, way = Turn(foot.toe * degrees)
        func move(_ p: Point) -> Point { body(ankle + way(p)) }
        switch look.shoe {
        case .boot:
            let leather = near ? Ink.boot : .boot2
            if let leg { mesh.limb(leg.limb.cloth(from: 1.52, width: { lerp(37, 29, ramp(1.52, 1.95, $0)) * leg.size }), leather, line: 0.9) }
            mesh.fill(Self.boot, leather, line: 0.9, by: move)
            mesh.stroke([Point(-15, 15), Point(45, 15)].map(move), .key, 0.5)
        case .tabi:
            mesh.fill(Self.tabi, near ? .dark : .hair, line: 0.8, by: move)
            // The split beside the big toe.
            mesh.stroke([Point(29, 6), Point(31, 13)].map(move), .paperOut, 0.5)
            mesh.stroke([Point(-12, 16), Point(38, 16)].map(move), .paperOut, 0.5)
        case .sandal:
            mesh.fill(Self.tabi, .white, line: 0.8, by: move)
            mesh.fill(Self.sole, .straw, line: 0.7, by: move)
            mesh.stroke([Point(10, 3), Point(20, 10), Point(27, 17)].map(move), .sash, 1.1)
        }
    }

    /// Wide pleated trousers.
    private func drawHakama(_ mesh: inout Mesh, _ pose: Pose, _ body: @escaping (Point) -> Point) {
        let feet = [foot(0, pose), foot(1, pose)]
        for i in [1, 0] { drawFoot(&mesh, feet[i], nil, near: i == 0, body) }
        for i in [1, 0] {
            let g = look.girth, ink = i == 0 ? look.legs : look.legs.darker
            let top = pose.hips + Point(i == 0 ? -7 : 9, -40), low = feet[i].ankle + Point(2 + cloth.value * 30, -10)
            let knee = lerp(top, low, 0.5) + Point(6 * walk, 0)
            let line = bend(top, knee, low, fullness: 0.6, detail: 10)
            let cloth = ribbon(line, width: { lerp(50 * g, 66, $0) }), n = line.count
            mesh.band(cloth.map(body), ink)
            for f in [0.28, 0.5, 0.72] {
                mesh.stroke((2..<n).map { body(lerp(cloth[$0], cloth[2 * n - 1 - $0], f)) }, .key, 0.45)
            }
        }
    }

    // MARK: Arms

    private func arm(_ i: Int, _ pose: Pose) -> (shoulder: Point, elbow: Point, end: Point) {
        let shoulder = pose.chest(i == 0 ? Self.shoulders.near : Self.shoulders.far)
        // The elbow always bends the same way, so it cannot flip.
        let limb = reach(from: shoulder, to: shoulder + Self.soft(hand(i)), Self.arm.upper, Self.arm.lower, bend: 1)
        return (shoulder, limb.joint, limb.end)
    }

    /// The middle of a hand, for tests. Lengths as in `Task`.
    func handPlace(_ i: Int) -> Point { arm(i, pose).end }
    func elbowPlace(_ i: Int) -> Point { arm(i, pose).elbow }

    private func drawArm(_ mesh: inout Mesh, _ i: Int, _ pose: Pose, _ body: @escaping (Point) -> Point) {
        let arm = arm(i, pose), g = lerp(1, look.girth, 0.5)
        let (limb, size) = limb(arm.shoulder, arm.elbow, arm.end, body)
        let skin = i == 0 ? look.skin : look.shade, ink = i == 0 ? look.cloth : look.cloth.darker
        // Where the sleeve ends, and how wide it is there. Rolled ones leave the elbow free.
        let end: Double, wide: Double
        switch look.sleeve { case .long: (end, wide) = (1.62, 33); case .short: (end, wide) = (1.3, 33); case .rolled: (end, wide) = (0.8, 31) }
        mesh.limb(limb.cloth(from: look.sleeve == .rolled ? 0.6 : 1.1, width: Limb.width(22 * g * size, 18 * g * size, 11.5 * size)), skin, line: 0.9)
        drawHand(&mesh, i, pose, body)

        if look.sleeve == .long {
            // The bag of a kimono sleeve hangs from the forearm and swings a little late.
            let drop = 34.0, late = self.cloth.value * 26 + 1.5 * sin(time * 1.5 + Double(i))
            let from = lerp(arm.shoulder, arm.elbow, 0.8), middle = lerp(arm.elbow, arm.end, 0.1), to = lerp(arm.elbow, arm.end, end - 1)
            let bag = [from, to, to + Point(late - 1, drop), middle + Point(late - 3, drop + 5), from + Point(late * 0.5 - 6, drop * 0.55)]
            mesh.round(smooth(bag + [bag[0]], detail: 3).dropLast().map(body), ink)
        }
        let last = wide * lerp(1, g, 0.6) * size
        let cloth = limb.cloth(to: end, cap: true) { lerp(30 * g * size, last, ramp(0, end, $0)) }
        mesh.limb(cloth, ink, line: 0)
        if look.sleeve != .rolled || !isWaves {
            let detail = 14, down = (0...detail).map { Double($0) / Double(detail) }
            Drape(left: down.map { cloth.at(-1, $0) }, right: down.map { cloth.at(1, $0) }).pattern(look.pattern, rows: 3, detail: detail, &mesh)
        }
        mesh.stroke(cloth.edges, .key, 1, closed: true)
        mesh.creases(cloth)
        mesh.limb(limb.cloth(from: end - 0.13, to: end + 0.02) { _ in last + size }, look.sleeve == .rolled ? ink : look.trim, line: 0.7)
    }

    private var isWaves: Bool { if case .waves = look.pattern { true } else { false } }

    private func drawHand(_ mesh: inout Mesh, _ i: Int, _ pose: Pose, _ body: (Point) -> Point) {
        let arm = arm(i, pose), forearm = atan2(arm.end.y - arm.elbow.y, arm.end.x - arm.elbow.x)
        let holds = i == 0 ? pose.nearHolds : pose.farHolds, handle = i == 0 ? pose.nearHandle : pose.farHandle
        // Fingers go across a handle, as far as a wrist can turn. The sine has no jump when the arm passes the handle.
        let across = 0.5 * sin(2 * (handle + .pi / 2 - forearm)) * holds
        let sway = i == 0 ? pose.palm * (-0.55 + 0.16 * sin(time * 9.5 - 0.7)) : 0
        let angle = forearm + across + sway
        let end = body(arm.end), tip = body(arm.end + Point(cos(angle), sin(angle)) * 10)
        // Drawn in the world, so a mirrored figure has a mirrored hand. The thumb is in front, and the wrist turns it over smoothly.
        let palm = turn < 0 ? -1.0 : 1
        let hand = i == 0 ? pose.nearHand : pose.farHand
        hand.draw(&mesh, at: end, way: (tip - end) / (length(tip - end) + 1e-6), side: palm, size: look.height * (look.face == .child ? 1.02 : 0.94), i == 0 ? look.skin : look.shade)
    }

    // MARK: Head

    private func headPlace(_ pose: Pose) -> (Point) -> Point {
        // Once for all the points of a head.
        let neck = pose.chest(Point(2, -328)), angle = pose.lean * 0.35 + pose.nod, size = look.head, (c, s) = (cos(angle), sin(angle))
        return { neck + Point($0.x * size * c - $0.y * size * s, $0.x * size * s + $0.y * size * c) }
    }

    /// Hair that hangs behind the shoulders.
    private func drawBackHair(_ mesh: inout Mesh, _ pose: Pose, _ body: @escaping (Point) -> Point) {
        let head = headPlace(pose)
        func tail(_ root: Point, _ length: Double, _ from: Double, _ to: Double, _ width: Double, _ delay: Double = 0) {
            var line = [root], count = 8
            count = max(count, 2)
            for i in 0..<count {
                let f = Double(i) / Double(count - 1)
                let a = lerp(from, to, f) * degrees - hair.value * (0.4 + f) + 0.05 * f * sin(time * 1.7 - f * 2 + delay)
                line.append(line[i] + Point(cos(a), sin(a)) * (length / Double(count)))
            }
            let placed = smooth(line, detail: 2).map { body(head($0)) }
            mesh.band(ribbon(placed, width: { width * look.height * (0.75 + 0.5 * sin(.pi * min($0 * 1.1, 1))) * (1 - pow($0, 5) * 0.75) }), look.hairInk)
            mesh.stroke(Array(placed[2..<(placed.count - 3)]), look.hairShine, 0.7)
        }
        switch look.hair {
        case .ponytail: tail(Point(-42, -70), 104, 178, 82, 22)
        case .longTied: tail(Point(-40, -34), 128, 112, 88, 25)
        case .pigtails: tail(Point(-36, -34), 58, 140, 84, 19); tail(Point(-24, -20), 50, 118, 78, 17, 1.4)
        default: break
        }
        if look.hair == .bun || look.hair == .topBun {
            let at = look.hair == .bun ? Point(-51, -46) : Point(-26, -101)
            mesh.round(ellipse(at, 20, 18).map { body(head($0)) }, look.hairInk)
            mesh.stroke(Shape.kept("M-9,-6C-2,-12 8,-8 9,1").points.map { body(head(at + $0)) }, look.hairShine, 0.7)
        }
    }

    private func drawHead(_ mesh: inout Mesh, _ pose: Pose, _ body: @escaping (Point) -> Point) {
        let place = headPlace(pose)
        func head(_ p: Point) -> Point { body(place(p)) }
        let face = HeadArt.face(look.face)
        let isBald = look.hair == .none || look.hair == .fringe
        if isBald {
            // One outline round the skull and the face.
            mesh.stroke(HeadArt.skull.points.map(head), .key, 2, closed: true)
            mesh.stroke(face.points.map(head), .key, 2, closed: true)
            mesh.fill(HeadArt.skull, look.skin, line: 0, by: head)
            mesh.fill(face, look.skin, line: 0, by: head)
        } else { mesh.fill(face, look.skin, by: head) }
        let gazes = Point(1.8 * gaze.x, 1.4 * gaze.y)
        mesh.round(ellipse(Point(12.5, -18), 6.5, 3.9, detail: 12).map(head), look.skin == .umber ? .rib : .blush, line: 0)

        drawBeard(&mesh, head)
        drawEyes(&mesh, gazes, head)
        drawMouth(&mesh, head)
        if look.wrinkles {
            for line in HeadArt.wrinkles { mesh.stroke(line.map(head), look.shade, 0.6) }
        }

        let hair: Shape? = switch look.hair {
        case .none: nil
        case .short: HeadArt.short
        case .bob: HeadArt.bob
        case .swept: HeadArt.swept
        case .curls: HeadArt.curls
        case .fringe: HeadArt.fringe
        case .bun, .topBun, .pigtails, .ponytail, .longTied: HeadArt.full
        }
        if let hair {
            mesh.fill(hair, look.hairInk, by: head)
            if look.hair == .curls { for p in [Point(-28, -76), Point(-6, -82), Point(-42, -54), Point(14, -76), Point(-24, -52), Point(-38, -32)] {
                mesh.stroke((0...7).map { k in
                    let a = Double(k) * 0.75 + p.x
                    return head(p + Point(cos(a), sin(a)) * 7.5)
                }, look.hairShine, 0.65)
            } } else if look.hair != .fringe { for line in HeadArt.shine { mesh.stroke(line.map(head), look.hairShine, 0.7) } }
        }
        if look.hair == .bob || look.hair == .swept || look.hair == .longTied {} else {
            mesh.round(ellipse(Point(-14, -30), 5.6, 8, detail: 14).map(head), look.skin, line: 0.8)
            mesh.stroke([Point(-12.5, -34), Point(-16, -31), Point(-14, -26)].map(head), look.shade, 0.6)
        }
        if look.glasses {
            mesh.stroke(ellipse(Point(20, -34), 11.5, 11, detail: 20).map(head), .key, 0.8, closed: true)
            mesh.stroke(ellipse(Point(37, -35), 3.4, 9.5, detail: 16).map(head), .key, 0.7, closed: true)
            mesh.stroke([Point(9, -36), Point(-12, -34)].map(head), .key, 0.9)
        }
        drawCover(&mesh, head)
    }

    private func drawEyes(_ mesh: inout Mesh, _ gaze: Point, _ head: (Point) -> Point) {
        let glad = max(waving, thanking) > 0.4
        let brow = look.wrinkles ? HeadArt.oldBrow : HeadArt.brow
        let browInk: Ink = look.hair == .none ? .wood2 : look.hairInk == .white || look.hairInk == .silver ? .paperOut : look.hairInk
        mesh.stroke(brow.map { head($0 + Point(0, glad ? -2 : 0)) }, browInk, look.lashes ? 0.9 : 1.4)
        let open = blink < 0 ? abs(1 + blink / 0.07) : 1
        if glad { return mesh.stroke(HeadArt.happy.map(head), .key, 1.25) }
        if open < 0.25 { return mesh.stroke(HeadArt.shut.map(head), .key, 1.25) }
        let middle = Point(19.5, -33.5)
        func eye(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double) -> [Point] { ellipse(middle + Point(x, y * open), rx, ry * open, detail: 14).map(head) }
        mesh.round(eye(-0.5, 0, 7.4, look.lashes ? 5.2 : 4.7), .white, line: 0)
        mesh.round(eye(gaze.x, gaze.y, 4.2, 4.8), .boot2, line: 0)
        mesh.round(eye(gaze.x + 0.2, gaze.y, 2.5, 3), .hair, line: 0)
        mesh.round(eye(gaze.x + 1.3, gaze.y - 1.7, 1.3, 1.5), .white, line: 0)
        mesh.stroke(HeadArt.lid.map { head(Point($0.x, middle.y + ($0.y - middle.y) * open)) }, .key, look.lashes ? 1.2 : 0.95)
        if look.lashes { mesh.stroke([Point(11, -35), Point(7, -38)].map(head), .key, 0.8) }
    }

    private func drawMouth(_ mesh: inout Mesh, _ head: @escaping (Point) -> Point) {
        let words = talking * (0.5 + 0.5 * sin(time * 13)) * (0.6 + 0.4 * sin(time * 5.3))
        let calls = person == .keeper(.fishMarket) && engaged > 0.9 ? max(0, sin(time * 2.1)) * abs(sin(time * 8)) : 0
        let wide = max(words, calls), glad = max(waving, thanking, talking)
        if wide > 0.12 {
            mesh.round(ellipse(Point(24, -11), 5.5, 1.5 + 5 * wide, detail: 14).map(head), .lip, line: 0.7)
        } else if glad > 0.4 {
            mesh.fill(HeadArt.smile, .lip, line: 0.4, by: head)
            mesh.fill(HeadArt.teeth, .white, line: 0, by: head)
        } else { mesh.stroke(HeadArt.grin.map(head), look.lashes ? .lip : .key, 0.9) }
    }

    private func drawBeard(_ mesh: inout Mesh, _ head: @escaping (Point) -> Point) {
        switch look.beard {
        case .none: break
        case .full: mesh.fill(HeadArt.beard, look.hairInk, by: head); mesh.fill(HeadArt.moustache, look.hairInk, line: 0, by: { head($0 + Point(0, -1)) })
            for line in HeadArt.beardLines { mesh.stroke(line.map(head), look.hairShine, 0.6) }
        case .long:
            // The tip of a long beard is late to every move.
            mesh.fill(HeadArt.long, look.hairInk, line: 0.9) { p in head(p + Point(hair.value * -34 + 2 * sin(time * 1.4), 0) * clamp(p.y / 50)) }
            mesh.stroke([Point(16, 2), Point(20, 24), Point(23, 44)].map(head), look.hairShine, 0.6)
            mesh.fill(HeadArt.moustache, look.hairInk, line: 0.6, by: head)
        case .moustache: mesh.fill(HeadArt.moustache, look.hairInk, line: 0.7, by: head)
        case .stubble:
            for p in [Point(2, -4), Point(8, 0), Point(15, 3), Point(-4, -11), Point(23, 3), Point(30, -1), Point(-9, -19)] { mesh.stroke([p, p + Point(1, 3)].map(head), look.hairInk, 0.7) }
        }
    }

    private func drawCover(_ mesh: inout Mesh, _ head: @escaping (Point) -> Point) {
        func knot(_ at: Point, _ ink: Ink) {
            for (a, long) in [(150.0, 26.0), (112, 23)] {
                let angle = a * degrees - hair.value * 0.8 + 0.08 * sin(time * 2.3 + a)
                let line = (0...4).map { at + Point(cos(angle), sin(angle)) * (long * Double($0) / 4) }
                mesh.band(ribbon(line, width: { lerp(5, 11, $0) }).map(head), ink, line: 0.8)
            }
        }
        switch look.cover {
        case .none: break
        case .band(let ink):
            knot(Point(-48, -47), ink)
            mesh.band(ribbon(HeadArt.bandLine, width: { _ in 9 }).map(head), ink, line: 0.8)
        case .scarf(let ink), .spots(let ink):
            knot(Point(-48, -46), ink)
            mesh.fill(HeadArt.scarf, ink, by: head)
            if case .spots = look.cover { for p in [Point(-34, -62), Point(-18, -78), Point(2, -86), Point(-12, -60), Point(10, -70), Point(24, -76)] { mesh.round(ellipse(p, 3, 3, detail: 8).map(head), .cream, line: 0) } }
            mesh.stroke(Shape.kept("M31,-61C10,-66 -24,-56 -46,-48").points.map(head), .key, 0.5)
        case .straw:
            mesh.stroke([Point(-20, -52), Point(-6, -14), Point(10, 5)].map(head), .sash, 0.9)
            mesh.fill(HeadArt.straw, .straw, by: head)
            for line in HeadArt.strawLines { mesh.stroke(line.map(head), .wood, 0.6) }
        case .cap(let ink):
            mesh.fill(HeadArt.brim, .dark, by: head)
            mesh.fill(HeadArt.cap, ink, by: head)
            mesh.stroke(Shape.kept("M32,-66C8,-72 -22,-68 -46,-60").points.map(head), look.trim, 1.3)
            mesh.round(ellipse(Point(20, -78), 5, 5, detail: 12).map(head), .gold, line: 0.6)
        case .towel:
            mesh.fill(HeadArt.towel, .white, by: head)
            mesh.stroke([Point(-28, -96), Point(18, -100)].map(head), .sash, 0.8)
        }
    }

    // MARK: Chair

    private func wheel(_ mesh: inout Mesh, _ middle: Point, _ radius: Double, spokes: Int, _ body: (Point) -> Point) {
        let turned = stride * look.stride * Puppet.unitsPerTile / look.height / radius
        mesh.stroke(ellipse(middle, radius, radius, detail: 32).map(body), .key, 3.0, closed: true)
        mesh.stroke(ellipse(middle, radius, radius, detail: 32).map(body), .wood, 1.5, closed: true)
        for k in 0..<spokes {
            let a = turned + Double(k) * .pi / Double(spokes), way = Point(cos(a), sin(a)) * (radius - 3)
            mesh.stroke([middle - way, middle + way].map(body), .key, 0.8)
        }
        mesh.round(ellipse(middle, 7, 7, detail: 12).map(body), .gold, line: 0.7)
    }

    private func drawChairBack(_ mesh: inout Mesh, _ body: @escaping (Point) -> Point) {
        wheel(&mesh, Point(2, -58), 56, spokes: 4, body)
        mesh.fill(.kept("M-44,-238L-32,-238L-24,-112L-36,-112Z"), .wood, line: 0.9, by: body)
        mesh.fill(.kept("M-62,-240L-34,-240L-34,-230L-62,-230Z"), .wood, line: 0.8, by: body)
    }

    private func drawChairFront(_ mesh: inout Mesh, _ body: @escaping (Point) -> Point) {
        mesh.fill(.kept("M-40,-116L38,-116L38,-104L-40,-104Z"), .wood, line: 0.9, by: body)
        mesh.fill(.kept("M34,-114L44,-112L66,-24L56,-24Z"), .wood, line: 0.8, by: body)
        mesh.fill(.kept("M48,-24L98,-24L98,-17L48,-17Z"), .wood, line: 0.8, by: body)
        wheel(&mesh, Point(60, -13), 12, spokes: 2, body)
        wheel(&mesh, Point(-6, -58), 58, spokes: 4, body)
    }
}

extension Ink {
    /// The same cloth on the far side of the body, where less light falls.
    var darker: Ink {
        switch self {
        case .coat: .coat2
        case .coat2, .indigo, .trousers2: .dark
        case .trousers: .trousers2
        case .pine, .moss: .pine2
        case .plum, .sash, .tartan, .bear2: .tartan2
        case .teal: .pine
        case .mustard, .ginger2, .straw, .gold: .apricot
        case .tan, .rib, .ginger: .wood
        case .trim, .cream, .white: .fawn
        case .rose: .nose
        case .paperOut: .tabby
        default: self
        }
    }
}
