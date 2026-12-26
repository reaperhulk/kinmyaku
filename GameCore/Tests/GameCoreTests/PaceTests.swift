import Foundation
import Testing
@testable import GameCore

@Suite struct PaceTests {
    /// The whole climb on a few mountains. The minutes are rough, but the order of things and the gaps between them hold.
    @Test(arguments: 1...6) func somethingNewKeepsComing(seed: Int) throws {
        var player = PacePlayer(seed: UInt64(seed))
        player.play(hours: 4)
        #expect(player.progress.isFinished)
        let time = { (what: String) in player.news.first { $0.what == what }?.time ?? .infinity }
        // The first climbs end soon.
        #expect(player.purse.prefix { $0.time < time("mended lift") }.count <= 5)
        // Four new tools in one stop would leave nothing to look forward to. A stop takes less than a minute.
        for level in 4...5 {
            let times = Tool.allCases.map { time("\($0) \(level)") }
            #expect(times.max()! - times.min()! > 60)
        }
        // Time to play with the best things before the story ends, and never a hoard of coins that nothing can be bought with.
        #expect(time("rocket") < time("mended shrine") * 0.95)
        #expect(player.purse.filter { $0.time < time("mended shrine") }.allSatisfy { $0.coins < 12_000 })
        let gaps = zip(player.news, player.news.dropFirst()).map { $1.time - $0.time }
        #expect(gaps.max()! < 9 * 60)
    }

    /// Set PACE to a number of mountains to print when everything arrives on them.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["PACE"] != nil)) func printPace() async {
        let count = Int(ProcessInfo.processInfo.environment["PACE"]!) ?? 20
        let refused = Tool(rawValue: ProcessInfo.processInfo.environment["WITHOUT"] ?? "")
        let isNew = ProcessInfo.processInfo.environment["NEW"] != nil
        let players = await withTaskGroup(of: PacePlayer.self) { group in
            for seed in 1...count { group.addTask {
                var player = PacePlayer(seed: UInt64(seed), style: isNew ? .new : .sure)
                if let refused { player.refused = [refused] }
                player.play(hours: 30)
                return player
            } }
            return await group.reduce(into: []) { $0.append($1) }
        }
        var times: [String: [Double]] = [:]
        for player in players { for item in player.news { times[item.what, default: []].append(item.time / 60) } }
        let middle = { (list: [Double]) in list.sorted()[list.count / 2] }
        for (what, list) in times.sorted(by: { middle($0.value) < middle($1.value) }) {
            let sorted = list.sorted()
            print("PACE", String(format: "%6.1f  %6.1f-%6.1f  %3d/%d ", middle(list), sorted[sorted.count / 10], sorted[sorted.count * 9 / 10], list.count, count), what)
        }
        let ends = players.map { $0.time / 60 }, trips = players.map { Double($0.trips) }
        print("PACE end", ends.min()!, middle(ends), ends.max()!, "finished", players.count { $0.progress.isFinished }, "trips", middle(trips), "climb", middle(players.map(\.longestClimb)))
        for share in stride(from: 0.1, through: 1, by: 0.1) {
            let at = players.map { player in player.purse.last { $0.time <= player.time * share } ?? player.purse[0] }
            print("PACE purse", Int(share * 100), "% coins", Int(middle(at.map { Double($0.coins) })), "gold", Int(middle(at.map { Double($0.gold) })), "row", Int(middle(at.map { Double($0.depth) })))
        }
        print("PACE coins earned", middle(players.map { Double($0.earned) }))
        for player in players where !player.progress.isFinished {
            let p = player.progress
            let left = Layer.allCases.map { layer in (layer.rawValue * Layer.rows..<(layer.rawValue + 1) * Layer.rows).reduce(0) { sum, y in sum + (0..<40).count { player.world[$0, y].ore == .gold } } }
            print("PACE stuck", p.gold, p.pack, p.levels, p.reached.count, "left", Repair.allCases.filter { !p.repairs.contains($0) }, "gold in rock", left, "trips", player.trips)
        }
        for name in ["stamp", "elara", "treasure", "ability"] { print("PACE share", name, middle(players.map { Double($0.news.count { $0.what.contains(name) }) })) }
        print("PACE share leaves", middle(players.map { Double($0.leaves) }))
        print("PACE trips before the lift", middle(players.map { player in Double(player.purse.prefix { purse in purse.time < player.news.first { $0.what == "mended lift" }!.time }.count) }))
        var gaps: [(Double, String)] = []
        for player in players {
            for (a, b) in zip(player.news, player.news.dropFirst()) { gaps.append(((b.time - a.time) / 60, "\(a.what) at \(Int(a.time / 60)) → \(b.what)")) }
        }
        for gap in gaps.sorted(by: { $0.0 > $1.0 }).prefix(25) { print("PACEGAP", String(format: "%.1f", gap.0), gap.1) }
    }
}
