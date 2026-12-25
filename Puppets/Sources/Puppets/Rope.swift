import Foundation
import GameCore

/// The grapple line: a straw rope with a three-pointed hook that flies out, holds, and springs back.
struct Rope: Sendable {
    private var end = Point.zero, hand = Point.zero
    private var way = Point(0, -1)
    /// Seconds since it was thrown or let go.
    private var age = 0.0
    private enum Phase: Sendable { case away, holding, returning }
    private var phase = Phase.away

    var isShown: Bool { phase != .away }

    private static let throwTime = 0.07, returnTime = 0.18, missLength = 2.2

    mutating func update(_ dt: Double, line: Player.Line?, hand: SIMD2<Double>, aim: Vec2, facing: Double, events: [Event]) {
        self.hand = hand
        age += dt
        if let line {
            if phase != .holding { (phase, age) = (.holding, 0) }
            end = Point(line.end.x, line.end.y)
        } else if phase == .holding {
            (phase, age) = (.returning, 0)
        } else if events.contains(.grappleMissed) {
            let push = Point(aim.x, aim.y)
            let throwWay = length(push) > 0.35 ? push / length(push) : Point(facing * 0.5, -0.866)
            (phase, age, end) = (.returning, 0, hand + throwWay * Self.missLength)
        }
        if phase == .returning, age > Self.returnTime { phase = .away }
        if length(end - hand) > 0.05 { way = (end - hand) / length(end - hand) }
    }

    func draw(into mesh: inout Mesh) {
        mesh.clear()
        let out = phase == .holding ? min(age / Self.throwTime, 1) : 1 - age / Self.returnTime
        let tip = hand + (end - hand) * max(out, 0.05), far = length(tip - hand)
        // It leaves the hand in waves and is pulled straight at once.
        let slack = phase == .holding ? 0.16 * exp(-age * 16) : 0.12 * (1 - out)
        let side = Point(-way.y, way.x)
        let points = (0...20).map { index -> Point in
            let part = Double(index) / 20
            let wave = sin(part * (4 + far * 2) - age * 40) * slack * sin(part * .pi)
            return (hand + (tip - hand) * part + side * wave) * Puppet.unitsPerTile
        }
        mesh.band(ribbon(points, width: { _ in 13 }), .straw)

        // The hook is drawn pointing up, then turned along the rope.
        func turned(_ x: Double, _ y: Double) -> Point { tip * Puppet.unitsPerTile + side * x - way * y }
        for bend in [-1.0, 1.0] {
            let prong = [turned(0, 26), turned(bend * 26, 18), turned(bend * 40, -6), turned(bend * 36, -28)]
            mesh.band(ribbon(prong, width: { 14 * (1 - 0.7 * $0) }), .steel)
        }
        mesh.band(ribbon([turned(0, 44), turned(0, 10), turned(0, -38)], width: { 15 * (1 - 0.7 * $0) }), .steel)
        mesh.round((0..<10).map { turned(9 * cos(Double($0) * .pi / 5), 34 + 9 * sin(Double($0) * .pi / 5)) }, .gold)
    }
}
