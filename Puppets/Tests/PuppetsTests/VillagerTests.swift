import Foundation
@testable import GameCore
import Testing
@testable import Puppets

/// Follows one villager through work, a greeting, thanks, a talk and a stroll.
private func live(_ repair: Repair, seconds: Double, rate: Double = 60, arrives: Bool = true, _ look: (inout Villager, Double) -> Void) {
    var villager = Villager(repair, arrives: arrives)
    let home = repair.workplace.x
    for frame in 0..<Int(seconds * rate) {
        let now = Double(frame) / rate
        if frame == Int(14 * rate) { villager.greet() }
        if frame == Int(22 * rate) { villager.speak(for: 3) }
        if frame == Int(30 * rate) { villager.thank() }
        // The miner stands on one side and then on the other.
        villager.update(1 / rate, miner: Vec2(home + (now < 15.5 ? -1.2 : now < 34 ? 1.2 : 12), 0)) { _ in true }
        look(&villager, now)
    }
}

struct VillagerTests {
    @Test(arguments: Repair.allCases) func limbsMoveCalmlyAndNeverFlip(_ repair: Repair) {
        var before: [(hand: Point, elbow: Point)] = [], fastestHand = 0.0, fastestElbow = 0.0
        live(repair, seconds: 70) { villager, _ in
            let now = [0, 1].map { (hand: villager.handPlace($0), elbow: villager.elbowPlace($0)) }
            for i in 0..<2 where !before.isEmpty {
                fastestHand = max(fastestHand, length(now[i].hand - before[i].hand))
                fastestElbow = max(fastestElbow, length(now[i].elbow - before[i].elbow))
            }
            for i in 0..<2 {
                // The elbow is behind or below the line from the shoulder to the hand, never in front of it.
                let shoulder = villager.pose.chest(i == 0 ? Villager.shoulders.near : Villager.shoulders.far)
                let arm = now[i].hand - shoulder, elbow = now[i].elbow - shoulder
                #expect(arm.x * elbow.y - arm.y * elbow.x > -1)
            }
            before = now
        }
        // An arm's length is 118. A hammer may fall quickly, and nothing else is as fast.
        #expect(fastestHand < 20, "hand \(fastestHand)")
        #expect(fastestElbow < 14, "elbow \(fastestElbow)")
    }

    @Test(arguments: Repair.allCases) func handsStayOnTheirTools(_ repair: Repair) {
        var worst = 0.0, when = 0.0
        live(repair, seconds: 60, arrives: false) { villager, now in
            guard villager.engaged > 0.75 else { return }
            let pose = villager.pose
            for (i, goal) in [pose.near, pose.far].enumerated() {
                let gap = length(villager.handPlace(i) - goal)
                if gap > worst { (worst, when) = (gap, villager.engaged) }
            }
        }
        #expect(worst < 5, "\(worst) when engaged \(when)")
    }

    @Test(arguments: Repair.allCases) func feetDoNotSlide(_ repair: Repair) {
        guard !repair.look.rolls else { return }
        var last: [(world: Double, isDown: Bool)] = [], worst = 0.0, steps = 0
        live(repair, seconds: 70) { villager, _ in
            let pose = villager.pose
            let now = (0..<2).map { i -> (world: Double, isDown: Bool) in
                let phase = (villager.stride + Double(i) * 0.5).truncatingRemainder(dividingBy: 1)
                let isWalking = villager.walk > 0.995 && abs(villager.turn) == 1
                return (villager.position.x + villager.foot(i, pose).ankle.x * villager.turn * villager.look.height / Puppet.unitsPerTile, isWalking && phase < 0.4)
            }
            for i in 0..<2 where !last.isEmpty && last[i].isDown && now[i].isDown { worst = max(worst, abs(now[i].world - last[i].world)); steps += 1 }
            last = now
        }
        #expect(worst < 0.003, "\(worst) tiles in a frame")
    }

    @Test func movesTheSameAtAnyFrameRate() {
        for repair in [Repair.forge, .lanterns, .stampOffice] {
            var slow: [Point] = [], fast: [Point] = []
            live(repair, seconds: 20) { villager, _ in slow.append(villager.handPlace(0)) }
            live(repair, seconds: 20, rate: 120) { villager, _ in fast.append(villager.handPlace(0)) }
            for i in stride(from: 0, to: slow.count - 1, by: 30) { #expect(length(slow[i] - fast[i * 2 + 1]) < 3) }
        }
    }

    @Test(arguments: Repair.allCases) func staysInPlaceAndWithinTheBudget(_ repair: Repair) {
        var mesh = Mesh()
        live(repair, seconds: 45) { villager, now in
            guard Int(now * 60) % 5 == 0 else { return }
            villager.draw(into: &mesh)
            #expect(mesh.indices.count / 3 < 6000)
            #expect(mesh.indices.allSatisfy { Int($0) < mesh.vertices.count })
            #expect(mesh.vertices.allSatisfy { $0.position.x.isFinite && abs(Double($0.position.x) - repair.workplace.x) < 2 && $0.position.y > -1.8 && $0.position.y < 0.08 })
            // Otherwise somebody at the edge of the screen would appear or vanish while part of them shows.
            let ends = (villager.position.x, villager.benchPlace), across = mesh.vertices.map { Double($0.position.x) }
            #expect(across.min()! > min(ends.0, ends.1) - Villager.widest + 0.05 && across.max()! < max(ends.0, ends.1) + Villager.widest - 0.05,
                    "\(across.min()! - min(ends.0, ends.1)), \(across.max()! - max(ends.0, ends.1))")
            #expect(villager.speechPoint.y < -0.5)
        }
    }

    @Test func theyKeepClearOfElaraAndTheShrine() {
        let places = Repair.allCases.map(\.workplace.x)
        for x in places { #expect(abs(x - Cast.porch.x) > 1 && !(9.0...11).contains(x)) }
        for (a, b) in zip(places.sorted(), places.sorted().dropFirst()) { #expect(b - a > 1) }
    }

    // MARK: Together

    @Test func peopleComeAsTheirBuildingsAreMended() {
        var cast = VillagerCast()
        func play(_ repairs: Set<Repair>, _ seconds: Double, y: Double = 0) {
            for _ in 0..<Int(seconds * 60) { cast.update(1 / 60, repairs: repairs, position: Vec2(24, y), reach: Vec2(8, 8)) { _ in true } }
        }
        play([], 0.5)
        #expect(cast.figures.isEmpty && cast.neighbour(of: Vec2(24, 0)) == nil)
        play([.lift], 0.1)
        #expect(cast.figures.count == 1 && cast.figures[0].opacity < 1)
        play([.lift], 2)
        #expect(cast.figures[0].opacity == 1 && cast.villagers[0].thanking > 0.5)
        play([.lift, .lanterns, .boathouse], 2)
        // The boathouse is too far away to be seen.
        #expect(cast.villagers.map(\.repair) == [.lanterns, .lift, .boathouse] && cast.figures.count == 2)
        #expect(cast.neighbour(of: Vec2(24.2, 0))?.repair == .lanterns)
        play([.lift, .lanterns], 1, y: 40)
        #expect(cast.figures.isEmpty)
    }

    @Test func thoseWhoWereHereBeforeAreAtWorkAtOnce() {
        var cast = VillagerCast()
        cast.update(1 / 60, repairs: Set(Repair.allCases), position: Vec2(20, 0), reach: Vec2(40, 8)) { _ in true }
        #expect(cast.figures.count == 21 && cast.villagers.allSatisfy { $0.engaged > 0.9 && $0.opacity == 1 })
    }

    @Test func theyMoveAsideForAShaftAndLeaveWhenNothingIsLeft() {
        var villager = Villager(.forge)
        let hole = Int(villager.position.x)
        func play(_ seconds: Double, _ isGround: (Int) -> Bool) {
            for _ in 0..<Int(seconds * 60) { villager.update(1 / 60, miner: Vec2(0, 0), isGround: isGround) }
        }
        play(1) { _ in true }
        play(20) { $0 != hole }
        #expect(Int(villager.position.x) != hole && villager.opacity == 1 && villager.position.y == 0)
        play(1) { _ in false }
        #expect(villager.opacity == 0)
        play(2) { _ in true }
        #expect(villager.opacity == 1)
    }

    @Test(arguments: Repair.allCases) func theirWorkIsHeardNowAndThen(repair: Repair) {
        var villager = Villager(repair), times: [Double] = []
        // The miner is far away, so nobody stops to wave.
        for step in 0..<7200 {
            let before = villager.strokes
            villager.update(1 / 60, miner: Vec2(-100, 0)) { _ in true }
            if villager.strokes > before { times.append(Double(step) / 60) }
        }
        #expect(times.count >= 5 && times.count <= 65, "\(times.count) strokes in two minutes")
        for (one, next) in zip(times, times.dropFirst()) { #expect(next - one > 1.9) }
    }

    @Test func everybodyHasShortLinesAndNobodyUsesAName() {
        var all: Set<String> = []
        for repair in Repair.allCases {
            let lines = repair.lines
            #expect(lines.note.hasSuffix(repair.villager) && lines.chat.count >= 3)
            for line in [lines.note, lines.thanks, lines.ending] + lines.chat {
                #expect(line.count <= 100, "\(line)")
                #expect(all.insert(line).inserted)
            }
            #expect(lines.chat(visit: 0, isFinished: true) == lines.ending && lines.chat(visit: 4, isFinished: false) == lines.chat[1])
        }
    }
}
