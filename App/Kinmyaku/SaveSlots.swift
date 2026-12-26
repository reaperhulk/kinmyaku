import Foundation
import GameCore
import SwiftUI

/// Three separate games, for trying things out. The first is where the only game has always been.
struct SaveSlots {
    static let count = 3
    /// Where the places to try out are played. It is never in the list.
    static let test = 4
    #if SLOTS
    static let areShown = true
    #else
    static let areShown = false
    #endif

    struct Summary: Equatable, Sendable {
        /// The deepest layer she has reached, in metres, or 0 in the village.
        let depth: Int
        let coins: Int, gold: Int, repairs: Int
        /// In seconds.
        let time: Double
        let date: Date
    }

    let folder: URL
    let defaults: UserDefaults?
    private static let key = "slot"

    /// The one being played, from 1. A version that does not show them always plays the first.
    var current: Int {
        get { Self.areShown ? min(max(defaults?.integer(forKey: Self.key) ?? 1, 1), Self.count) : 1 }
        nonmutating set { defaults?.set(newValue, forKey: Self.key) }
    }

    func folder(of slot: Int) -> URL { slot == 1 ? folder : folder.appending(path: "Slot \(slot)", directoryHint: .isDirectory) }

    func store(_ slot: Int) -> SaveStore {
        try? FileManager.default.createDirectory(at: folder(of: slot), withIntermediateDirectories: true)
        return SaveStore(directory: folder(of: slot))
    }

    func summary(_ slot: Int) -> Summary? {
        guard let game = store(slot).load() else { return nil }
        let file = folder(of: slot).appending(path: "kinmyaku.save"), progress = game.progress
        let date = (try? FileManager.default.attributesOfItem(atPath: file.path))?[.modificationDate] as? Date
        return Summary(depth: (progress.reached.map(\.floor).max() ?? 0), coins: progress.coins, gold: progress.gold,
                       repairs: progress.repairs.count, time: game.time, date: date ?? .now)
    }

    /// Only this one. The next game in it begins at the opening.
    func erase(_ slot: Int) {
        for name in ["kinmyaku.save", "kinmyaku.previous.save", "kinmyaku.next.save"] { try? FileManager.default.removeItem(at: folder(of: slot).appending(path: name)) }
        defaults?.removeObject(forKey: GameSession.lessonsKey(slot: slot))
        defaults?.removeObject(forKey: GameSession.firstsKey(slot: slot))
        defaults?.removeObject(forKey: GameSession.sceneKey(slot: slot))
    }
}

/// Chooses between them, starts one again, or erases one.
struct SlotsScreen: View {
    let slots: SaveSlots
    let play: (Int) -> Void
    /// Erases it, and plays it from the beginning if asked to.
    let erase: (Int, _ plays: Bool) -> Void
    let close: () -> Void
    @State private var summaries: [SaveSlots.Summary?] = []
    @State private var question: (slot: Int, plays: Bool)?

    var body: some View {
        PaperCard(width: 440) {
            if let question { ask(question.slot, question.plays) } else { list }
        }
        .onAppear(perform: read)
    }

    private func read() { summaries = (1...SaveSlots.count).map(slots.summary) }

    @ViewBuilder private var list: some View {
        HStack {
            Text("Saved games").font(.carved(26, .title)).accessibilityAddTraits(.isHeader)
            Spacer()
            RoundButton(sign: "close", title: "Close", kind: .red, action: close)
        }
        ForEach(summaries.indices, id: \.self) { index in
            RowLine()
            row(index + 1, summaries[index])
        }
    }

    private func row(_ slot: Int, _ summary: SaveSlots.Summary?) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 10) {
                Text("\(slot)").font(.carved(24)).foregroundStyle(slot == slots.current ? ScreenArt.seal : ScreenArt.ink)
                if let summary {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(summary.depth) m · \(summary.coins) coins · \(summary.gold) gold · \(summary.repairs) of \(Repair.allCases.count) mended")
                        Text("\(Duration.seconds(summary.time).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))) · "
                            + summary.date.formatted(date: .abbreviated, time: .shortened)).opacity(0.75)
                    }
                    .font(.printed(14, .subheadline))
                } else {
                    Text("Empty").font(.printed(16)).opacity(0.75)
                }
            }
            HStack(spacing: 8) {
                Button(summary == nil ? "Begin" : "Play") { play(slot) }.buttonStyle(InkButtonStyle(kind: .red, size: 15, height: 44, fills: true))
                if summary != nil {
                    Button("Start again") { question = (slot, true) }.buttonStyle(InkButtonStyle(kind: .blue, size: 15, height: 44, fills: true))
                    Button("Erase") { question = (slot, false) }.buttonStyle(InkButtonStyle(kind: .paper, size: 15, height: 44, fills: true))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func ask(_ slot: Int, _ plays: Bool) -> some View {
        Text(plays ? "Start game \(slot) again?" : "Erase game \(slot)?").font(.carved(24, .title2)).accessibilityAddTraits(.isHeader)
        Text("The game that is there now will be gone for good. The other two stay as they are.").font(.printed(16)).multilineTextAlignment(.center)
        Button(plays ? "Start again" : "Erase") {
            question = nil
            erase(slot, plays)
            read()
        }
        .buttonStyle(InkButtonStyle(kind: .red, height: 54, fills: true))
        Button("Keep it") { question = nil }.buttonStyle(InkButtonStyle(kind: .paper, height: 54, fills: true))
    }
}
