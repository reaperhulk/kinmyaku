import Foundation
import Testing
@testable import GameCore

/// The valley where the wind carries her.
@Suite struct WindTests {
    private let place = SidePlace.windyPeak
    private var left: Double { Double(place.corner.x) }
    private var top: Double { Double(place.top) }

    /// Holds jump and steers to a column until she stands at a certain row.
    private func fly(_ walker: inout Walker, to x: Double, row: Double, steersAbove: Double? = nil, seconds: Int = 20, orNot isFree: Bool = false) throws {
        walker.go(Move())
        for count in 0..<(seconds * 12) {
            let p = walker.game.player.position
            if walker.game.player.grounded, p.y == top + row, abs(p.x - left - x) < 1.5 { for _ in 0..<6 { walker.go(Move()) }; return }
            let off = left + x - p.x, steers = steersAbove.map { p.y < top + $0 } ?? true
            walker.go(Move(x: steers && abs(off) > 0.3 ? (off > 0 ? 1 : -1) : 0, jump: count % 8 < 6))
        }
        if isFree { return }
        let p = walker.game.player.position
        Issue.record("fell short at \(p.x - left) \(p.y - top) on the way to \(x) \(row)")
        throw CancellationError()
    }

    private func knock(_ walker: inout Walker) {
        while !walker.game.player.grounded { walker.go(Move()) }
        walker.go(Move(swing: true)); for _ in 0..<8 { walker.go(Move()) }
    }

    /// Whatever the vanes say, she can step off every ledge without knowing any trick, and get up to both vanes again.
    @Test(arguments: [[], [0], [1], [0, 1]] as [Set<Int>]) func nobodyIsKeptAnywhere(turned: Set<Int>) throws {
        for (x, row) in [(6.5, 10.0), (4.5, 23), (37.5, 17), (37.5, 11), (5.5, 18), (21.5, 24)] {
            var walker = Walker(game: PlaceTests.visitor(in: place))
            walker.game.promises.turned[place] = turned
            walker.game.player.position = Vec2(left + x, top + row)
            for _ in 0..<6 { walker.go(Move()) }
            // Off the ledge and over to the first wind, up over whatever is in the way.
            func isOut() -> Bool { abs(walker.game.player.position.x - left - 16.5) < 1.5 && walker.game.player.position.y > top + 19 }
            for step in 0..<600 where !isOut() {
                walker.go(Move(x: walker.game.player.position.x < left + 16.5 ? 1 : -1, jump: step % 24 < 4))
            }
            #expect(isOut(), "kept at \(x) \(row), now at \(walker.game.player.position)")
            // The lower vane is always within reach from the meadow.
            try walker.walk(to: left + 15.5)
            try fly(&walker, to: 21, row: 24, steersAbove: 22.8)
        }
    }

    /// The whole way: the kite in the meadow, the first vane, across and back up, the second vane, across, and up the wind that breathes.
    @Test func theWindCarriesHerToTheTop() throws {
        var walker = Walker(game: PlaceTests.visitor(in: place))
        #expect(place.lanterns.count == 5 && place.vanes.count == 2 && walker.game.progress(of: .kites) == (0, 5))
        try walker.walk(to: left + 8.5)
        try walker.walk(to: left + 34.5)
        #expect(walker.game.progress(of: .kites).done == 1)
        // Back through the arch and up to the rock.
        try walker.walk(to: left + 15.5)
        try fly(&walker, to: 21, row: 24, steersAbove: 22.8)
        try walker.walk(to: left + 21.5)
        knock(&walker)
        #expect(walker.game.isTurned(1, in: place))
        try walker.walk(to: left + 18.6)
        try fly(&walker, to: 7, row: 23)
        try walker.walk(to: left + 4.5)
        #expect(walker.game.progress(of: .kites).done == 2)
        try walker.walk(to: left + 15.5)
        try fly(&walker, to: 21, row: 24, steersAbove: 22.8)
        try walker.walk(to: left + 21.5)
        knock(&walker)
        try walker.walk(to: left + 24.6)
        try fly(&walker, to: 27.5, row: 17, seconds: 3, orNot: true)
        try fly(&walker, to: 31, row: 17)
        try walker.walk(to: left + 37.5)
        #expect(walker.game.progress(of: .kites).done == 3)
        try walker.walk(to: left + 34)
        try fly(&walker, to: 37.4, row: 11, steersAbove: 10.6)
        #expect(walker.game.progress(of: .kites).done == 4)
        try walker.walk(to: left + 31.5)
        knock(&walker)
        #expect(walker.game.isTurned(0, in: place))
        try walker.walk(to: left + 30.6)
        try fly(&walker, to: 12.6, row: 18)
        try walker.walk(to: left + 5.5)
        #expect(walker.game.painting != nil)
        try walker.walk(to: left + 12)
        try fly(&walker, to: 8.5, row: 10, steersAbove: 9.6)
        try walker.walk(to: left + 6.5)
        #expect(walker.game.isAwake(place) && walker.game.isDone(.kites))
        try walker.walk(to: left + 3.5)
        try walker.walk(to: left + 8.5)
        #expect(walker.game.doorway == .home(from: place) && walker.seen == Set(place.tales.joined()))
        try walker.record(place)
    }
}
