import Foundation
import GameCore

/// Elara, a Siamese with tabby points: a striped grey face, a cream chest, blue eyes and a ringed tail.
/// She sleeps in a curl until she is found, then hops into the miner's basket.
/// Call `update` once for each drawn frame, then `draw`.
///
/// Even asleep she is never still: she breathes, flicks an ear, twitches in a dream, and now and then
/// opens one eye when the lantern is near. Her eyes give light, so a glint in the dark is a hint.
public struct Elara: Sendable {
    /// True once she has landed in the basket. Set `miner.carriesElara` and stop drawing this one.
    public private(set) var isInBasket = false

    /// Where she is now, in tiles.
    var position: Vec2 { Vec2(origin.x / Puppet.unitsPerTile, origin.y / Puppet.unitsPerTile) }
    /// True until she is found.
    var isAsleep: Bool { foundFor == nil && !sits }

    private var time = 0.0
    private var origin = Point.zero
    private var home = Point.zero
    /// Where she hops to when she is found, close enough to be petted.
    private var spot: Point?
    private var foundFor: Double?
    private var leapFrom: Double?
    private let sits: Bool

    /// 0 curled up asleep, 1 with her head up.
    private var awake = Spring(hertz: 1.1, damping: 0.75)
    private var sitting = Spring(hertz: 1.6, damping: 0.6)
    private var ears = [Spring(hertz: 6, damping: 0.35), Spring(hertz: 6, damping: 0.35)]
    private var bob = Spring(hertz: 3, damping: 0.35)
    private var eyes = 0.0
    private var look = 0.0
    private var leap = 0.0
    private var facing = 1.0
    private var yawn: Double?
    private var nextFlick = 1.5
    private var minerIsNear = false

    /// Asleep on the ground. `position` is the middle of the tile's floor.
    public init(sleepingAt position: Vec2) { self.init(at: position, sits: false) }
    /// Sitting and awake, for the village once she has been brought home.
    public init(sittingAt position: Vec2) { self.init(at: position, sits: true) }
    init(riding: Bool) { self.init(at: Vec2(0, 0), sits: false); eyes = 1 }

    private init(at position: Vec2, sits: Bool) {
        self.sits = sits
        home = Point(position.x, position.y) * Puppet.unitsPerTile
        origin = home
        // Cats in different places should not breathe together.
        time = (position.x * 7.3 + position.y * 3.1).truncatingRemainder(dividingBy: 40)
        if sits {
            awake.value = 1
            sitting.value = 1
            eyes = 1
        }
    }

    /// Call when the game sends `.found(.elara)`.
    public mutating func found() { if foundFor == nil { foundFor = 0 } }

    /// - Parameter miner: where the miner is drawn, and `miner.basketRim` as the place to jump to.
    public mutating func update(_ dt: Double, miner: Vec2, basket: SIMD2<Double>) {
        let dt = min(dt, 0.1), count = max(1, Int((dt * 240).rounded()))
        for _ in 0..<count { step(dt / Double(count), Point(miner.x, miner.y) * Puppet.unitsPerTile, basket * Puppet.unitsPerTile) }
    }

    private mutating func step(_ dt: Double, _ miner: Point, _ basket: Point) {
        time += dt
        let gap = (miner - home) / Puppet.unitsPerTile, distance = length(gap)
        let near = distance < 1.4 || foundFor != nil
        if near, !minerIsNear, !sits, foundFor == nil { yawn = 0 }
        minerIsNear = near
        if let t = yawn { yawn = t < 1 ? t + dt : nil }

        let up = near || sits
        awake.step(toward: up ? 1 : 0, dt)
        look += ((up && distance < 5 ? clamp(gap.x, -1, 1) : 0) - look) * share(4, dt)
        let peeks = !up && distance < 6 && sin(time * 1.15) > 0.80
        eyes += ((up && awake.value > 0.45 || peeks ? 1 : 0) - eyes) * share(up ? 9 : 14, dt)
        twitch(dt)

        if let t = foundFor {
            foundFor = t + dt
            if t == 0, distance > 0.4, distance < 1.2, abs(gap.y) < 0.3 { spot = miner - Point(gap.x < 0 ? -1 : 1, 0) * 0.4 * Puppet.unitsPerTile }
            hop(t)
            // She waits to be petted, unless the miner is already leaving.
            if leapFrom == nil, t > 2.1 || t > 0.8 && distance > 1.5 { leapFrom = t }
        }
        sitting.step(toward: sits || (foundFor ?? 0) > 0.45 ? 1 : 0, dt)
        guard let leapFrom, let foundFor else { return }
        if let spot { home = spot }
        let t = (foundFor - leapFrom - 0.12) / 0.42
        leap = sin(.pi * clamp(t)) * (t < 0.5 ? ramp(0, 0.3, t) : 1)
        facing = basket.x < home.x ? 1 : -1
        guard t > 0 else { return }
        let k = clamp(t)
        origin = lerp(home, basket, k) - Point(0, 4 * k * (1 - k) * 0.3 * Puppet.unitsPerTile)
        isInBasket = t >= 1
    }

    /// A little jump over to the miner's knee.
    private mutating func hop(_ t: Double) {
        guard let spot, leapFrom == nil else { return }
        let k = clamp((t - 0.3) / 0.36)
        leap = 0.8 * sin(.pi * k)
        facing = spot.x < home.x || k >= 1 ? 1 : -1
        origin = lerp(home, spot, k) - Point(0, 4 * k * (1 - k) * 0.13 * Puppet.unitsPerTile)
    }

    private mutating func twitch(_ dt: Double) {
        nextFlick -= dt
        if nextFlick < 0 {
            ears[Int(time * 7) % 2].velocity += 9
            nextFlick = 1.1 + 2.3 * (sin(time * 57) + 1) / 2
        }
        for i in ears.indices { ears[i].step(dt) }
    }

    /// Keeps her alive while she rides in the basket.
    mutating func ride(_ dt: Double) {
        time += dt
        eyes = 1
        look = sin(time * 0.6)
        bob.step(toward: 2 * sin(time * 2), dt)
        twitch(dt)
    }

    // MARK: Drawing

    private static let scale = 0.74
    private static let curled = resample("M-92,0C-112,-38 -84,-92 -22,-98C44,-102 98,-66 98,-26C98,-8 88,0 76,0Z")
    private static let seated = resample("M-44,0C-60,-40 -46,-96 -26,-128C-10,-138 12,-138 24,-128C44,-96 60,-40 48,0Z")
    private static let leaping = resample("M-96,-34C-92,-66 -50,-84 0,-80C52,-78 88,-70 96,-48C92,-30 60,-26 20,-26C-30,-24 -70,-16 -96,-34Z")

    /// The same number of evenly spaced points from any outline, so that one can turn into another.
    private static func resample(_ path: String, count: Int = 44) -> [Point] {
        var line = outline(path)
        line.append(line[0])
        let steps = zip(line, line.dropFirst()).map { length($1 - $0) }
        let total = steps.reduce(0, +)
        var i = 0, passed = 0.0
        return (0..<count).map { k in
            let goal = total * Double(k) / Double(count)
            while i < steps.count - 1, passed + steps[i] < goal { passed += steps[i]; i += 1 }
            return lerp(line[i], line[i + 1], clamp((goal - passed) / max(steps[i], 1e-9)))
        }
    }

    private enum Art {
        static let head = Shape("M0,-36C-26,-37 -41,-20 -40,-3C-40,8 -35,15 -28,21C-20,29 -10,33 0,33C10,33 20,29 28,21C35,15 40,8 40,-3C41,-20 26,-37 0,-36Z")
        /// Cream over the muzzle, chin and lower cheeks.
        static let muzzle = Shape("M0,2C-9,3 -12,9 -20,11C-26,13 -31,12 -35,10C-32,16 -28,21 -24,24C-16,31 -8,33 0,33C8,33 16,31 24,24C28,21 32,16 35,10C31,12 26,13 20,11C12,9 9,3 0,2Z")
        static let bridge = Shape("M-5,-9C-4,-2 -9,4 -8,11L8,11C9,4 4,-2 5,-9Z")
        static let nose = Shape("M-7,9C-3,7 3,7 7,9C6,13 3,15 0,17C-3,15 -6,13 -7,9Z")
        static let ears = [-1.0, 1].map { side in
            (Shape(outline("M-38,-10C-44,-30 -46,-52 -38,-60C-28,-60 -14,-44 -8,-30Z").map { Point(-side * $0.x, $0.y) }),
             Shape(outline("M-33,-22C-38,-36 -39,-48 -35,-52C-28,-50 -20,-40 -16,-32Z").map { Point(-side * $0.x, $0.y) }))
        }
        /// The bars up her forehead, and the lines that run back from her eyes.
        static let bars = [
            "M-3,-13L3,-13L3.6,-33L-3.6,-33Z", "M-11,-16L-7,-17L-9,-34L-15,-33Z", "M11,-16L7,-17L9,-34L15,-33Z",
            "M-24,-17L-19,-18L-21,-32L-26,-29Z", "M24,-17L19,-18L21,-32L26,-29Z",
            "M-29,-4L-40,-4L-39,1Z", "M29,-4L40,-4L39,1Z", "M-26,5L-38,8L-35,12Z", "M26,5L38,8L35,12Z",
        ].map { Shape($0) }
        static let haunch = outline("M14,-4C8,-38 32,-62 66,-54")
        static let belly = Shape("M-40,-4C-44,-30 -30,-50 -12,-48C2,-46 8,-26 6,-4Z")
        /// The hind foot that she sleeps on, sole up.
        static let foot = Shape("M-34,-16C-54,-18 -76,-22 -92,-20C-106,-19 -112,-10 -108,-3C-104,2 -90,1 -80,0L-34,0Z")
        static let pads = [(Point(-88, -9), 7.0, 5.5), (Point(-101, -14), 3.4, 2.8), (Point(-104, -7), 3.2, 2.6), (Point(-98, -3), 3.2, 2.2)]
        static let tails = [
            [Point(80, -14), Point(66, -9), Point(44, -9), Point(12, -10), Point(-16, -11), Point(-38, -13)],
            [Point(34, -12), Point(62, -6), Point(86, -20), Point(92, -50), Point(84, -78), Point(94, -98)],
            [Point(88, -50), Point(114, -60), Point(138, -58), Point(160, -66), Point(180, -64), Point(196, -74)],
        ]
    }

    /// Replaces the mesh with the current pose, in the same tile coordinates as the game.
    public func draw(into mesh: inout Mesh) {
        mesh.clear()
        let sit = clamp(sitting.value, 0, 1.08), up = clamp(awake.value, 0, 1.1)
        let breath = sin(time * 1.9), swell = 1 + 0.032 * breath * (1 - leap)
        func world(_ p: Point) -> Point { origin + Point(p.x * facing, p.y) * Self.scale }
        func breathe(_ p: Point) -> Point { world(Point(p.x * (1 + 0.012 * breath), p.y * swell)) }
        func morph(_ a: Point, _ b: Point, _ c: Point) -> Point { lerp(lerp(a, b, sit), c, leap) }

        // The tail wraps round her asleep. Its tip is the last thing to rest.
        let flick = pow(max(0, sin(time * 0.83)), 6) * sin(time * 11) * 14 + 3 * sin(time * 1.3)
        let tail = smooth((0..<6).map { i -> Point in
            let f = Double(i) / 5
            var seat = Art.tails[1][i]
            seat.x += 9 * f * sin(time * 1.6 - f * 2.2)
            return morph(Art.tails[0][i] - Point(0, max(flick, -4) * f * f), seat - Point(0, flick * f * 0.5), Art.tails[2][i])
        }, detail: 6).map(world)
        if sit > 0.5 || leap > 0.1 { drawTail(&mesh, tail) }

        func leg(_ from: Point, _ to: Point, _ width: Double, _ ink: Ink) {
            let line = (0...6).map { world(lerp(from, to, Double($0) / 6)) }
            let edges = ribbon(line, width: { lerp(width, width * 0.75, $0) * Self.scale })
            mesh.band(edges, ink, line: 0)
            // Open at the top, where the leg runs into the body.
            for side in [edges[1..<7], edges[7..<13]] { mesh.stroke(Array(side), .key, 0.8) }
            if ink == .fawn { for k in [2, 4] { mesh.band(ribbon([line[k], line[k + 1]], width: { _ in width * 0.62 * Self.scale }), .tabby, line: 0) } }
        }
        if leap > 0.15 {
            leg(Point(70, -44), Point(70 + 58 * leap, -44 + 34 * leap), 24, .seal)
            leg(Point(-64, -40), Point(-64 - 52 * leap, -40 + 20 * leap), 20, .fawn)
        }

        let body = Self.curled.indices.map { breathe(morph(Self.curled[$0], Self.seated[$0], Self.leaping[$0])) }
        mesh.round(body, .cream, line: 0)
        drawCoat(&mesh, body)
        mesh.stroke(body, .key, 1, closed: true)

        if sit < 0.15, leap < 0.05 {
            mesh.fill(Art.belly, .cream, line: 0, by: breathe)
            mesh.stroke(Art.haunch.map(breathe), .tabby, 1.1)
        }
        if sit > 0.3, leap < 0.3 {
            // Front legs, unfolding as she sits up.
            let tall = 62 * ramp(0.3, 1, sit)
            for x in [-13.0, 13] {
                leg(Point(x, -tall - 4), Point(x - 1, -3), 21, .fawn)
                mesh.round(ellipse(Point(x - 3, -5), 13, 7, detail: 12).map(world), .fawn, line: 0.7)
            }
        }

        let raised = 46 * up * (1 - clamp(sit))
        // A dream: the paw under her chin twitches.
        let dreaming = (1 - clamp(up)) * pow(max(0, sin(time * 0.37 + 1)), 8)
        let curledHead = Point(-60 + 6 * up + 4 * look * up, -44 - raised - 1.6 * breath)
        if sit <= 0.5, leap < 0.1 {
            drawTail(&mesh, tail)
            let twitch = 0.05 * dreaming * sin(time * 26)
            func rest(_ p: Point) -> Point { world(Point(-34, 0) + turned(p - Point(-34, 0), twitch)) }
            mesh.fill(Art.foot, .seal, line: 0.8, by: rest)
            for (at, wide, high) in Art.pads { mesh.round(ellipse(at, wide, high, detail: 10).map(rest), .nose, line: 0) }
            if up > 0.05 {
                let neck = [Point(-44, -18), Point(-46, -26 - 24 * up), curledHead + Point(4, 20)].map(world)
                let edges = ribbon(neck, width: { lerp(66, 48, $0) * Self.scale })
                mesh.band(edges, .cream, line: 0)
                let front = facing * (edges[0].x - edges[5].x) < 0 ? Array(edges[0..<3]) : Array(edges[3..<6])
                mesh.stroke(smooth(front), .key, 0.9)
            }
        }
        let seatedHead = Point(3 * look, -156 - 1.8 * breath)
        // Asleep, her cheek lies on her foot.
        let tilt = lerp(lerp(-34, 0, clamp(up)), 0, sit) * degrees + 0.10 * look * up
        drawHead(&mesh, tilt: tilt, purr: breath) { world(morph(curledHead, seatedHead, Point(-108, -80)) + $0) }
    }

    /// Pale and dark rings, with a dark tip.
    private func drawTail(_ mesh: inout Mesh, _ line: [Point]) {
        func width(_ t: Double) -> Double {
            let end = clamp((t - 0.84) / 0.16)
            return (lerp(10, 23, ramp(0, 0.2, t)) * (1 - end * end).squareRoot() + 2) * Self.scale
        }
        let edges = ribbon(line, width: width), n = edges.count
        mesh.band(edges, .tabby, line: 0)
        for (from, to) in [(7, 10), (13, 16), (19, 22), (25, line.count - 1)] {
            mesh.band(Array(edges[from...to]) + Array(edges[(n - 1 - to)...(n - 1 - from)]), .seal, line: 0)
        }
        mesh.stroke(edges, .key, 1, closed: true)
    }

    /// Soft shading along her back, with faint bars. It follows the outline, so it holds in every pose.
    private func drawCoat(_ mesh: inout Mesh, _ body: [Point]) {
        let middle = body.reduce(.zero, +) / Double(body.count), last = 28
        func inward(_ i: Int, _ depth: Double) -> Point {
            let gap = middle - body[i]
            return body[i] + gap * min(depth * Self.scale / (length(gap) + 1e-6), 0.8)
        }
        func deep(_ i: Int) -> Double { sin(.pi * Double(i) / Double(last)) }
        let back = Array(0...last)
        mesh.band(back.map { body[$0] } + back.reversed().map { inward($0, 30 * deep($0) + ($0 % 2 == 0 ? 5 : 0)) }, .fawn, line: 0)
        for i in stride(from: 5, to: last - 2, by: 4) {
            mesh.band([body[i], inward(i, 11), inward(i, 23 * deep(i)), inward(i + 1, 11), body[i + 1], body[i + 1]], .tabby, line: 0)
        }
    }

    private func drawHead(_ mesh: inout Mesh, tilt: Double, purr: Double, by place: (Point) -> Point) {
        let way = Turn(tilt)
        func move(_ p: Point) -> Point { place(way(p)) }
        for (i, ear) in Art.ears.enumerated() {
            let base = i == 0 ? Point(26, -24) : Point(-26, -24)
            let turn = ears[i].value * (i == 0 ? 1.1 : -1.1) + (i == 0 ? 0.35 : -0.35) * leap
            let twitch = Turn(turn)
            func flick(_ p: Point) -> Point { move(base + twitch(p - base)) }
            mesh.fill(ear.0, .tabby, by: flick)
            mesh.fill(ear.1, .ear, line: 0, by: flick)
        }
        mesh.fill(Art.head, .tabby, line: 0, by: move)
        mesh.fill(Art.muzzle, .cream, line: 0, by: move)
        for bar in Art.bars { mesh.fill(bar, .seal, line: 0, by: move) }
        mesh.stroke(Art.head.points.map(move), .key, 1, closed: true)

        // A slow blink is how a cat says it trusts you.
        let slow = minerIsNear || sits ? pow(max(0, sin(time * 0.9)), 18) : 0
        let quick = time.truncatingRemainder(dividingBy: 3.7) < 0.12 ? 1.0 : 0
        let yawning = yawn.map { sin(.pi * $0) } ?? 0
        let open = eyes * (1 - max(slow, quick)) * (1 - ramp(0.2, 0.5, yawning))
        for side in [-1.0, 1] {
            let middle = Point(side * 18.5, -4)
            // Almond eyes: the outer corners sit higher.
            let slant = Turn(-side * 0.2)
            func eye(_ p: Point) -> Point { move(middle + slant(p)) }
            mesh.round(ellipse(.zero, 15.4, 12.2).map(eye), .cream, line: 0)
            // Asleep, only one eye opens for a look.
            let lid = side < 0 && awake.value < 0.3 && foundFor == nil && !sits && bob.value == 0 ? 0 : open
            if lid > 0.15 {
                mesh.round(ellipse(.zero, 11.4, 8.8 * lid).map(eye), .glowEye, line: 0.55)
                mesh.round(ellipse(Point(2.4 * look * facing, 0), 3.4, 6.4 * lid, detail: 12).map(eye), .dark, line: 0)
            } else {
                mesh.stroke([Point(-10, -1), Point(-4, 3), Point(4, 3), Point(10, -1)].map(eye), .key, 1.1)
            }
        }
        mesh.fill(Art.bridge, .apricot, line: 0, by: move)
        mesh.fill(Art.nose, .nose, line: 0.7, by: move)
        if yawning > 0.1 {
            mesh.round(ellipse(Point(0, 24), 8, 10 * yawning, detail: 12).map(move), .lip, line: 0.7)
        } else {
            mesh.stroke([Point(-8, 22), Point(-3, 23), Point(0, 17), Point(3, 23), Point(8, 22)].map(move), .key, 0.6)
        }
        for side in [-1.0, 1] {
            for k in [0.0, 1] {
                mesh.stroke([Point(side * 15, 17 + k * 3), Point(side * 54, 11 + k * 12 + purr)].map(move), .white, 0.55)
            }
        }
    }

    /// Her head and paws over the rim of the basket.
    func drawRiding(_ mesh: inout Mesh, at rim: Point, facing side: Double) {
        drawHead(&mesh, tilt: 0.08 * look, purr: 0) { rim + Point($0.x * side, $0.y) * 0.56 + Point(0, -20 + bob.value) }
        for x in [-13.0, 9] { mesh.round(ellipse(rim + Point(x, 5), 6.5, 5.5, detail: 12), .fawn, line: 0.7) }
    }
}
