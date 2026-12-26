import Foundation
import Testing
@testable import GameCore

/// The bell hall: listen, and ring it back.
struct BellTests {
    private let place = SidePlace.bellHall

    private func visitor() -> Game {
        var game = Game(world: World(seed: 7))
        game.progress.repairs = [.pagoda]
        game.player.lampLeft = 100_000
        game.world.hidden = []
        game.stand(in: place)
        return game
    }

    /// Puts her below a bell and lets her knock it.
    private func knock(_ bell: Cell, _ game: inout Game) -> [Event] {
        var y = bell.y + 1
        while !game.world.isSolid(bell.x, y) { y += 1 }
        game.player.position = Vec2(Double(bell.x) + 0.5, Double(y))
        #expect(game.nearBell == bell)
        var events = game.advance(Input(swing: true))
        for _ in 0..<30 { events += game.advance(Input()) }
        return events
    }

    @Test func everyHallHasItsBells() {
        #expect(place.songs.map(\.bells.count) == [3, 4, 5] && place.songs.map(\.phrase.count) == [3, 4, 5])
        #expect(place.songs.map(\.floor.count) == [2, 2, 0])
        for song in place.songs { #expect(Set(song.phrase) == Set(song.bells.indices)) }
        for other in SidePlace.allCases where other != place { #expect(other.songs.isEmpty) }
    }

    @Test func singsUntilSomebodyAnswers() {
        var game = visitor(), rung: [(Int, Double)] = []
        for _ in 0..<(14 * 120) {
            for case .rang(_, let note, let isHers) in game.advance(Input()) { #expect(!isHers); rung.append((note, game.time)) }
        }
        // The first phrase, and once more after a pause.
        #expect(rung.map(\.0) == [0, 2, 1, 0, 2, 1])
        #expect(abs(rung[1].1 - rung[0].1 - Game.noteLength) < 0.02 && rung[3].1 - rung[2].1 > 4)
        #expect(game.sung(in: place) == 0)
    }

    @Test func aWrongNoteOnlyStartsThePhraseAgain() throws {
        var game = visitor()
        let song = place.songs[0]
        #expect(!knock(song.bells[0], &game).contains(.misheard(song.bells[0])) && game.songNote(in: place) == 1)
        // The first note again is a new beginning, not a mistake.
        #expect(!knock(song.bells[0], &game).contains(.misheard(song.bells[0])) && game.songNote(in: place) == 1)
        #expect(knock(song.bells[1], &game).contains(.misheard(song.bells[1])) && game.songNote(in: place) == 0)
        for note in song.phrase.dropLast() { _ = knock(song.bells[note], &game) }
        // What she has is saved, and the hall leaves her time to go on.
        game = try JSONDecoder().decode(Game.self, from: JSONEncoder().encode(game))
        for _ in 0..<(4 * 120) { _ = game.advance(Input()) }
        #expect(game.songNote(in: place) == 2)
        let events = knock(song.bells[song.phrase[2]], &game)
        #expect(events.contains(.sungBack(song.stone, left: 2)) && song.floor.allSatisfy { !game.world.isSolid($0.x, $0.y) })
        // Built again from the drawing, it is as she left it.
        var fresh = visitor()
        fresh.promises = game.promises
        fresh.settlePlaces()
        #expect(song.floor.allSatisfy { !fresh.world.isSolid($0.x, $0.y) } && fresh.world.isSolid(place.songs[1].floor[0].x, place.songs[1].floor[0].y))
        // Now its bells are for playing.
        #expect(!knock(song.bells[1], &game).contains(.misheard(song.bells[1])))
    }

    @Test func canBeWalkedThrough() throws {
        var walker = Walker(game: visitor())
        func middle(_ cell: Cell) -> Double { Double(cell.x) + 0.5 }
        for (index, song) in place.songs.enumerated() {
            for painting in place.paintings where painting.y == song.stone.y { try walker.walk(to: middle(painting)) }
            for note in song.phrase {
                try walker.walk(to: middle(song.bells[note]))
                #expect(walker.game.nearBell == song.bells[note], "bell \(note) of \(index)")
                walker.go(Move(swing: true))
                for _ in 0..<6 { walker.go(Move()) }
            }
            try #require(walker.game.sung(in: place) == index + 1)
            if let hole = song.floor.first {
                try walker.walk(to: Double(hole.x) + 1)
                for _ in 0..<12 { walker.go(Move()) }
            }
        }
        #expect(walker.game.isAwake(place) && walker.game.isDone(.bells))
        try walker.walk(to: middle(place.doorways[1]))
        #expect(walker.game.doorway == .home(from: place) && walker.seen == Set(place.tales.joined()))
        try walker.record(place)
    }
}
