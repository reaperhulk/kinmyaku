import Foundation
import GameCore

extension Miner {
    /// Replaces the mesh with the current pose, in the same tile coordinates as the game.
    /// Finn stands in front of her with her near arm round him, under his chin, so that his face shows when she holds him.
    /// His bear stays behind them both.
    public func draw(into mesh: inout Mesh, with finn: Finn? = nil) {
        mesh.clear()
        finn?.drawBear(&mesh)
        drawSmear(&mesh)
        // She puts the pickaxe aside to sit down, and keeps it off her back when Finn is there.
        if pickOut < 0.5, weights.sit < 0.5, loadSize > 0 {
            let onBack = lerp(Point(-52, -236), Point(-30, -270), pickOut * 2)
            drawPickaxe(&mesh, at: placeBody(onBack), angle: -98 * degrees + joints.chestAngle + basket.value * 0.0004, size: loadSize)
        }
        drawRocket(&mesh)
        drawHair(&mesh, MinerArt.locksBehind)
        drawLine(&mesh)
        drawLantern(&mesh)
        let gripping = joints.twoHanded >= 0.3 && pickOut >= 0.5
        if !gripping { drawArm(&mesh, joints.farArm, farHand, holds: farHold, 1, sleeve: .coat2, skin: .skin2) }
        if loadSize > 0 { drawBasket(&mesh) }
        drawLeg(&mesh, joints.farLeg, joints.farFoot, .trousers2, .boot2)
        drawLeg(&mesh, joints.nearLeg, joints.nearFoot, .trousers, .boot)
        drawCoat(&mesh)
        // Raised to the line, the arm goes up behind her head, so that her face still shows.
        let raised = pickOut < 0.5 && (weights.line > 0.5 || umbrella > 0.3 || hook.missed && hook.age < Hook.throwTime * 0.8)
        drawUmbrella(&mesh)
        if raised { drawArm(&mesh, joints.nearArm, nearHand, holds: pickWay, fitted, sleeve: .coat, skin: .skin) }
        drawHair(&mesh, MinerArt.lockBeyond)
        drawFace(&mesh)
        drawHair(&mesh, MinerArt.locksInFront)
        drawCrown(&mesh)
        drawHelmet(&mesh)
        drawRider(&mesh)
        drawPassenger(&mesh)
        finn?.draw(.body, &mesh)
        if gripping { drawArm(&mesh, joints.farArm, farHand, holds: farHold, 1, sleeve: .coat2, skin: .skin2) }
        if pickOut >= 0.5 { drawPickaxe(&mesh, at: place(joints.nearArm.end), angle: joints.pickAngle) }
        drawStamp(&mesh)
        if !raised { drawArm(&mesh, joints.nearArm, nearHand, holds: pickWay, fitted, sleeve: .coat, skin: .skin) }
        if let passenger, duck < 0.45 { passenger.drawPointingArm(&mesh, seat: backSeat, lean: backLean) }
        finn?.draw(.head, &mesh)
        drawBubbles(&mesh)
    }

    var side: Double { turn < 0 ? -1 : 1 }

    /// Places something held, so that it keeps its size and swings round its grip as the miner turns.
    private func held(_ p: Point, at grip: Point, angle: Double, scale: Double = 1) -> Point {
        let q = turned(p, angle) * scale
        return grip + Point(q.x * side * max(0.2, abs(sin(turn * .pi / 2))), q.y)
    }

    /// A cut of white paper behind the swinging pickaxe.
    private func drawSmear(_ mesh: inout Mesh) {
        guard smear.count > 4 else { return }
        let line = smear.map(\.point)
        let travelled = zip(line, line.dropFirst()).reduce(0) { $0 + length($1.1 - $1.0) }
        let strength = clamp((travelled - 60) / 80)
        guard strength > 0 else { return }
        mesh.band(ribbon(line, width: { 36 * pow($0, 1.5) * (1 - pow($0, 9)) * strength }), .smear, line: 0)
    }

    private func drawPickaxe(_ mesh: inout Mesh, at grip: Point, angle: Double, size: Double = 1) {
        let angle = Turn(angle), wide = side * max(0.2, abs(sin(turn * .pi / 2)))
        func move(_ p: Point) -> Point {
            let q = angle(p * size)
            return grip + Point(q.x * wide, q.y)
        }
        mesh.fill(MinerArt.handle, .wood, line: 0.9, by: move)
        mesh.fill(MinerArt.pickHead, .steel, by: move)
        mesh.fill(MinerArt.pickCollar, .wood2, line: 0.7, by: move)
    }

    /// The middle of a lock. The chain gives its fall, and the wave is laid over it.
    private func waved(_ i: Int) -> [Point] {
        let lock = MinerArt.locks[i], line = smooth(hair[i].points, detail: 4), last = line.count - 1
        // Stretched hair straightens and gathered hair curls up.
        let swing = lock.wave * turn * clamp(1 - 4 * curl.value, 0.45, 1.6), sway = 0.35 * sin(time * 1.4 + lock.phase)
        return line.indices.map { k in
            let t = Double(k) / Double(last), along = line[min(k + 1, last)] - line[max(k - 1, 0)]
            let normal = Point(-along.y, along.x) / (length(along) + 1e-6)
            return line[k] + normal * (swing * ramp(0, 0.35, t) * sin(2 * .pi * lock.turns * t + lock.phase + sway))
        }
    }

    /// How a lock swells and ends, and how a strand on it does.
    private static let belly = Profile { (0.66 + 0.44 * sin(.pi * pow($0, 0.8))) * (1 - pow($0, 4)) }
    private static let point = Profile { pow(sin(.pi * ($0 * 0.94 + 0.04)), 0.7) }

    private func drawHair(_ mesh: inout Mesh, _ range: Range<Int>) {
        // All the outlines come first, so the locks join into one head of hair with loose ends.
        let lines = range.map(waved)
        let edges = zip(range, lines).map { (i: Int, line: [Point]) -> [Point] in
            let full = MinerArt.locks[i].width
            let belly = Self.belly.widths(line)
            return ribbon(line, width: { full * belly($0) + 1.2 })
        }
        for edge in edges { mesh.stroke(edge, .key, 1.7, closed: true) }
        for (i, (line, edge)) in zip(range, zip(lines, edges)) {
            let lock = MinerArt.locks[i]
            func strand(_ from: Double, _ to: Double, _ width: Double, _ shift: Double, _ ink: Ink) {
                let full = width * lock.width, across = shift * lock.width * side
                let point = Self.point.widths(line, from: from, to: to)
                let band = ribbon(
                    line, from: from, to: to,
                    width: { full * point($0) },
                    shift: { across * (1 - $0 * $0 * 0.8) })
                mesh.band(band, ink, line: 0)
            }
            mesh.band(edge, .violet, line: 0)
            // Dark roots run down into the purple in points, and each wave catches the light.
            mesh.band(ribbon(line, to: lock.dark, width: { lock.width * 0.95 * (1 - $0) }), .hair, line: 0)
            strand(0, min(1, lock.dark + 0.5), 0.10, 0.34, .hair)
            strand(0.05, 0.92, 0.13, -0.36, .hair)
            strand(lock.dark * 0.6, 0.97, 0.26, 0.10, .streak)
            strand(lock.dark * 0.8, 0.86, 0.09, -0.16, .streak2)
        }
    }

    private func drawLantern(_ mesh: inout Mesh) {
        let end = place(joints.stickEnd)
        let handle = place(joints.stick - turned(Point(14, 0), joints.stickAngle))
        mesh.band(ribbon([handle, end], width: { _ in 6 }), .wood, line: 0.8)
        let angle = Turn(lantern.value), side = side
        func move(_ p: Point) -> Point {
            let q = angle((p + Point(0, 132)) * MinerArt.lanternScale)
            return end + Point(q.x * side, q.y)
        }
        let lit = lampLit > 0.4
        mesh.stroke([Point(0, -134), Point(0, -76)].map(move), .dark, 1)
        mesh.fill(MinerArt.lanternPaper, lit ? .glowPaper : .paperOut, by: move)
        if lit { mesh.fill(MinerArt.lanternCore, .glowCore, line: 0, by: move) }
        for rib in MinerArt.lanternRibs { mesh.stroke(rib.map(move), .rib, 0.45) }
        mesh.fill(MinerArt.lanternTop, .dark, line: 0, by: move)
        mesh.fill(MinerArt.lanternFoot, .dark, line: 0, by: move)
        let tassel = move(Point(0, 108)) + Point(-lantern.velocity * 0.8 * side, 0)
        mesh.stroke([move(Point(0, 78)), tassel], .sash, 1.6)
    }

    /// The basket and the pickaxe make room when Finn climbs on.
    private var loadSize: Double { passenger == nil ? 1 : 1 - ramp(-0.55, -0.15, lift) }

    private func drawBasket(_ mesh: inout Mesh) {
        let bounce = Point(0, clamp(basket.value * 0.05, -6, 6)), loadSize = loadSize, body = body
        func move(_ p: Point) -> Point { body(lerp(Point(-46, -250), p, loadSize)) + bounce }
        for (spot, ore) in zip(MinerArt.load, load).reversed() where !carriesElara {
            let ink: Ink = switch ore { case .copper: .copper; case .silver: .silver; case .amethyst: .amethyst; case .gold: .gold; case .opal: .opal; case .pearl: .pearl }
            mesh.round([Point(-9, 3), Point(-6, -6), Point(2, -9), Point(9, -3), Point(6, 7), Point(-4, 8)].map { move(spot + $0) }, ink, line: 0.8)
        }
        mesh.fill(MinerArt.basket, .straw, by: move)
        for line in MinerArt.weave { mesh.stroke(line.map(move), .key, 0.6) }
    }

    /// Finn on her back, with the cloth tied over her shoulder and round her waist.
    private func drawPassenger(_ mesh: inout Mesh) {
        guard let passenger else { return }
        let tied = ramp(0.8, 1, lift), seat = backSeat, body = body
        if tied > 0.05 {
            for (line, width) in [(MinerArt.waistTie, 13.0), (MinerArt.shoulderTie, 14)] {
                mesh.band(ribbon(line.map(body.callAsFunction), width: { _ in width * tied }), .teal, line: 0.8 * tied)
            }
        }
        passenger.drawOnBack(&mesh, seat: seat, lean: backLean, duck: duck, cloth: tied)
        // Under water he has a bubble of his own.
        guard weights.wet > 0.05 else { return }
        let middle = seat + Point(6 * side, -84), size = 86 * ramp(0, 0.8, weights.wet) + 1.2 * sin(time * 3)
        mesh.stroke(ellipse(middle, size, size, detail: 32), .white, 1.1, closed: true)
        mesh.stroke((0...6).map { i in let a = 3.5 + Double(i) * 0.12; return middle + Point(cos(a), sin(a)) * (size * 0.86) }, .white, 1.6)
    }

    /// Elara looks out over the rim, in front of the hair so that she can be seen.
    private func drawRider(_ mesh: inout Mesh) {
        guard carriesElara else { return }
        let seat = placeBody(riderSeat) + Point(0, clamp(basket.value * 0.05, -6, 6))
        rider.drawRiding(&mesh, at: seat, facing: side)
        // Under water Elara has a bubble of her own.
        guard weights.wet > 0.05 else { return }
        let middle = seat + Point(0, -22), size = 46 * ramp(0, 0.8, weights.wet) + 1.2 * sin(time * 3)
        mesh.stroke(ellipse(middle, size, size * 0.96, detail: 28), .white, 1.1, closed: true)
        mesh.stroke((0...6).map { i in let a = 3.5 + Double(i) * 0.14; return middle + Point(cos(a), sin(a)) * (size * 0.8) }, .white, 1.6)
    }

    private func drawLeg(_ mesh: inout Mesh, _ leg: Joints.Limb, _ footAngle: Double, _ cloth: Ink, _ leather: Ink) {
        let limb = Limb(root: place(leg.root), joint: place(leg.middle), end: place(leg.end)), trousers = Limb.width(50, 38, 27)
        let bare = weights.sit > 0.5
        if !bare { mesh.limb(limb.cloth(to: 1.8, cap: true, width: trousers), cloth, creased: true) }

        let down = leg.end - leg.middle
        let shin = atan2(down.y, down.x) - .pi / 2
        let foot = clamp(footAngle, shin - 0.8, shin + 0.75)
        let stand = stand, flat = Turn(foot), up = Turn(shin)
        func move(_ p: Point) -> Point {
            // The ankle bends between the foot and the shin.
            let q = leg.end + (p.y >= 2 ? flat(p) : p.y <= -20 ? up(p) : turned(p, lerp(foot, shin, 1 - ramp(-20, 2, p.y))))
            return stand(q, about: leg.end.x, least: 0.6)
        }
        if bare {
            drawBareLeg(&mesh, limb, width: 1, skin: cloth == .trousers ? .skin : .skin2, by: move)
            // Trousers rolled up to the knee.
            mesh.limb(limb.cloth(to: 1.18, cap: true, width: trousers), cloth, creased: true)
            mesh.limb(limb.cloth(from: 1.12, to: 1.3, width: { _ in 40 }), cloth, line: 0.9)
            return
        }
        // The boots come up over the calf, and end in a cuff.
        let shaft = limb.cloth(from: 1.4, width: { lerp(37, 27, ramp(1.45, 1.95, $0)) }).edges
        // Both outlines, then both fills, so that the boot is one piece.
        mesh.stroke(shaft, .key, 1.8, closed: true)
        mesh.stroke(MinerArt.foot.points.map(move), .key, 1.8, closed: true)
        mesh.band(shaft, leather, line: 0)
        mesh.fill(MinerArt.foot, leather, line: 0, by: move)
        mesh.limb(limb.cloth(from: 1.38, to: 1.5, width: { _ in 39 }), leather, line: 0.8)
        mesh.stroke(MinerArt.soleLine.map(move), .key, 0.6)
    }

    private func drawArm(_ mesh: inout Mesh, _ arm: Joints.Limb, _ hand: Hand, holds: Point, _ fit: Double, sleeve: Ink, skin: Ink) {
        let limb = Limb(root: place(arm.root), joint: place(arm.middle), end: place(arm.end))
        mesh.limb(limb.cloth(from: 1.3, width: { lerp(19, 12, ramp(1.3, 1.9, $0)) }), skin, line: 0.9)
        // The sleeve is close at the shoulder and wide at its end.
        let wide = { (t: Double) in t < 1 ? lerp(31, 27, t) : lerp(27, 34, ramp(1, 1.5, t)) }
        mesh.limb(limb.cloth(to: 1.55, cap: true, width: wide), sleeve, creased: true)
        mesh.limb(limb.cloth(from: 1.42, to: 1.57, width: { _ in 35 }), .trim, line: 0.7)

        // An empty hand carries on along the arm. A full one lies square across what it holds.
        let free = limb.angle, square = atan2(holds.x * side, -holds.y * side)
        let angle = free + (square - free).remainder(dividingBy: 2 * .pi) * fit
        hand.draw(&mesh, at: limb.end, way: Point(cos(angle), sin(angle)), side: side, size: 1.08, skin)
    }

    /// The directions of what the hands hold: the pickaxe or the lantern's stick.
    private var pickWay: Point { held(Point(1, 0), at: .zero, angle: joints.pickAngle) }
    private var farHold: Point { lerp(place(joints.stickEnd) - place(joints.stick), pickWay, joints.twoHanded) }

    /// Turns each hand toward the shape that suits what it is doing.
    mutating func shapeHands(_ dt: Double) {
        let cycle = idleTime.truncatingRemainder(dividingBy: 17)
        var shape = Hand.relaxed.mixed(.grip, 0.55 * weights.run), rate = 16.0
        if (7.9...10.2).contains(cycle) || weights.swim > 0.4 || weights.sit > 0.5 { shape = .flat }
        if weights.air > 0.5 || weights.wall > 0.4 || weights.skid > 0.5 || weights.steam > 0.4 { shape = .open }
        switch act?.kind {
        case .hurt, .cheer, .shrug: shape = .open
        case .kneel, .hug: shape = .flat
        case .showStamp: shape = .grip
        default: break
        }
        let holds = pickOut > 0.45 || umbrella > 0.3 || weights.line > 0.3 || hook.missed && hook.age < Hook.throwTime
        if holds || weights.beam > 0.3 { (shape, rate) = (.grip, 40) }
        // The line runs up out of her fist, so only the pickaxe turns the hand.
        fitted += ((pickOut > 0.45 ? 1 : 0) - fitted) * share(24, dt)
        nearHand = nearHand.mixed(shape, share(rate, dt))
    }

    private func drawCoat(_ mesh: inout Mesh) {
        let body = body
        mesh.fill(MinerArt.neckSkin, .skin2, line: 0, by: body.callAsFunction)
        for line in MinerArt.neckLines { mesh.stroke(line.map(body.callAsFunction), .key, 0.8) }
        mesh.fill(MinerArt.coat, .coat, by: body.callAsFunction)
        mesh.fill(MinerArt.hem, .trim, line: 0.7, by: body.callAsFunction)
        mesh.fill(MinerArt.collar, .trim, line: 0.8, by: body.callAsFunction)
        mesh.fill(MinerArt.coatEdge, .trim, line: 0.6, by: body.callAsFunction)
        mesh.stroke(MinerArt.strap.map(body.callAsFunction), .wood, 2.6)
        for (end, width) in zip(sashEnds, [12.0, 10]) {
            mesh.band(ribbon(smooth(end.points), width: { width * lerp(0.7, 1, $0) }), .sash, line: 0.8)
        }
        mesh.fill(MinerArt.sash, .sash, by: body.callAsFunction)
    }

    private enum Eyes { case open(Double), shut, happy }
    private var eyes: Eyes {
        switch act?.kind {
        case .hurt: return .shut
        case .wake where act!.time < 1: return .shut
        case .cheer, .showStamp, .kneel, .hug: return .happy
        default: break
        }
        guard blinkIn < 0 else { return .open(1) }
        let open = abs(1 + blinkIn / 0.07)
        return open > 0.25 ? .open(open) : .shut
    }

    private func drawFace(_ mesh: inout Mesh) {
        let face = face
        mesh.fill(MinerArt.face, .skin, by: head.callAsFunction)
        mesh.round(MinerArt.blush.map(face.callAsFunction), .blush, line: 0)
        switch eyes {
        case .shut: mesh.stroke(MinerArt.shut.map(face.callAsFunction), .key, 1.4)
        case .happy: mesh.stroke(MinerArt.happy.map(face.callAsFunction), .key, 1.4)
        case .open(let open):
            let s = MinerArt.headScale
            func eye(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double) -> [Point] {
                ellipse(Point(x, y), rx, ry, detail: 14).map { face(MinerArt.eye + Point($0.x, $0.y * open) * s) }
            }
            mesh.round(eye(-1, 0, 12, 8), .white, line: 0)
            mesh.round(eye(2, 0, 6.8, 7.8), .boot2, line: 0)
            mesh.round(eye(2.4, 0, 4, 5), .hair, line: 0)
            mesh.round(eye(4.4, -3, 2.2, 2.6), .white, line: 0)
            mesh.stroke(MinerArt.lid.map { face(Point($0.x, MinerArt.eye.y + ($0.y - MinerArt.eye.y) * open)) }, .key, 1.3)
        }
        let frown = Point(0, 3 * weights.dig)
        mesh.stroke(MinerArt.brow.map { face($0 + frown) }, .key, 0.85)

        let gasps = act?.kind == .hurt || weights.wall > 0.5 || weights.steam > 0.5
        if gasps {
            mesh.fill(MinerArt.open, .lip, line: 0, by: face.callAsFunction)
        } else {
            // She holds her breath, unless she has the helmet.
            let firm = weights.dig > 0.5 || surface != nil && helmet < 0.5 || act?.kind == .wake || lampLit < 0.5
            guard !firm else { return mesh.stroke(MinerArt.firm.map(face.callAsFunction), .lip, 1.3) }
            mesh.fill(MinerArt.smile, .lip, line: 0, by: face.callAsFunction)
            mesh.fill(MinerArt.teeth, .white, line: 0, by: face.callAsFunction)
        }
    }

    private func drawCrown(_ mesh: inout Mesh) {
        if helmet < 0.5 { for (end, width) in zip(bandEnds, [8.0, 7]) {
            mesh.band(ribbon(smooth(end.points), width: { width * lerp(0.5, 1, $0) }), .sash, line: 0.8)
        } }
        let head = head
        mesh.fill(MinerArt.cap, .violet, line: 0, by: head.callAsFunction)
        for streak in MinerArt.crownStreaks { mesh.band(streak.edges.map(head.callAsFunction), streak.ink, line: 0) }
        mesh.stroke(MinerArt.capLine.map(head.callAsFunction), .key, 1)
        mesh.stroke(MinerArt.parting.map(head.callAsFunction), .key, 0.6)
        mesh.band(MinerArt.headbandEdges.map(head.callAsFunction), .sash, line: 0.7)
    }

    /// The travel stamp just found, held up for a look.
    private func drawStamp(_ mesh: inout Mesh) {
        guard let act, act.kind == .showStamp, pickOut < 0.5 else { return }
        let size = ramp(0.1, 0.25, act.time) * (1 - ramp(1.25, 1.45, act.time))
        guard size > 0.02 else { return }
        let grip = place(joints.nearArm.end)
        func card(_ x: Double, _ y: Double) -> Point { grip + turned(Point(x, y) * size, -0.12 + 0.06 * sin(act.time * 7)) }
        mesh.round([card(-19, -48), card(19, -48), card(19, 2), card(-19, 2)], .white)
        mesh.round(ellipse(Point(0, -25), 11, 11, detail: 14).map { card($0.x, $0.y) }, .sash, line: 0.6)
    }
}

/// A shin and a foot without a boot.
func drawBareLeg(_ mesh: inout Mesh, _ limb: Limb, width: Double, skin: Ink, by move: (Point) -> Point) {
    let shin = limb.cloth(from: 1.1, width: { Limb.width(30, 27, 17)($0) * width }).edges
    mesh.stroke(shin, .key, 1.8, closed: true)
    mesh.stroke(MinerArt.bareFoot.points.map(move), .key, 1.8, closed: true)
    mesh.band(shin, skin, line: 0)
    mesh.fill(MinerArt.bareFoot, skin, line: 0, by: move)
    for toe in MinerArt.toes { mesh.stroke(toe.map(move), .key, 0.6) }
}
