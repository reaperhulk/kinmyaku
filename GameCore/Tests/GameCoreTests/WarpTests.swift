import Foundation
import Testing
@testable import GameCore

struct WarpTests {
    @Test func listsEveryPlaceOnce() {
        #expect(Set(Warp.all).count == Warp.all.count && Set(Warp.all.map(\.title)).count == Warp.all.count)
        #expect(Set(Warp.all.map(\.group)) == Set(Warp.Group.allCases))
        #expect(Warp.all.count { $0.group == .rooms } == Room.all.count)
    }

    /// She stands there with nothing in the way, can walk off, is not hurt, and has a way home.
    @Test(arguments: Warp.all) func putsHerThere(warp: Warp) throws {
        var game = try #require(warp.game())
        let start = game.player.position, health = game.player.health
        #expect(!game.world.isSolid(Int(start.x), Int(start.y - 0.01)) || start.y == 0)
        #expect(!game.world.isSolid(Int(start.x), Int(start.y - Player.height + 0.01)) || start.y == 0)
        let events = game.advance(Input())
        for _ in 0..<60 { _ = game.advance(Input()) }
        #expect(game.player.health == health)
        #expect(!events.contains { if case .earned = $0 { true } else { false } }, "nothing is announced")
        if case .room(let name) = warp { #expect(game.world.room(at: Int(start.x), Int(start.y - 0.5))?.name == name) }
        if case .stop(let stop) = warp {
            #expect(game.liftStop == stop && game.liftDestinations.contains(.village))
        }
        if warp == .beforeTheShrine {
            let isMended = game.make(.shrine)
            #expect(isMended)
        }
        #expect((warp == .afterTheEnding) == game.progress.isComplete)
        game.giveUp()
        #expect(game.isAtSurface)
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try SaveStore(directory: folder).save(game)
        #expect(SaveStore(directory: folder).load()?.progress == game.progress)
    }
}
