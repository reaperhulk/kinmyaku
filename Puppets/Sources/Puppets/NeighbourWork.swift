import Foundation

/// What the neighbours do all day. The keepers of the buildings are in VillagerWork.swift.
extension Neighbour {
    var stroke: (period: Double, at: Double) {
        switch self {
        case .shopkeeper: (2.2, 0)
        case .oldMiner: (9, 0.4)
        case .oilGirl: (4.6, 0.5)
        case .whittler: (1.6, 0.6)
        case .kendamaBoy: (2.4, 0.86)
        case .mother: (4.4, 0)
        case .noodleCook: (3.2, 0)
        case .bubbleGirl: (6, 0.55)
        case .painter: (3.4, 0.5)
        case .teaSeller: (7, 0.4)
        case .fiddler: (2.0, 0)
        case .florist: (5, 0.5)
        case .umbrellaMaker: (6, 0)
        }
    }

    var laidDown: (tool: Placement, second: Placement?) {
        switch self {
        case .shopkeeper: (Placement(60, -186), nil)
        case .oldMiner: (Placement(72, -122), nil)
        case .oilGirl: (Placement(56, -150), nil)
        case .whittler: (Placement(64, -132, 10), Placement(80, -132))
        case .kendamaBoy: (Placement(58, -150, 80), nil)
        case .mother: (Placement(58, -170, -86), nil)
        case .noodleCook: (Placement(82, -214, 60), nil)
        case .bubbleGirl: (Placement(62, -146), nil)
        case .painter: (Placement(66, -166, 0), Placement(88, -166, 0))
        case .teaSeller: (Placement(74, -188), Placement(98, -178))
        case .fiddler: (Placement(60, -152, -4), Placement(66, -166, 0))
        case .florist: (Placement(66, -186, -80), nil)
        case .umbrellaMaker: (Placement(56, -178, -76), nil)
        }
    }

    func task(_ t: Double) -> Task {
        var task = Task(), hands = (near: Task.Hold.tool(.zero), far: Task.Hold.free)
        let period = stroke.period, p = t / period - (t / period).rounded(.down)
        switch self {
        case .shopkeeper:
            // Rubs a lamp until it shines.
            let a = 2 * .pi * t / 2.2
            task.tool = Placement(80 + 6 * cos(a), -204 + 12 * sin(a))
            hands.far = .at(Point(66, -190), .flat)
            task.lean = 0.14 + 0.02 * cos(a); task.nod = 0.10
        case .oldMiner:
            // A sip of tea, and a long look at the way down. He sits, so his shoulders are lower.
            let up = ramp(0.10, 0.34, p) * (1 - ramp(0.50, 0.74, p))
            task.tool = Placement(lerp(60, 37, up), lerp(-168, -254, up), -22 * ramp(0.6, 1, up))
            hands.far = .at(Point(50, -146), .flat)
            task.nod = -0.12 * up; task.lean = lerp(0.07, 0, up)
        case .oilGirl:
            let tip = ramp(0.20, 0.45, p) * (1 - ramp(0.62, 0.86, p))
            task.tool = Placement(62, -226 - 10 * tip, 30 * tip)
            task.lean = 0.10; task.nod = 0.10; task.since = p > 0.5 ? p - 0.5 : p + 0.5
        case .whittler:
            // Long strokes away from himself.
            let cut = ramp(0.10, 0.60, p) * (1 - ramp(0.66, 0.98, p))
            task.tool = Placement(lerp(50, 74, cut), lerp(-186, -174, cut), 14)
            task.second = Placement(72, -178, -8 + 3 * cut)
            hands.far = .second(Point(18, 2))
            task.lean = 0.08; task.nod = 0.16; task.since = p > 0.6 ? p - 0.6 : 1
        case .kendamaBoy:
            // A dip, a toss, and a dip to catch the ball.
            let toss = ramp(0.08, 0.22, p) * (1 - ramp(0.22, 0.34, p)), take = ramp(0.74, 0.86, p) * (1 - ramp(0.86, 1, p))
            task.tool = Placement(64, -222 + 22 * toss + 14 * take, -90)
            task.crouch = 14 * toss + 10 * take
            task.nod = -0.18 * ramp(0.26, 0.42, p) * (1 - ramp(0.62, 0.80, p)); task.since = p
        case .mother:
            // A paper windmill for the baby, and a slow rock from foot to foot.
            let s = swing(t, 4.4)
            task.tool = Placement(58 + 4 * s, -246, -78 + 6 * s)
            hands.far = .at(Point(34, -240 + 2 * s), .flat)
            task.lean = 0.05 + 0.03 * s; task.nod = 0.05 * s
        case .noodleCook:
            let a = 2 * .pi * t / 3.2, lift = ramp(0.2, 1, swing(t, 12.8))
            task.tool = Placement(74 + 8 * cos(a), -248 - 24 * lift + 3 * sin(a), 66)
            hands.far = .at(Point(92, -222), .relaxed)
            task.lean = 0.12; task.nod = 0.10; task.since = lift
        case .bubbleGirl:
            // Dips the pipe, lifts it and blows.
            let up = ramp(0.16, 0.36, p) * (1 - ramp(0.78, 0.98, p))
            task.tool = Placement(lerp(66, 52, up), lerp(-198, -306, up), lerp(24, -14, up))
            hands.far = .at(Point(58, -206), .relaxed)
            task.nod = lerp(0.12, -0.05, up); task.since = p
        case .painter:
            // From the palette to the paper, a few strokes, and back.
            let on = ramp(0.14, 0.38, p) * (1 - ramp(0.72, 0.96, p)), dab = on * swing(t, 0.85)
            task.tool = Placement(lerp(70, 88, on) + 3 * dab, lerp(-232, -290, on) + 9 * dab, lerp(8, -14, on))
            task.second = Placement(62, -218, -4)
            hands.far = .second(.zero)
            task.lean = 0.03 + 0.05 * on; task.nod = 0.05 * swing(t, 3.4)
        case .teaSeller:
            // The higher the pot, the better the tea.
            let up = ramp(0.14, 0.44, p) * (1 - ramp(0.66, 0.92, p))
            task.tool = Placement(lerp(58, 50, up), lerp(-222, -318, up), 34 * ramp(0.05, 0.25, up))
            task.second = Placement(92, -210)
            hands.far = .second(.zero)
            task.nod = 0.10 * (1 - up); task.since = up
        case .fiddler:
            // The bow runs along one line over the strings.
            let s = swing(t, 2.0) * 0.72 + swing(t, 0.5) * 0.10, way = Point(-0.2, 0.98), at = Point(74, -304) + way * (52 + 26 * s)
            task.tool = Placement(at.x, at.y, atan2(-way.y, -way.x) / degrees)
            task.second = Placement(30, -304, 4 + 2 * swing(t, 4))
            hands.far = .second(Point(66, 1))
            task.nod = 0.12 + 0.05 * swing(t, 2.0); task.lean = 0.03 * swing(t, 4)
        case .florist:
            // One more flower, a look, and a smell.
            let add = ramp(0.08, 0.36, p) * (1 - ramp(0.46, 0.66, p)), smell = ramp(0.62, 0.78, p) * (1 - ramp(0.86, 1, p))
            task.tool = Placement(lerp(52, 46, smell), lerp(-224, -238, smell), -62)
            hands.far = .at(Point(lerp(78, 72, add), lerp(-208, -250, add)), .relaxed)
            task.nod = lerp(0.08, 0.20, smell); task.lean = 0.04
        case .umbrellaMaker:
            // Turns the open umbrella slowly to look for a hole.
            let s = swing(t, 6)
            task.tool = Placement(50, -226 + 3 * s, -46 + 3 * s)
            hands = (.tool(.zero), .tool(Point(34, 0)))
            task.nod = -0.08 + 0.03 * s
        }
        task.near = hands.near
        task.far = hands.far
        return task
    }
}
