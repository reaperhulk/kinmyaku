import Foundation
import GameCore
import Testing
@testable import Puppets

/// A hall of clay with a floor at row 4, played with the real rules.
struct Stage {
    var game: Game
    var miner = Miner()
    var mesh = Mesh()
    var events: [Event] = []
    /// Changes the player that the puppet sees.
    var adjust: (inout Player) -> Void = { _ in }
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
            miner.update(1 / rate, position: player.position, player: player, input: input, digging: game.digTarget(input), events: events)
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

    @Test func feetDoNotSlide() {
        // Half a step on the ground must cover the same distance as he walks.
        var finn = Finn(at: Vec2(10, 4)), from = (0.0, 0.0), to = (0.0, 0.0)
        finn.found()
        run(&finn, 2, miner: Vec2(6, 4)) { if from.1 == 0, $0.walk > 0.9 { from = ($0.position.x, $0.stride) }; to = ($0.position.x, $0.stride) }
        #expect(abs(abs(to.0 - from.0) / (to.1 - from.1) - 0.34) < 0.03)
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
