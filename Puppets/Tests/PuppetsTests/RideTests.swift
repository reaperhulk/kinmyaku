@testable import GameCore
@testable import Puppets
import Testing

/// Finn on her back: tied on after the hug, safe whenever she is not, asleep on a quiet walk.
@Suite struct RideTests {

    private func ride(_ seconds: Double, _ miner: inout Miner, x: (Double) -> Double = { _ in 10 }, events: (Int) -> [Event] = { _ in [] }, points: (Double) -> Vec2? = { _ in nil },
                      lamp: Double = 100, each: (Miner, Double) -> Void = { _, _ in }) {
        var player = Stage().game.player, mesh = Mesh()
        for frame in 0..<Int(seconds * 60) {
            let time = Double(frame) / 60, place = Vec2(x(time), 4)
            player.velocity = Vec2((x(time + 1 / 60) - x(time)) * 60, 0)
            player.position = place
            player.lampLeft = lamp
            miner.finnPointsAt = points(time)
            miner.update(1 / 60, position: place, player: player, input: Input(), digging: nil, events: events(frame))
            miner.draw(into: &mesh)
            check(mesh, near: place, within: 6)
            each(miner, time)
        }
    }

    @Test func hidesWhenSheIsHurt() {
        var miner = Miner()
        miner.carriesFinn = true
        ride(1, &miner)
        #expect(miner.finnsMouth != nil && miner.duck == 0)
        ride(4, &miner, events: { $0 == 6 ? [.hurt] : [] }, points: { _ in Vec2(15, 3) }) { miner, time in
            if time > 0.1, time < 0.6 { #expect(miner.finnsMouth == nil || time < 0.2) }
            if time > 0.3, time < 1.4 { #expect(miner.duck > 0.9) }
        }
        #expect(miner.duck == 0 && miner.finnsMouth != nil)
    }

    @Test func hidesInTheDark() {
        var miner = Miner()
        miner.carriesFinn = true
        ride(4, &miner, lamp: 0)
        #expect(miner.duck == 1 && miner.finnsMouth == nil)
    }

    @Test func sleepsOnQuietWalksAndWakesToPoint() {
        var miner = Miner()
        miner.carriesFinn = true
        ride(30, &miner, x: { 10 + 1.2 * $0 })
        #expect(miner.finnSleeps)
        ride(1, &miner, points: { _ in Vec2(16, 3) })
        #expect(!miner.finnSleeps)
    }

    @Test(arguments: [Vec2(16, 3), Vec2(4, 1), Vec2(10, 0), Vec2(4, 5)]) func pointsTheRightWay(at target: Vec2) {
        var miner = Miner(), last: [Point]?
        miner.carriesFinn = true
        ride(5, &miner, points: { $0 > 1 && $0 < 4 ? target : nil }) { miner, time in
            let finn = miner.passenger!, hands = [0, 1].map { finn.armLimb($0) }
            if let last { for i in 0...1 { #expect(length(hands[i].end - last[i]) / Puppet.unitsPerTile < 0.05) } }
            last = hands.map(\.end)
            guard time > 2, time < 4 else { return }
            let shoulder = miner.backSeat + Point(0, -57), wanted = Point(target.x, target.y) * Puppet.unitsPerTile - shoulder
            let best = hands.map { limb in let way = limb.end - limb.root; return (way.x * wanted.x + way.y * wanted.y) / (length(way) * length(wanted)) }.max()!
            #expect(best > 0.85, "\(best)")
        }
    }

    @Test func comesAlongAfterTheHug() {
        var cast = Cast(), stage = Stage(), wasOnTheGround = false, last: Point?
        let cell = Cell(10, 3)
        stage.game.world.nursery = cell
        let place = Vec2(Double(cell.x) + 0.5, Double(cell.y + 1))
        stage.game.player.position = Vec2(place.x + 0.3, place.y)
        for frame in 0..<(60 * 10) {
            let isFirst = frame == 30
            if isFirst { stage.game.progress.finds.insert(.finn) }
            for _ in 0..<2 { _ = stage.game.advance(Input()) }
            cast.update(1 / 60, stage.game, position: stage.game.player.position, input: Input(), events: isFirst ? [.found(.finn)] : [], reach: Vec2(8, 5))
            if frame > 30, !cast.miner.carriesFinn { wasOnTheGround = true }
            if cast.miner.carriesFinn {
                let seat = cast.miner.backSeat
                if let last { #expect(length(seat - last) / Puppet.unitsPerTile < 0.09) }
                last = seat
            }
        }
        #expect(wasOnTheGround && cast.miner.carriesFinn && cast.finnsMouth != nil)
    }

    @Test func aSavedGameStartsWithHimOnHerBack() {
        var cast = Cast(), stage = Stage()
        stage.game.progress.finds.insert(.finn)
        cast.update(1 / 60, stage.game, position: stage.game.player.position, input: Input(), events: [], reach: Vec2(8, 5))
        #expect(cast.miner.carriesFinn)
    }
}
