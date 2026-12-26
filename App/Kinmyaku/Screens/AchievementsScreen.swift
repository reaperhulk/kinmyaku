import GameCore
import SwiftUI

/// What the page of achievements shows. Made from the game, or by hand for a preview.
struct AchievementsState: Equatable {
    struct Row: Equatable, Identifiable {
        var achievement: Achievement
        var count: Int
        var isEarned: Bool
        var id: Achievement { achievement }
    }

    /// In the order of the game's own list, without those that are still secret.
    var rows: [Row] = []
    var secrets = 0

    var earned: Int { rows.count(where: \.isEarned) }
    var total: Int { rows.count + secrets }
}

extension AchievementsState {
    init(_ game: Game) {
        for achievement in Achievement.allCases {
            guard game.mentions(achievement) else { continue }
            guard !game.hides(achievement) else { secrets += 1; continue }
            rows.append(Row(achievement: achievement, count: game.progress(of: achievement), isEarned: game.deeds.earned.contains(achievement)))
        }
    }
}

struct AchievementsScreen: View {
    let state: AchievementsState
    let close: () -> Void

    var body: some View {
        MenuFrame(title: "Achievements", close: close) { size in
            Page {
                Text("\(state.earned) of \(state.total) earned").font(.carved(17))
                GoldLine(share: Double(state.earned) / Double(max(state.total, 1))).padding(.vertical, 4)
                RowColumns(width: size.width) {
                    ForEach(state.rows) { AchievementRow(row: $0) }
                    if state.secrets > 0 { secrets }
                }
            }
        }
    }

    private var secrets: some View {
        MenuRow(title: state.secrets == 1 ? "A secret" : "\(state.secrets) secrets", detail: "You will know when you get there") {
            Drawing("Stamps/empty", 60).overlay { Sign("lock", size: 22).opacity(0.6) }.frame(width: 64, height: 64)
        } extra: {
        } trailing: {
        }
        .accessibilityElement(children: .combine)
    }
}

private struct AchievementRow: View {
    let row: AchievementsState.Row

    var body: some View {
        let achievement = row.achievement
        MenuRow(title: achievement.title, detail: achievement.detail) {
            Drawing(achievement.picture, 60)
                .saturation(row.isEarned ? 1 : 0)
                .opacity(row.isEarned ? 1 : 0.35)
                .frame(width: 64, height: 64)
        } extra: {
        } trailing: {
            if row.isEarned {
                Sign("tick", size: 22).foregroundStyle(ScreenArt.oldGold)
            } else if achievement.goal > 1 {
                Text("\(row.count.formatted()) of \(achievement.goal.formatted())").font(.printed(15, .subheadline)).fixedSize()
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(row.isEarned ? "Earned" : "Not earned yet")
    }
}

/// Comes up for a moment when one is earned. Smaller than the card for a find, because it stops nobody.
struct AchievementNotice: View {
    let achievement: Achievement
    @Environment(\.accessibilityReduceMotion) private var isStill

    var body: some View {
        HStack(spacing: 11) {
            Drawing(achievement.picture, 46)
            VStack(alignment: .leading, spacing: 0) {
                Text("Achievement").font(.carved(13, .caption)).foregroundStyle(ScreenArt.seal)
                Text(achievement.title).font(.carved(19)).lineLimit(1).minimumScaleFactor(0.6)
            }
        }
        .padding(.leading, 15)
        .padding(.trailing, 22)
        .padding(.vertical, 9)
        .paperSheet(mended: true)
        .padding(.horizontal, 12)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityElement(children: .combine)
        .allowsHitTesting(false)
        .task { AccessibilityNotification.Announcement("Achievement. \(achievement.title)").post() }
        .transition(isStill ? .opacity : .move(edge: .top).combined(with: .opacity))
    }
}

extension Achievement {
    var title: String {
        switch self {
        case .firstGold: "First glint"
        case .manyTiles: "Moving mountains"
        case .stashes: "Left behind long ago"
        case .fullPack: "Not one crumb more"
        case .darkHome: "Home by feel"
        case .steam: "Up with the steam"
        case .vault: "Behind the blue tiles"
        case .animals: "Good neighbours"
        case .fireAndIce: "Fire and Ice"
        case .roseCity: "Rose City"
        case .redEarth: "Red Earth"
        case .edgeOfTheSea: "Edge of the Sea"
        case .seam: "The Seam"
        case .firstRepair: "Better with gold"
        case .tenRepairs: "Lights in the windows"
        case .wholeStreet: "The whole street"
        case .shrine: "The last repair"
        case .bestTool: "Master's work"
        case .allBestTools: "Nothing left to buy"
        case .abilities: "Well equipped"
        case .charms: "Three for luck"
        case .firstStamp: "First stamp"
        case .allStamps: "Around the world"
        case .firstElara: "There you are"
        case .allElaras: "Every hiding place"
        case .finn: "Here all along"
        case .everything: "Nothing left to find"
        }
    }

    var detail: String {
        switch self {
        case .firstGold: "Find a piece of gold"
        case .manyTiles: "Dig away 1,000 blocks"
        case .stashes: "Break open 10 casks, jars or chests"
        case .fullPack: "Bring a full pack home"
        case .darkHome: "Come home after your lamp has gone out"
        case .steam: "Let a steam vent throw you up"
        case .vault: "Open a sealed vault"
        case .animals: "Meet all 15 kinds of animals"
        case .fireAndIce: "Reach the second layer"
        case .roseCity: "Reach the third layer"
        case .redEarth: "Reach the fourth layer"
        case .edgeOfTheSea: "Reach the fifth layer"
        case .seam: "Reach the hall under the mountain"
        case .firstRepair: "Mend a building"
        case .tenRepairs: "Mend 10 buildings"
        case .wholeStreet: "Mend every building but the shrine"
        case .shrine: "Mend the shrine"
        case .bestTool: "Own one tool of the best kind"
        case .allBestTools: "Own the best of every tool"
        case .abilities: "Find all four tools hidden in the mountain"
        case .charms: "Wear three charms at once"
        case .firstStamp: "Find a travel stamp"
        case .allStamps: "Find all 15 travel stamps"
        case .firstElara: "Find Elara"
        case .allElaras: "Find Elara in every layer"
        case .finn: "Find Finn"
        case .everything: "Mend everything, and find every stamp and treasure"
        }
    }

    var picture: String {
        switch self {
        case .firstGold: "Icons/ore_gold"
        case .manyTiles: "Tools/pickaxe_2"
        case .fullPack: "Tools/pack_2"
        case .shrine: "Repairs/shrine_mended"
        case .bestTool: "Tools/pickaxe_6"
        case .allBestTools: "Tools/lamp_6"
        case .abilities: "Tools/grapple_line"
        case .firstElara: "Portraits/elara"
        case .finn: "Portraits/finn"
        case .stashes, .darkHome, .steam, .vault, .animals, .fireAndIce, .roseCity, .redEarth, .edgeOfTheSea, .seam, .firstRepair, .tenRepairs,
             .wholeStreet, .charms, .firstStamp, .allStamps, .allElaras, .everything: "Achievements/\(self)"
        }
    }
}
