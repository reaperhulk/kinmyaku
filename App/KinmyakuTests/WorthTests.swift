import GameCore
import Testing
@testable import Kinmyaku

/// What the screens say things are worth has to be what the player gets.
@MainActor
struct WorthTests {
    @Test func everyPieceOfASaleCanBeHeard() {
        var progress = Progress()
        progress.pack = [.copper: 3, .silver: 2, .gold: 1]
        let sale = Sale(VillageState(progress)), shares = (0...600).map { Double($0) / 600 }
        let heard = zip(shares, shares.dropFirst()).compactMap { sale.piece(from: $0, to: $1) }
        #expect(heard.count { $0 == .copper } == 3 && heard.count { $0 == .silver } == 2 && heard.count { $0 == .gold } == 1)
        #expect(sale.piece(from: 0.4, to: 0.4) == nil)
    }

    @Test func firstPiecesAndRecordsComeOnce() {
        var firsts = GameSession.Firsts()
        let first = firsts.take(.opal), again = firsts.take(.opal)
        #expect(first && !again)
        // The first sale has nothing to beat.
        let sales = [10, 8, 11, 11].map { firsts.sell(for: $0) }
        #expect(sales == [false, false, true, false])
    }

    @Test func whatWeighsNothingFillsNoRoomInThePack() throws {
        var progress = GameCore.Progress()
        progress.pack = [.copper: 30, .opal: 2]
        #expect(VillageState(progress).packLoad == 32)
        // Everything is found by then, the gourd too.
        progress = try #require(Warp.afterTheEnding.game()).progress
        progress.pack = [.copper: 30, .opal: 2]
        #expect(VillageState(progress).packLoad == 2 && VillageState(progress).packCount == 32)
    }

    @Test func aSaleCountsUpToWhatTheVillagePays() {
        var progress = GameCore.Progress()
        progress.pack = [.copper: 7, .silver: 3, .pearl: 1, .gold: 2]
        progress.coins = 11
        let state = VillageState(progress), sale = Sale(state)
        #expect(state.packCount == 13)
        #expect(sale.lines.map(\.ore) == [.copper, .silver, .pearl])
        #expect(sale.coins(at: 0) == 0)
        #expect(sale.gold(at: 0) == 0)
        var last = 0
        for step in 0...100 {
            let coins = sale.coins(at: Double(step) / 100)
            #expect(coins >= last)
            last = coins
        }
        let earned = progress.unloadPack()
        #expect(last == earned)
        #expect(sale.total == earned)
        #expect(state.packWorth == earned)
        #expect(sale.coinsBefore + last == progress.coins)
        #expect(sale.goldBefore + sale.gold(at: 1) == progress.gold)
        // The second ore waits until the first is counted.
        #expect(sale.coins(at: 0.25) == 7 * 5)
        #expect(sale.seconds == 2)
    }

    @Test func aPackOfGoldAloneStillTakesATurn() {
        var progress = GameCore.Progress()
        progress.pack = [.gold: 3]
        let sale = Sale(VillageState(progress))
        #expect(sale.total == 0)
        #expect(sale.gold(at: 1) == 3)
        #expect(sale.seconds > 0)
    }

    @Test func goalsStartWithWhatIsPaidFor() {
        var progress = GameCore.Progress()
        (progress.coins, progress.gold) = (36, 1)
        progress.pack = [.copper: 1, .gold: 2]
        let state = VillageState(progress)
        let goals = state.goals()
        #expect(goals.filter(\.isReached).count == 2)
        #expect(goals.prefix(2).allSatisfy { $0.isReached })
        #expect(goals.contains { $0.kind == .mending(.lanterns) && $0.missing == 2 })
        #expect(!goals.contains { $0.kind == .mending(.shrine) })
        #expect(state.goals(withPack: true).contains { $0.kind == .mending(.lanterns) && $0.isReached })
        #expect(state.goals(withPack: true).contains { $0.kind == .tool(.pickaxe, level: 2) && $0.have == 41 })
        let few = state.fewGoals(3)
        #expect(few.count == 3)
        #expect(few.contains { $0.isForGold })
        #expect(few.contains { !$0.isForGold })
    }

    @Test func everyToolSaysWhatChanges() {
        var progress = GameCore.Progress()
        for tool in Tool.allCases {
            let changes = ToolChange.all(tool, progress)
            #expect(!changes.isEmpty)
            for change in changes { #expect(change.now != change.next, "\(tool) \(change.name)") }
        }
        #expect(ToolChange.all(.pickaxe, progress) == [ToolChange(name: "Clay", now: "3", next: "2", unit: "blows"), ToolChange(name: "Can dig stone")])
        let burns = ToolChange.all(.lamp, progress)[0]
        #expect(burns.now.map(seconds) == Int(progress.lampSeconds.rounded()))
        #expect(progress.better(.lamp).map { Int($0.lampSeconds.rounded()) } == seconds(burns.next))
        #expect(ToolChange.all(.pack, progress) == [ToolChange(name: "Holds", now: "\(progress.packCapacity)", next: "\(progress.better(.pack)?.packCapacity ?? 0)", unit: "pieces")])
        // Every step of every tool has something better to show, and the last level has nothing more.
        for tool in Tool.allCases {
            while let next = progress.better(tool) {
                let changes = ToolChange.all(tool, progress)
                #expect(!changes.isEmpty)
                for change in changes { #expect(change.now != change.next, "\(tool) \(change.name) \(change.next)") }
                progress = next
            }
            #expect(ToolChange.all(tool, progress).isEmpty)
        }
    }

    /// "2:10" is 130.
    private func seconds(_ time: String) -> Int { time.split(separator: ":").compactMap { Int($0) }.reduce(0) { $0 * 60 + $1 } }

    @Test func pickupsOfOneOreJoinAndTheOldestGivesWay() {
        var log = PickupLog()
        log.add(.copper, worth: 5, at: 0)
        log.add(.copper, worth: 5, at: 1)
        #expect(log.pickups.count == 1)
        #expect(log.pickups[0].total == 10)
        log.expire(at: 1.7)
        #expect(log.pickups.count == 1)
        for ore in [Ore.silver, .gold, .amethyst, .opal] { log.add(ore, worth: 1, at: 2) }
        #expect(log.pickups.count == PickupLog.most)
        #expect(!log.pickups.contains { $0.ore == .copper })
        #expect(Set(log.pickups.map(\.id)).count == PickupLog.most)
        log.expire(at: 2 + PickupLog.seconds)
        #expect(log.pickups.isEmpty)
    }
}
