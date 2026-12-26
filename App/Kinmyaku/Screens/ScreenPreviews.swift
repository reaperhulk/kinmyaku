#if DEBUG
import GameCore
import SwiftUI

/// Every screen with made-up numbers, for Xcode's canvas. Resize the canvas to see the Duo's shapes.
@MainActor
private enum Sample {
    static let village = VillageState(
        coins: 1_240, gold: 9,
        pack: [.copper: 6, .silver: 4, .amethyst: 2, .gold: 2], packWorth: 86,
        tools: [
            .init(tool: .pickaxe, level: 2, price: 800, canBuy: true, needsRepair: false),
            .init(tool: .lamp, level: 1, price: 180, canBuy: true, needsRepair: false),
            .init(tool: .pack, level: 2, price: 700, canBuy: false, needsRepair: true),
            .init(tool: .boots, level: 5, price: nil, canBuy: false, needsRepair: false),
        ],
        mendings: [.bathhouse, .forge, .stampOffice, .assayOffice].map { .init(repair: $0, isDone: false, canAfford: $0 != .assayOffice) }
            + [.lanterns, .workshop, .lift, .teahouse].map { .init(repair: $0, isDone: true, canAfford: false) },
        stamps: [.japan, .iceland, .antarctica, .jordan, .egypt, .morocco], worn: [.iceland, .antarctica], charmSlots: 2)

    static var map: MapState {
        var state = MapState(height: 308)
        state.open = Array(repeating: false, count: state.width * state.height)
        func open(_ xs: ClosedRange<Int>, _ ys: ClosedRange<Int>) {
            for y in ys { for x in xs { state.open[y * state.width + x] = true } }
        }
        open(20...21, 0...12); open(9...21, 12...13); open(9...10, 13...31); open(10...28, 30...31); open(27...28, 31...52)
        open(18...30, 46...52); open(1...3, 55...61); open(3...18, 51...52); open(3...4, 52...58)
        state.markers = [.init(kind: .lift, cell: Cell(2, 61)), .init(kind: .stamp, cell: Cell(28, 40)), .init(kind: .cat, cell: Cell(10, 25))]
        state.player = Cell(24, 51)
        return state
    }

    static let achievements = AchievementsState(
        rows: Achievement.allCases.filter { !$0.isSecret }.enumerated().map { index, one in
            .init(achievement: one, count: index % 3 == 0 ? one.goal : one.goal / 2, isEarned: index % 3 == 0)
        }, secrets: Achievement.allCases.count(where: \.isSecret))

    static let display = PlayDisplayState(health: 3, maxHealth: 5, lamp: 0.62, packCount: 14, packCapacity: 24, coins: 1_240, gold: 9, bubbles: 5)
}

private struct VillagePreview: View {
    @State var tab: VillageTab

    var body: some View {
        VillageMenu(state: Sample.village, tab: $tab) {}
            .background { ScreenArt.texture("waves").ignoresSafeArea() }
    }
}

private struct SettingsPreview: View {
    @State private var settings = ScreenSettings()

    var body: some View { SettingsScreen(settings: $settings) {}.background(.black.opacity(0.6)) }
}

#Preview("Title") {
    GeometryReader { space in
        let inset = space.safeAreaInsets
        let size = CGSize(width: space.size.width + inset.leading + inset.trailing, height: space.size.height + inset.top + inset.bottom)
        let layout = ScreenLayout(size: size, insets: .init(top: inset.top, left: inset.leading, bottom: inset.bottom, right: inset.trailing))
        TitleScreen(layout: layout, hasGame: true, start: {}, openSettings: {}) { Color.clear }
    }
}
#Preview("Shop") { VillagePreview(tab: .shop) }
#Preview("Mend") { VillagePreview(tab: .mend) }
#Preview("Charms") { VillagePreview(tab: .charm) }
#Preview("Stamps") { VillagePreview(tab: .stamp) }
#Preview("Map") { MapScreen(state: Sample.map) {}.background { ScreenArt.texture("waves").ignoresSafeArea() } }
#Preview("Pocket map") {
    PocketMap(state: Sample.map, pack: Sample.village.pack, depth: 51).frame(width: 440, height: 300)
}
#Preview("Pause") { PauseScreen(resume: {}, openMap: {}, openStamps: {}, openAchievements: {}, openSettings: {}, openHowToPlay: {}, goHome: {}).background(.black.opacity(0.6)) }
#Preview("Achievements") {
    AchievementsScreen(state: Sample.achievements) {}.background { ScreenArt.texture("waves").ignoresSafeArea() }
}
#Preview("How to play") { HowToPlayScreen {}.background { ScreenArt.texture("waves").ignoresSafeArea() } }
#Preview("Prompts") {
    ScrollView {
        VStack(spacing: 12) {
            ForEach(LessonSign.allCases, id: \.self) { LessonCard("Push toward the wall and press jump", sign: $0) }
        }
    }
    .background(Color(red: 0.2, green: 0.33, blue: 0.42))
}
#Preview("Settings") { SettingsPreview() }
#Preview("Lift") { LiftMenu(here: .fireAndIce, destinations: [.village, .roseCity, .redEarth], ride: { _ in }) {} }
#Preview("Play") {
    ZStack(alignment: .top) {
        Color(red: 0.2, green: 0.33, blue: 0.42).ignoresSafeArea()
        PlayDisplay(state: Sample.display, actions: [PlayAction(sign: "house", title: "Go home") {}, PlayAction(sign: "send", title: "Send pack") {}]) {}
        TouchArt(stick: .init(base: CGPoint(x: 90, y: 640), knob: CGPoint(x: 112, y: 628)), jumpCenter: CGPoint(x: 340, y: 680),
                 isJumpHeld: false, hookCenter: CGPoint(x: 266, y: 614), isHookHeld: true, pickaxeCenter: CGPoint(x: 242, y: 688), pickaxeLevel: 1, isPickaxeHeld: false)
    }
}
#Preview("Finds") {
    VStack(spacing: 16) {
        ArrivalBanner(title: "Fire and Ice", detail: "Layer 2, 60 m down")
        FindCard(.stamp(.iceland), catsLeft: 4)
        FindCard(.ability(.grapple), catsLeft: 4)
        FindCard(.elara(.cedarRoots), catsLeft: 4)
        Toast(text: "Your pack is full")
        AchievementNotice(achievement: .firstRepair)
    }
}
#endif
