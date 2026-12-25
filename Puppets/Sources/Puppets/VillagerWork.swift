import Foundation
import GameCore

/// Where something held in the hand is, and how far it has turned. Its handle runs along x from the grip.
struct Placement {
    var at: Point
    var angle: Double

    init(_ x: Double, _ y: Double, _ angle: Double = 0) { at = Point(x, y); self.angle = angle * degrees }
    func callAsFunction(_ p: Point) -> Point { at + turned(p, angle) }
    static func mix(_ a: Placement, _ b: Placement, _ t: Double) -> Placement {
        var out = a
        out.at = lerp(a.at, b.at, t)
        out.angle = lerp(a.angle, b.angle, t)
        return out
    }
}

/// One moment of somebody's trade. Lengths are for an adult 1.0 tall who faces right with the feet at 0,0.
struct Task {
    /// What a hand is doing.
    enum Hold {
        /// Closed round the tool, at this point of it.
        case tool(Point)
        /// Closed round a second tool.
        case second(Point)
        /// Lying on something, or steadying it.
        case at(Point, Hand)
        /// Nothing, so it stays where it would be anyway.
        case free
    }

    var tool = Placement(0, 0), second: Placement?
    var near = Hold.free, far = Hold.free
    var lean = 0.0, nod = 0.0, crouch = 0.0
    /// 0 to 1, for sparks, drops, ringing and the like: how long ago the last blow landed.
    var since = 1.0
}

/// 0 at rest and 1 with the arm raised: up slowly, down fast, then a short rest. Smooth all the way.
private func blowing(_ t: Double, _ period: Double) -> (height: Double, since: Double) {
    let p = t / period - (t / period).rounded(.down)
    let up = ramp(0.16, 0.62, p) * (1 - ramp(0.70, 0.90, p))
    return (up, (p < 0.88 ? p + 0.12 : p - 0.88))
}

private func swing(_ t: Double, _ period: Double, _ shift: Double = 0) -> Double { sin(2 * .pi * (t / period + shift)) }

extension Repair {
    /// Seconds from one stroke of the trade to the next, and the share of that time at which it lands.
    var stroke: (period: Double, at: Double) {
        switch self {
        case .lanterns, .assayOffice: (5.4, 0)
        case .workshop: (1.15, 0.88)
        case .lift: (2.8, 0)
        case .teahouse: (5, 0)
        case .bathhouse: (2.6, 0)
        case .forge: (1.5, 0.88)
        case .stampOffice: (2.4, 0.44)
        case .storehouse: (5.6, 0)
        case .carpenter: (1.3, 0)
        case .toolmaker: (1.5, 0)
        case .herbGarden: (5.2, 0)
        case .observatory: (7, 0)
        case .glassworks: (6.8, 0)
        case .pottery: (8, 0)
        case .windmill: (2, 0.88)
        case .fishMarket, .shrine: (2.4, 0)
        case .boathouse: (2.1, 0)
        case .pagoda: (3.8, 0.88)
        case .festivalHall: (1.2, 0.88)
        }
    }

    /// Where the tools lie when nobody holds them.
    var laidDown: (tool: Placement, second: Placement?) {
        switch self {
        case .lanterns: (Placement(56, -150, -84), nil)
        case .workshop: (Placement(66, -186, 0), nil)
        case .lift: (Placement(78, -222, 0), nil)
        case .teahouse: (Placement(84, -168, 0), nil)
        case .bathhouse: (Placement(56, -205, 72), nil)
        case .forge: (Placement(66, -166, -8), Placement(66, -160, 0))
        case .stampOffice: (Placement(76, -196, 0), nil)
        case .assayOffice: (Placement(72, -274, 0), nil)
        case .storehouse: (Placement(88, -166, 0), nil)
        case .carpenter: (Placement(62, -184, 4), nil)
        case .toolmaker: (Placement(76, -186, 0), nil)
        case .herbGarden: (Placement(62, -158, 0), nil)
        case .observatory: (Placement(74, -178, -4), nil)
        case .glassworks: (Placement(50, -200, 24), nil)
        case .pottery: (Placement(74, -186, 0), nil)
        case .windmill: (Placement(54, -190, 52), nil)
        case .fishMarket: (Placement(80, -186, 0), nil)
        case .boathouse: (Placement(56, -196, 86), nil)
        case .pagoda: (Placement(62, -190, 0), nil)
        case .festivalHall: (Placement(66, -240, -14), Placement(72, -244, -14))
        case .shrine: (Placement(46, -254, 68), nil)
        }
    }

    func task(_ t: Double) -> Task {
        var task = Task(), hands = (near: Task.Hold.tool(.zero), far: Task.Hold.free)
        switch self {
        case .lanterns:
            // Up to the wick, a little wait for the flame to catch, and down again.
            let up = 0.5 - 0.5 * cos(2 * .pi * t / 5.4)
            task.tool = Placement(44, lerp(-196, -214, up), lerp(-62, -40, up))
            hands.far = .tool(Point(40, 0))
            task.nod = -0.16 * up
        case .workshop:
            let blow = blowing(t, 1.15)
            task.tool = Placement(lerp(66, 48, blow.height), lerp(-206, -252, blow.height), lerp(8, -58, blow.height))
            hands.far = .at(Point(84, -190), .grip)
            task.lean = 0.10; task.nod = 0.10; task.since = blow.since
        case .lift:
            // The handle of the winch goes round.
            let a = 2 * .pi * t / 2.8
            task.tool = Placement(78 + 24 * cos(a), -224 + 24 * sin(a), 0)
            task.lean = 0.05 + 0.04 * cos(a)
            hands.far = .at(Point(84, -276), .flat)
        case .teahouse:
            let offer = 0.5 + 0.5 * swing(t, 5)
            task.tool = Placement(lerp(62, 74, offer), lerp(-226, -234, offer) + 1.5 * swing(t, 1.9), 0)
            hands = (.tool(Point(-22, 5)), .tool(Point(18, 6)))
            task.lean = 0.10 * offer; task.nod = 0.06 * offer
        case .bathhouse:
            let s = swing(t, 2.6)
            task.tool = Placement(50 + 5 * s, -262, 66 + 9 * s)
            hands = (.tool(Point(52, 0)), .tool(.zero))
            task.lean = 0.08 + 0.03 * s
        case .forge:
            let blow = blowing(t, 1.5)
            task.tool = Placement(lerp(62, 40, blow.height), lerp(-190, -258, blow.height), lerp(10, -48, blow.height))
            task.second = Placement(66, -172, 12)
            hands.far = .second(.zero)
            task.lean = lerp(0.16, 0.02, blow.height); task.since = blow.since
        case .stampOffice:
            // From the ink pad to the letter and back.
            let p = t / 2.4 - (t / 2.4).rounded(.down)
            let over = ramp(0.10, 0.40, p) * (1 - ramp(0.60, 0.92, p))
            let high = sin(.pi * ramp(0.10, 0.44, p)) + sin(.pi * ramp(0.56, 0.92, p))
            task.tool = Placement(lerp(76, 48, over), -196 - 20 * high, 0)
            hands.far = .at(Point(30, -178), .flat)
            task.lean = 0.10; task.nod = 0.14; task.since = p > 0.44 ? p - 0.44 : 1
        case .assayOffice:
            task.tool = Placement(72, -284 + 2 * swing(t, 3.1), 3 * swing(t, 2.7))
            let add = 0.5 + 0.5 * swing(t, 5.4)
            hands.far = .at(Point(lerp(84, 92, add), lerp(-214, -234, add)), .relaxed)
            task.nod = 0.06; task.lean = 0.05
        case .storehouse:
            let up = ramp(0.08, 0.36, t / 5.6 - (t / 5.6).rounded(.down)) * (1 - ramp(0.62, 0.92, t / 5.6 - (t / 5.6).rounded(.down)))
            task.tool = Placement(lerp(80, 66, up), lerp(-174, -258, up), -6 * up)
            hands = (.tool(Point(-24, 20)), .tool(Point(10, 22)))
            task.crouch = 22 * (1 - up); task.lean = lerp(0.24, -0.06, up)
        case .carpenter:
            let s = swing(t, 1.3)
            task.tool = Placement(64 + 15 * s, -200 + 5 * s, 18)
            hands.far = .at(Point(76, -188), .flat)
            task.lean = 0.25 + 0.04 * s; task.nod = 0.08
        case .toolmaker:
            let s = swing(t, 1.5)
            task.tool = Placement(74 + 14 * s, -190, 0)
            hands = (.tool(Point(-22, -2)), .tool(Point(14, -4)))
            task.lean = 0.16 + 0.04 * s; task.nod = 0.12
        case .herbGarden:
            let pour = ramp(-0.35, 0.45, swing(t, 5.2))
            task.tool = Placement(58, -206, 30 * pour)
            hands.far = .at(Point(78, -194 + 6 * pour), .flat)
            task.lean = 0.05 + 0.08 * pour; task.nod = 0.12; task.since = 1 - pour
        case .observatory:
            let s = swing(t, 7)
            task.tool = Placement(52, -360, -24 + 7 * s)
            hands = (.tool(Point(0, 5)), .tool(Point(40, 6)))
            task.nod = -0.16 + 0.04 * s; task.lean = -0.04
        case .glassworks:
            task.tool = Placement(56, -334, 16 + 2 * swing(t, 3.4))
            hands = (.tool(Point(0, 2)), .tool(Point(34, 2)))
            task.lean = 0.03; task.nod = 0.04
            task.since = 0.5 - 0.5 * cos(2 * .pi * t / 6.8)
        case .pottery:
            let tall = 0.5 - 0.5 * cos(2 * .pi * t / 8)
            hands = (.at(Point(56, lerp(-196, -218, tall)), .relaxed), .at(Point(92, lerp(-198, -220, tall)), .relaxed))
            task.tool = Placement(74, -186, 0); task.since = tall
            task.lean = 0.18; task.nod = 0.12
        case .windmill:
            let blow = blowing(t, 2.0)
            task.tool = Placement(lerp(58, 44, blow.height), lerp(-196, -262, blow.height), lerp(22, -62, blow.height))
            hands = (.tool(.zero), .tool(Point(30, 0)))
            task.lean = lerp(0.20, -0.03, blow.height); task.since = blow.since
        case .fishMarket:
            task.tool = Placement(68, -262 + 5 * swing(t, 2.4), -6 + 5 * swing(t, 1.2))
            hands = (.tool(Point(-22, 8)), .tool(Point(20, 6)))
            task.lean = -0.04; task.nod = -0.03
        case .boathouse:
            let s = swing(t, 2.1)
            task.tool = Placement(70 + 13 * s, -226 - 7 * s, 58 - 12 * s)
            task.lean = 0.12 + 0.04 * s; task.nod = 0.08
        case .pagoda:
            let blow = blowing(t, 3.8)
            task.tool = Placement(lerp(62, 46, blow.height), lerp(-198, -226, blow.height), lerp(10, -34, blow.height))
            hands.far = .at(Point(36, -272), .flat)
            task.nod = 0.10; task.since = blow.since
        case .festivalHall:
            let one = blowing(t, 1.2), two = blowing(t + 0.6, 1.2)
            task.tool = Placement(lerp(56, 40, one.height), lerp(-246, -296, one.height), lerp(20, -58, one.height))
            task.second = Placement(lerp(62, 54, two.height), lerp(-262, -308, two.height), lerp(20, -56, two.height))
            hands.far = .second(.zero)
            task.lean = 0.05 + 0.03 * swing(t, 1.2); task.since = min(one.since, two.since)
        case .shrine:
            let s = swing(t, 2.4)
            task.tool = Placement(38 + 7 * s, -258, 68 - 9 * s)
            hands = (.tool(Point(56, 0)), .tool(.zero))
            task.lean = 0.08 - 0.03 * s; task.nod = 0.12
        }
        task.near = hands.near
        task.far = hands.far
        return task
    }
}
