import Foundation
@testable import GameCore
import Testing
@testable import Puppets

/// Follows one villager through work, a greeting, thanks, a talk and a stroll.
private func live(_ person: Townsperson, seconds: Double, rate: Double = 60, arrives: Bool = true, _ look: (inout Villager, Double) -> Void) {
    var villager = Villager(person, arrives: arrives)
    let home = person.workplace.x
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
    @Test(arguments: Townsperson.allCases) func limbsMoveCalmlyAndNeverFlip(_ person: Townsperson) {
        var before: [(hand: Point, elbow: Point)] = [], fastestHand = 0.0, fastestElbow = 0.0
        live(person, seconds: 70) { villager, _ in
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

    @Test(arguments: Townsperson.allCases) func handsStayOnTheirTools(_ person: Townsperson) {
        var worst = 0.0, when = 0.0
        live(person, seconds: 60, arrives: false) { villager, now in
            guard villager.engaged > 0.75 else { return }
            let pose = villager.pose
            for (i, goal) in [pose.near, pose.far].enumerated() {
                let gap = length(villager.handPlace(i) - goal)
                if gap > worst { (worst, when) = (gap, villager.engaged) }
            }
        }
        #expect(worst < 5, "\(worst) when engaged \(when)")
    }

    @Test(arguments: Townsperson.allCases) func feetDoNotSlide(_ person: Townsperson) {
        guard !person.look.isSeated else { return }
        var last: [(world: Double, isDown: Bool)] = [], worst = 0.0, steps = 0
        live(person, seconds: 70) { villager, _ in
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
        for repair in [Townsperson.keeper(.forge), .keeper(.lanterns), .keeper(.stampOffice), .neighbour(.fiddler), .neighbour(.kendamaBoy)] {
            var slow: [Point] = [], fast: [Point] = []
            live(repair, seconds: 20) { villager, _ in slow.append(villager.handPlace(0)) }
            live(repair, seconds: 20, rate: 120) { villager, _ in fast.append(villager.handPlace(0)) }
            for i in stride(from: 0, to: slow.count - 1, by: 30) { #expect(length(slow[i] - fast[i * 2 + 1]) < 3) }
        }
    }

    @Test(arguments: Townsperson.allCases) func staysInPlaceAndWithinTheBudget(_ person: Townsperson) {
        var mesh = Mesh()
        live(person, seconds: 45) { villager, now in
            guard Int(now * 60) % 5 == 0 else { return }
            villager.draw(into: &mesh)
            #expect(mesh.indices.count / 3 < 6000)
            #expect(mesh.indices.allSatisfy { Int($0) < mesh.vertices.count })
            #expect(mesh.vertices.allSatisfy { $0.position.x.isFinite && abs(Double($0.position.x) - person.workplace.x) < 2 && $0.position.y > -1.8 && $0.position.y < 0.08 })
            // Otherwise somebody at the edge of the screen would appear or vanish while part of them shows.
            let ends = (villager.position.x, villager.benchPlace), across = mesh.vertices.map { Double($0.position.x) }
            #expect(across.min()! > min(ends.0, ends.1) - Villager.widest + 0.05 && across.max()! < max(ends.0, ends.1) + Villager.widest - 0.05,
                    "\(across.min()! - min(ends.0, ends.1)), \(across.max()! - max(ends.0, ends.1))")
            #expect(villager.speechPoint.y < -0.5)
        }
    }

    @Test func theyKeepClearOfElaraTheHatchAndEachOther() {
        let places = Townsperson.allCases.filter { $0.isHere(Set(Repair.allCases)) }.map(\.workplace.x)
        for x in places { #expect(abs(x - Cast.porch.x) > 1 && (x < Double(World.mouth.lowerBound) - 0.4 || x > Double(World.mouth.upperBound) + 0.4)) }
        for (a, b) in zip(places.sorted(), places.sorted().dropFirst()) { #expect(b - a > 1) }
    }

    @Test func keepersStandBesideTheirDoorsAndNobodyInAStream() throws {
        let file = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../Assets/World/Parts/Village/parts.json")
        let sheet = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any])
        let stands = try #require((sheet["scenes"] as? [String: Any])?["stands"] as? [[String: Any]])
        for repair in Repair.allCases where repair != .lanterns {
            let door = try #require(stands.first { $0["tag"] as? String == "door_\(repair.rawValue)" }?["x"] as? Double, "\(repair)")
            #expect((0.5...1.3).contains(abs(door - repair.workplace.x)), "\(repair) at \(repair.workplace.x), door at \(door)")
        }
        for person in Townsperson.allCases { for stream in [-17.35, 22.1, 52.4] { #expect(abs(person.workplace.x - stream) > 1.4) } }
        // The ways into the side stories.
        for person in Townsperson.allCases { for way in [-37.4, 20.4, 41.2, 47.75] { #expect(abs(person.workplace.x - way) > 1.2) } }
    }

    // MARK: Together

    @Test func peopleComeAsTheirBuildingsAreMended() {
        var cast = VillagerCast()
        func play(_ repairs: Set<Repair>, _ seconds: Double, y: Double = 0) {
            for _ in 0..<Int(seconds * 60) { cast.update(1 / 60, repairs: repairs, position: Vec2(15, y), reach: Vec2(8, 8)) { _ in true } }
        }
        let atFirst: [Townsperson] = [.neighbour(.shopkeeper), .neighbour(.oldMiner), .neighbour(.oilGirl), .neighbour(.whittler)]
        play([], 0.5)
        #expect(cast.villagers.map(\.person) == atFirst && cast.villagers.allSatisfy { $0.opacity == 1 && $0.thanking == 0 })
        #expect(cast.neighbour(of: Vec2(11, 0)) == nil && cast.neighbour(of: Vec2(16.2, 0))?.person == .neighbour(.oilGirl))
        play([.lift], 0.1)
        #expect(cast.villagers[0].person == .keeper(.lift) && cast.villagers[0].opacity < 1)
        play([.lift], 2)
        #expect(cast.villagers[0].opacity == 1 && cast.villagers[0].thanking > 0.5)
        play([.lift, .lanterns, .boathouse], 2)
        #expect(cast.villagers.map(\.person) == [.keeper(.lanterns), .keeper(.lift), .keeper(.boathouse)] + atFirst + [.neighbour(.kendamaBoy)])
        // The boathouse is too far away to be seen.
        #expect(!cast.visible.contains { $0.person == .keeper(.boathouse) })
        #expect(cast.neighbour(of: Vec2(5.8, 0))?.person == .keeper(.lanterns))
        play([.lift, .lanterns], 1, y: 40)
        #expect(cast.figures.isEmpty)
    }

    @Test func thoseWhoWereHereBeforeAreAtWorkAtOnce() {
        var cast = VillagerCast()
        cast.update(1 / 60, repairs: Set(Repair.allCases), position: Vec2(20, 0), reach: Vec2(80, 8)) { _ in true }
        #expect(cast.figures.count == Townsperson.allCases.count && cast.villagers.allSatisfy { $0.engaged > 0.9 && $0.opacity == 1 })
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

    @Test(arguments: Townsperson.allCases) func theirWorkIsHeardNowAndThen(person: Townsperson) {
        var villager = Villager(person), times: [Double] = []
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
        for person in Townsperson.allCases {
            let lines = person.lines
            #expect(lines.chat.count >= 3)
            var texts = [lines.thanks, lines.ending] + lines.chat
            if case .keeper(let repair) = person { texts.append(lines.note); #expect(lines.note.hasSuffix(repair.villager)) }
            for line in texts {
                #expect(line.count <= 100, "\(line)")
                #expect(all.insert(line).inserted, "\(line)")
            }
        }
    }
}
