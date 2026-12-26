import Foundation
import Testing
@testable import GameCore
@testable import Puppets

/// A hall of clay with a floor at row 4, played with the real rules.
struct Stage {
    var game: Game
    var miner = Miner()
    var mesh = Mesh()
    var events: [Event] = []
    /// Changes the player that the puppet sees.
    var adjust: (inout Player) -> Void = { _ in }
    var water: (Game) -> Double? = { _ in nil }
    private var steps = 0
    private var time = 0.0

    init() {
        var world = World(width: 20, height: 9)
        for x in 0..<20 {
            for y in 4..<9 { world[x, y] = Tile(.clay) }
            world[x, 8] = Tile(.bedrock)
        }
        for y in 0..<9 { world[0, y] = Tile(.bedrock); world[19, y] = Tile(.bedrock) }
        game = Game(world: world)
    }

    mutating func play(_ seconds: Double, _ input: Input = Input(), rate: Double = 60, extra: [Event] = [], each: (Stage) -> Void = { _ in }) {
        var extra = extra
        for _ in 0..<Int((seconds * rate).rounded()) {
            time += 1 / rate
            events = extra
            extra = []
            while Double(steps + 1) * Game.step <= time + 1e-9 { events += game.advance(input); steps += 1 }
            var player = game.player
            adjust(&player)
            miner.update(1 / rate, position: player.position, player: player, input: input, digging: game.digTarget(input), rhythm: game.progress.digInterval,
                         water: water(game), hasBell: game.progress.has(.divingBell), mirrorHeat: game.mirrorHeat, events: events)
            miner.draw(into: &mesh)
            each(self)
        }
    }
}

func check(_ mesh: Mesh, near middle: Vec2, within reach: Float = 2.2) {
    #expect(!mesh.indices.isEmpty && mesh.indices.count % 3 == 0)
    #expect(mesh.indices.allSatisfy { $0 < mesh.vertices.count })
    let centre = SIMD2<Float>(Float(middle.x), Float(middle.y))
    #expect(mesh.vertices.allSatisfy { v in
        let gap = v.position - centre
        return (gap * gap).sum() < reach * reach && (v.offset * v.offset).sum() < 9 && Ink(rawValue: v.ink) != nil
    })
}

/// The furthest that any vertex moves between two frames that share their triangles.
/// The paper cut behind the pickaxe is redrawn along its path, so it does not count.
func jump(_ a: Mesh, _ b: Mesh) -> Float {
    guard a.indices == b.indices else { return 0 }
    return zip(a.vertices, b.vertices).filter { $0.0.ink != Ink.smear.rawValue }.map { (($0.position - $1.position) * ($0.position - $1.position)).sum().squareRoot() }.max() ?? 0
}

let right = Input(move: Vec2(1, 0)), down = Input(move: Vec2(0, 1))
let acts: [Event] = [.hurt, .fainted, .steamLift, .packFull(Cell(0, 0)), .found(.stamp(.iceland)), .found(.elara(.cedarRoots)), .found(.finn), .tooHard(Cell(0, 0))]

@Suite struct MinerTests {
    @Test func everyMoveDrawsSoundTriangles() {
        var stage = Stage()
        func look(_ s: Stage) { check(s.mesh, near: s.game.player.position) }
        stage.play(0.5, each: look)
        stage.play(0.5, right, each: look)
        stage.play(0.4, Input(move: Vec2(1, 0), jump: true), each: look)
        stage.play(0.7, down, each: look)
        for event in acts { stage.play(0.6, extra: [event], each: look) }
    }

    @Test func movesNeverJump() {
        var stage = Stage()
        stage.play(1)
        var last = stage.mesh
        func look(_ s: Stage) {
            // The pickaxe is the fastest thing on her. Its tip covers most of a tile in a few frames.
            #expect(jump(last, s.mesh) < 0.45)
            last = s.mesh
        }
        for event in acts { stage.play(0.5, extra: [event], each: look) }
        stage.play(0.5, right, each: look)
        stage.play(0.5, Input(move: Vec2(-1, 0)), each: look)
        stage.play(0.6, down, each: look)
    }

    /// A room with a roof, and with water up to a row, where she has every tool.
    private func toolStage(waterFrom row: Int? = nil) -> Stage {
        var stage = Stage()
        var world = World(width: 20, height: 14, fill: .stone)
        for y in 1..<12 { for x in 1..<19 {
            world[x, y] = Tile(.air)
            if let row, y >= row { world.setWater(x, y, World.fullWater) }
        } }
        for y in 9..<12 { world[16, y] = Tile(.seal) }
        stage.game = Game(world: world)
        stage.game.progress.finds = Set(Ability.allCases.map(Find.ability))
        stage.game.player.position = Vec2(10, row == nil ? 6 : 3)
        return stage
    }

    @Test func holdsTheLineAndHangsFromIt() {
        var stage = toolStage(), held = 0
        stage.play(0.1)
        var last = stage.mesh
        stage.play(2, Input(tool: true)) { s in
            check(s.mesh, near: s.game.player.position, within: 7)
            // The hook itself flies as fast as the rules let it.
            #expect(s.miner.hook.age < 0.1 || jump(last, s.mesh) < 0.45)
            last = s.mesh
            guard let end = s.game.player.line?.end, s.miner.hook.age > 0.3 else { return }
            held += 1
            #expect(length(s.miner.hookPoint / Puppet.unitsPerTile - Point(end.x, end.y)) < 0.01)
            // Her hand is on the straight way to the hook.
            let hand = s.miner.place(s.miner.joints.nearArm.end) - s.miner.origin
            #expect(hand.y < -330)
        }
        #expect(held > 60)
        stage.play(0.5) { check($0.mesh, near: $0.game.player.position, within: 7) }
        #expect(!stage.miner.hook.isShown)
    }

    @Test func aMissedThrowComesBack() {
        var stage = toolStage()
        stage.game.player.position.y = 12
        stage.play(0.1)
        stage.play(0.1, Input(move: Vec2(0, -1), tool: true))
        #expect(stage.miner.hook.missed && stage.miner.hook.isShown)
        stage.play(0.6) { check($0.mesh, near: $0.game.player.position, within: 3) }
        #expect(!stage.miner.hook.isShown)
    }

    @Test func swimsWithAHelmetAndFloatingHair() {
        var stage = toolStage(waterFrom: 5)
        stage.water = { $0.world.waterLine(at: Vec2($0.player.position.x, $0.player.position.y - 0.78)) }
        stage.play(0.05)
        var last = stage.mesh
        for (i, input) in [Input(), Input(move: Vec2(1, 0)), Input(move: Vec2(-1, 0), jump: true), Input(), Input(jump: true), Input()].enumerated() {
            stage.play(i == 0 ? 1 : 0.4, input) { s in
                // Bubbles are left behind as she sinks.
                check(s.mesh, near: s.game.player.position, within: 8)
                #expect(jump(last, s.mesh) < 0.45)
                last = s.mesh
            }
            if i == 0 {
                #expect(stage.miner.helmet > 0.99 && !stage.miner.bubbles.isEmpty)
                // The tip of a back lock floats higher than it hangs.
                let lock = stage.miner.hair[3].points
                #expect(lock.last!.y - lock[0].y < 60)
            }
        }
    }

    @Test func sitsDownAndGetsUpSmoothly() {
        var stage = Stage(), last: Joints?
        stage.play(1)
        for sits in [true, false] {
            stage.miner.sits = sits
            stage.play(1.2, extra: sits ? [.found(.stamp(.iceland))] : []) { s in
                check(s.mesh, near: s.game.player.position)
                if let last {
                    #expect(length(s.miner.joints.nearLeg.end - last.nearLeg.end) / Puppet.unitsPerTile < 0.12)
                    #expect(length(s.miner.joints.nearArm.end - last.nearArm.end) / Puppet.unitsPerTile < 0.2)
                }
                last = s.miner.joints
            }
            #expect(abs(stage.miner.joints.hips.y - (sits ? -22 : MinerArt.hips)) < 16)
        }
    }

    @Test func holdsTheLanternOutToASeal() {
        var stage = toolStage()
        stage.game.player.position = Vec2(12.5, 12)
        stage.play(0.5)
        #expect(stage.game.mirrorHeat > 0 && abs(stage.miner.lamp.x - 12.5) > 0.33)
        #expect(stage.miner.pickOut == 0)
        stage.play(1)
        #expect(stage.game.mirrorHeat == 0 && stage.miner.weights.beam < 0.1)
    }

    /// Arms and legs move as far between two frames as a body can, and elbows and knees bend one way only.
    @Test func limbsNeverFlail() {
        var hall = Stage(), cave = toolStage(), pool = toolStage(waterFrom: 5)
        pool.water = { $0.world.waterLine(at: Vec2($0.player.position.x, $0.player.position.y - 0.78)) }
        var last: Joints?
        func look(_ s: Stage) {
            let j = s.miner.joints
            defer { last = j }
            for (limb, side) in [(j.nearArm, 1.0), (j.farArm, 1), (j.nearLeg, -1), (j.farLeg, -1)] {
                let a = limb.middle - limb.root, b = limb.end - limb.middle
                #expect((a.x * b.y - a.y * b.x) * side < 1, "a joint bends backward")
            }
            guard let last else { return }
            func step(_ limb: KeyPath<Joints, Joints.Limb>) -> Double {
                length((j[keyPath: limb].end - j[keyPath: limb].root) - (last[keyPath: limb].end - last[keyPath: limb].root)) / Puppet.unitsPerTile
            }
            // The pickaxe has to keep the time of the rules, so its swings are faster.
            let arms = s.miner.pickOut > 0.05 ? 0.5 : 0.13
            #expect(step(\.nearArm) < arms && step(\.farArm) < arms, "\(step(\.nearArm)) \(step(\.farArm))")
            #expect(step(\.nearLeg) < 0.27 && step(\.farLeg) < 0.27, "\(step(\.nearLeg)) \(step(\.farLeg))")
        }
        let left = Input(move: Vec2(-1, 0))
        hall.play(1)
        for event in acts {
            // She faints and wakes behind a dark screen.
            if event == .fainted { last = nil }
            hall.play(0.7, extra: [event], each: look)
        }
        for input in [right, left, Input(move: Vec2(1, 0), jump: true), left, Input(), down, Input()] { hall.play(0.45, input, each: look) }
        last = nil
        for input in [Input(tool: true), Input(), Input(move: Vec2(-0.6, -0.8), tool: true), Input(move: Vec2(1, 0), jump: true), Input()] { cave.play(0.5, input, each: look) }
        last = nil
        pool.play(0.05)
        for input in [Input(), Input(jump: true), right, Input(move: Vec2(-1, 0), jump: true), left, Input()] { pool.play(0.5, input, each: look) }
    }

    @Test func pickaxeReachesTheRockAsItHits() {
        var stage = Stage(), hits = 0
        stage.play(0.4)
        stage.play(1.6, down) { s in
            guard s.events.contains(where: { if case .hit = $0 { true } else if case .broke = $0 { true } else { false } }) else { return }
            hits += 1
            // The rules land the first hit at once, before she can have the pickaxe off her back.
            guard hits > 1 else { return }
            #expect(s.miner.pickTip.y > s.game.player.position.y - 0.12)
        }
        #expect(hits > 2)
    }

    @Test func looksTheSameAtEveryRefreshRate() {
        var slow = Stage(), fast = Stage()
        for (seconds, input) in [(0.5, Input()), (0.5, right), (0.5, Input())] {
            slow.play(seconds, input, rate: 60)
            fast.play(seconds, input, rate: 120)
        }
        #expect(slow.mesh.indices == fast.mesh.indices)
        #expect(jump(slow.mesh, fast.mesh) < 0.05)
    }

    @Test func stepsMakeFootfalls() {
        var stage = Stage(), steps = 0
        stage.play(0.4)
        stage.play(1, right) { steps += $0.miner.footfalls.count }
        #expect((3...12).contains(steps))
    }

    @Test func aLiftRideDoesNotTearTheHair() {
        var stage = Stage()
        stage.play(0.5)
        stage.adjust = { $0.position.x += 9 }
        stage.play(0.05) { check($0.mesh, near: Vec2($0.game.player.position.x + 9, 4)) }
    }

    @Test func lanternGoesOutAndHidesNothing() {
        var stage = Stage()
        stage.play(0.5)
        #expect(stage.miner.lampBrightness > 0.9)
        stage.adjust = { $0.lampLeft = 0 }
        stage.play(1.5)
        #expect(stage.miner.lampBrightness < 0.05)
        #expect(abs(stage.miner.lamp.x - stage.game.player.position.x) < 1)
    }
}

@Suite struct ElaraTests {
    @Test func sleepsUntilFoundThenHopsIntoTheBasket() {
        var stage = Stage(), mesh = Mesh()
        stage.play(0.5)
        let at = Vec2(stage.game.player.position.x + 0.7, 4)
        var elara = Elara(sleepingAt: at)
        func watch(_ seconds: Double) {
            var last = Mesh()
            stage.play(seconds) { s in
                elara.update(1 / 60, miner: s.game.player.position, basket: s.miner.basketRim)
                elara.draw(into: &mesh)
                check(mesh, near: s.game.player.position)
                #expect(jump(last, mesh) < 0.25)
                last = mesh
            }
        }
        watch(2)
        #expect(!elara.isInBasket)
        elara.found()
        watch(3)
        #expect(elara.isInBasket)
        let before = stage.mesh.vertices.count
        stage.miner.carriesElara = true
        stage.play(0.1)
        #expect(stage.mesh.vertices.count > before)
    }

    @Test func breathesWhileAsleep() {
        var elara = Elara(sleepingAt: Vec2(5, 4)), first = Mesh(), later = Mesh()
        elara.update(1 / 60, miner: Vec2(50, 4), basket: .zero)
        elara.draw(into: &first)
        for _ in 0..<50 { elara.update(1 / 60, miner: Vec2(50, 4), basket: .zero) }
        elara.draw(into: &later)
        #expect(jump(first, later) > 0.002)
    }
}

@Suite struct FinnTests {
    private func run(_ finn: inout Finn, _ seconds: Double, miner: Vec2, each: (Finn) -> Void = { _ in }) {
        var mesh = Mesh()
        for _ in 0..<Int(seconds * 60) {
            finn.update(1 / 60, miner: miner)
            finn.draw(into: &mesh)
            check(mesh, near: Vec2(10, 4), within: 4)
            each(finn)
        }
    }

    @Test func staysCloseEnoughToBeFound() {
        for side in [-1.0, 1] {
            var finn = Finn(at: Vec2(10, 4))
            run(&finn, 4, miner: Vec2(10 + 3 * side, 4))
            #expect(finn.position.x != 10)
            // Anyone who touches him is inside the 0.8 tiles that the game asks for.
            #expect(abs(finn.position.x - 10) + 0.42 < 0.8)
        }
    }

    @Test func toddlesAfterTheMinerButStaysInHisRoom() {
        var finn = Finn(at: Vec2(10, 4)), steps = 0, last = 10.0
        run(&finn, 2, miner: Vec2(9.4, 4))
        finn.found()
        run(&finn, 3, miner: Vec2(9.4, 4))
        #expect(abs(finn.position.x - 9.4) < 0.5)
        last = finn.position.x
        run(&finn, 8, miner: Vec2(6, 4)) {
            steps += $0.footfalls.count
            #expect(abs($0.position.x - last) < 0.03)
            last = $0.position.x
        }
        #expect(steps > 5)
        #expect(finn.position.x >= 7.1 - 0.05 && finn.position.x < 7.3)
        // Once she has gone he goes back to his bear and sits down.
        run(&finn, 12, miner: Vec2(30, 4))
        #expect(abs(finn.position.x - 10) < 0.25 && finn.sit == 1)
    }

    /// Whether she stops short of him, right on his spot or well past him, they end up in each other's arms.
    @Test(arguments: [1.65, 1.9, 2.05, 2.3]) func theyHugWhereverSheStops(after walk: Double) {
        var game = Stage().game, miner = Miner(), finn = Finn(at: Vec2(12, 4)), mesh = Mesh()
        game.player.position = Vec2(8, 4)
        var isFound = false, hugged = 0.0, last: Joints?
        for frame in 0..<(60 * 11) {
            let time = Double(frame) / 60, input = Input(move: Vec2(time < walk ? 0.5 : 0, 0))
            for _ in 0..<2 { _ = game.advance(input) }
            var events: [Event] = []
            let place = game.player.position
            if !isFound, abs(place.x - 12) < 0.8 { isFound = true; events = [.found(.finn)]; finn.found() }
            miner.update(1 / 60, position: place, player: game.player, input: input, digging: nil, friend: finn.position, events: events)
            finn.update(1 / 60, miner: place)
            miner.draw(into: &mesh, with: finn)
            check(mesh, near: place, within: 6)
            let kneels = miner.joints.hips.y > MinerArt.hips + 90
            if kneels, finn.cuddle > 0.8, abs(finn.position.x - place.x) < 0.4 { hugged += 1 / 60 }
            if let last, kneels { #expect(length(miner.joints.nearArm.end - last.nearArm.end) / Puppet.unitsPerTile < 0.2) }
            last = miner.joints
        }
        #expect(hugged > 1, "\(hugged) s, stopped at \(game.player.position.x)")
        #expect(miner.act == nil && finn.cuddle < 0.1, "act \(String(describing: miner.act)), stopped at \(game.player.position.x), he is at \(finn.position.x)")
    }

    @Test func armsNeverFlail() {
        var finn = Finn(at: Vec2(10, 4)), last: ([Point], [Double])?
        func look(_ finn: Finn) {
            let hands = [0, 1].map { finn.armLimb($0).end }
            if let last {
                for i in 0...1 {
                    #expect(length(hands[i] - last.0[i]) / Puppet.unitsPerTile < 0.035, "\(length(hands[i] - last.0[i]) / Puppet.unitsPerTile)")
                    // An elbow takes a few frames to turn over.
                    #expect(abs(finn.elbows[i] - last.1[i]) < 0.3)
                }
            }
            last = (hands, finn.elbows)
        }
        for (i, x) in [30, 7.5, 10, 10, 12.5, 8, 8, 30, 9, 12, 7, 10].enumerated() {
            if i == 3 { finn.found() }
            run(&finn, 1.7, miner: Vec2(x, 4), each: look)
        }
    }

    @Test func feetDoNotSlide() {
        // Half a step on the ground must cover the same distance as he walks.
        var finn = Finn(at: Vec2(10, 4)), from = (0.0, 0.0), to = (0.0, 0.0)
        finn.found()
        run(&finn, 2, miner: Vec2(6, 4)) { if from.1 == 0, $0.walk > 0.9 { from = ($0.position.x, $0.stride) }; to = ($0.position.x, $0.stride) }
        #expect(abs(abs(to.0 - from.0) / (to.1 - from.1) - Finn.strideLength) < 0.03)
    }
}

@Suite struct CompanionTests {
    @Test func walksInStepWithoutJumpingOrSliding() {
        var pair = Companion(facing: -1), mesh = Mesh(), last = Mesh(), falls: [Double] = [], x = 10.0
        for frame in 0..<600 {
            // Stands, walks four tiles to the left, waves, then turns and walks back.
            let t = Double(frame) / 60
            if t > 1, t < 5 { x -= 1.0 / 60 }
            if frame == 330 { pair.wave() }
            if t > 8 { x += 1.0 / 60 }
            pair.update(1 / 60, position: Vec2(x, 4), friend: Vec2(5, 4))
            pair.draw(into: &mesh)
            check(mesh, near: Vec2(x, 4))
            #expect(jump(last, mesh) < 0.25)
            last = mesh
            if t < 5 { falls += pair.footfalls.map(\.x) }
        }
        // Each foot lands half a stride beyond the other.
        #expect((8...10).contains(falls.count))
        #expect(zip(falls, falls.dropFirst()).allSatisfy { abs($0 - $1 - 0.42) < 0.03 })
    }

    @Test func breathesWhileStanding() {
        var pair = Companion(), first = Mesh(), later = Mesh()
        for _ in 0..<50 { pair.update(1 / 60, position: Vec2(5, 4)) }
        pair.draw(into: &first)
        for _ in 0..<25 { pair.update(1 / 60, position: Vec2(5, 4)) }
        pair.draw(into: &later)
        #expect(jump(first, later) > 0.002)
    }
}

/// The renderer copies them as they are, so they have to be what FigureVertex in Parts.h says.
@Test func cornersKeepTheLayoutOfTheShader() {
    #expect(MemoryLayout<Vertex>.stride == 16)
    var stage = Stage()
    stage.play(0.1)
    let mesh = stage.mesh
    // Indices have 16 bits.
    #expect(mesh.vertices.count < 30_000)
    let corner = mesh.vertices.first { $0.offset != .zero }!
    withUnsafeBytes(of: corner) { bytes in
        #expect(bytes.loadUnaligned(fromByteOffset: 0, as: SIMD2<Float>.self) == corner.position)
        #expect(SIMD2<Float>(bytes.loadUnaligned(fromByteOffset: 8, as: SIMD2<Float16>.self)) == corner.offset)
        #expect(UInt32(bytes.loadUnaligned(fromByteOffset: 12, as: UInt16.self)) == corner.ink)
    }
}
