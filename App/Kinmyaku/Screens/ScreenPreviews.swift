#if DEBUG
import GameCore
import SwiftUI

/// Every screen with made-up numbers, for Xcode's canvas. Resize the canvas to see the Duo's shapes.
@MainActor
private enum Sample {
    static let worth: [Ore: Int] = [.copper: 5, .silver: 14, .amethyst: 40, .opal: 100, .pearl: 220]

    static let village = VillageState(
        coins: 1_240, gold: 9,
        pack: [.copper: 6, .silver: 4, .amethyst: 2, .gold: 2], packCapacity: 18, worth: worth,
        tools: [
            .init(tool: .pickaxe, level: 2, price: 800, canBuy: true, needsRepair: false,
                  changes: [.init(name: "Hard rock", now: "5", next: "3", unit: "blows"), .init(name: "Can dig dense rock"), .init(name: "Digs two blocks deep")]),
            .init(tool: .lamp, level: 1, price: 180, canBuy: true, needsRepair: false,
                  changes: [.init(name: "Burns", now: "2:20", next: "3:10"), .init(name: "Shines", now: "5", next: "5.6", unit: "blocks")]),
            .init(tool: .pack, level: 2, price: 700, canBuy: false, needsRepair: true, changes: [.init(name: "Holds", now: "26", next: "36", unit: "pieces")]),
            .init(tool: .boots, level: 5, price: nil, canBuy: false, needsRepair: false),
        ],
        mendings: [.bathhouse, .forge, .stampOffice, .assayOffice].map { .init(repair: $0, isDone: false, canAfford: $0 != .assayOffice) }
            + [.lanterns, .workshop, .lift, .teahouse].map { .init(repair: $0, isDone: true, canAfford: false) },
        ropes: .init(price: 25, held: 1, most: 3), crackers: .init(price: 30, held: 3, most: 5), leafNeeded: 52, rocketPrice: 6_000,
        treasures: [.daruma, .sunstone, .caravanKnot, .baobabGourd, .stationWhistle],
        stamps: [.japan, .iceland, .antarctica, .jordan, .egypt, .morocco], worn: [.iceland, .antarctica], charmSlots: 2)

    static var map: MapState {
        var state = MapState(height: 308)
        state.open = Array(repeating: false, count: state.width * state.height)
        func open(_ xs: ClosedRange<Int>, _ ys: ClosedRange<Int>) {
            for y in ys { for x in xs { state.open[y * state.width + x] = true } }
        }
        open(20...21, 0...12); open(9...21, 12...13); open(9...10, 13...31); open(10...28, 30...31); open(27...28, 31...52)
        open(18...30, 46...52); open(1...3, 55...61); open(3...18, 51...52); open(3...4, 52...58)
        state.markers = [.init(kind: .lift(.fireAndIce, isOpen: true), cell: Cell(2, 61)), .init(kind: .stamp, cell: Cell(28, 40)), .init(kind: .cat, cell: Cell(10, 25))]
        state.player = Cell(24, 51)
        return state
    }

    static var newMap: MapState {
        var state = MapState(height: 308)
        state.open = Array(repeating: false, count: state.width * state.height)
        state.markers = LiftStop.allCases.filter { $0 != .village }.map { .init(kind: .lift($0, isOpen: false), cell: Cell(2, $0.row + 1)) }
        return state
    }

    static let achievements = AchievementsState(
        rows: Achievement.allCases.filter { !$0.isSecret }.enumerated().map { index, one in
            .init(achievement: one, count: index % 3 == 0 ? one.goal : one.goal / 2, isEarned: index % 3 == 0)
        }, secrets: Achievement.allCases.count(where: \.isSecret))

    static let display = PlayDisplayState(health: 3, maxHealth: 5, lamp: 0.62, packCount: 14, packCapacity: 24, packWorth: 166, packGold: 2, coins: 1_240, gold: 9, bubbles: 5)
}

private struct VillagePreview: View {
    @State var tab: VillageTab

    var body: some View {
        VillageMenu(state: Sample.village, tab: $tab) {}
            .background { ScreenArt.texture("cloth").ignoresSafeArea() }
    }
}

/// Tap to pick up the next ore. Quick taps show several at once.
private struct PickupPreview: View {
    @State private var log = PickupLog()
    @State private var taps = 0

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20)) { time in
            GeometryReader { space in
                PickupStack(pickups: log.pickups, point: CGPoint(x: space.size.width / 2, y: space.size.height / 2), area: CGRect(origin: .zero, size: space.size))
            }
            .onChange(of: time.date) { log.expire(at: time.date.timeIntervalSinceReferenceDate) }
        }
        .background(Color(red: 0.2, green: 0.33, blue: 0.42))
        .onTapGesture {
            let ore = [Ore.copper, .copper, .silver, .gold, .amethyst, .opal, .pearl][taps % 7]
            log.add(ore, worth: Sample.worth[ore] ?? 0, at: Date.now.timeIntervalSinceReferenceDate)
            taps += 1
        }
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
#Preview("Pack") { PackPage(state: Sample.village) {}.background { ScreenArt.texture("cloth").ignoresSafeArea() } }
#Preview("Pickups") {
    PickupPreview()
}
#Preview("Doors") {
    VStack(spacing: 12) {
        DoorCard(repair: .teahouse, standing: .ready) {}
        DoorCard(repair: .lift, standing: .short(2)) {}
        DoorCard(repair: .forge, standing: .waiting("First dig down to Fire and Ice")) {}
    }
}
#Preview("Charms") { VillagePreview(tab: .charm) }
#Preview("Map") { MapScreen(state: Sample.map) {}.background { ScreenArt.texture("cloth").ignoresSafeArea() } }
#Preview("Map, nothing dug") { MapScreen(state: Sample.newMap) {}.background { ScreenArt.texture("cloth").ignoresSafeArea() } }
#Preview("Pocket map") {
    PocketMap(state: Sample.map, pack: Sample.village.pack, depth: 51).frame(width: 440, height: 300)
}
#Preview("Pause") { PauseScreen(mended: 21, resume: {}, openMap: {}, openStamps: {}, openAchievements: {}, openSettings: {}, openHowToPlay: {}, openAssist: {}, readMessage: {}, showCredits: {}).background(.black.opacity(0.6)) }
#Preview("Achievements") {
    AchievementsScreen(state: Sample.achievements) {}.background { ScreenArt.texture("cloth").ignoresSafeArea() }
}
#Preview("How to play") { HowToPlayScreen {}.background { ScreenArt.texture("cloth").ignoresSafeArea() } }
#Preview("Prompts") {
    ScrollView {
        VStack(spacing: 12) {
            ForEach(LessonSign.allCases, id: \.self) { LessonCard("Push toward the wall and press jump", sign: $0) }
        }
    }
    .background(Color(red: 0.2, green: 0.33, blue: 0.42))
}
#Preview("Prompts with buttons") {
    ScrollView {
        VStack(spacing: 12) {
            ForEach([ButtonSigns.playStation, .xbox, .keys], id: \.jump) { signs in
                ForEach([Lesson.walk, .jump, .digDown, .climb, .swing], id: \.self) { LessonCard($0, signs: signs) }.environment(\.buttonSigns, signs)
            }
        }
    }
    .background(Color(red: 0.2, green: 0.33, blue: 0.42))
}
#Preview("How to play with a controller") {
    HowToPlayScreen {}.background { ScreenArt.texture("cloth").ignoresSafeArea() }.environment(\.buttonSigns, .playStation)
}
#Preview("Go to") {
    GoToScreen(places: ["Street", "Shrine", "Cedar Roots", "Fire and Ice", "Grapple line", "Ending"].enumerated().map { .init(title: $1, group: ["Village", "Lift stops", "The end"][$0 / 2]) },
               go: { _ in }) {}.background { ScreenArt.texture("cloth").ignoresSafeArea() }
}
#Preview("Settings") { SettingsPreview() }
#Preview("Assist") { AssistScreen(assist: Assist(), change: { _ in }) {}.background { ScreenArt.texture("cloth").ignoresSafeArea() } }
#Preview("Assist offer") { AssistOffer(open: {}) {}.background(.black.opacity(0.6)) }
#Preview("Lift") { LiftMenu(here: .fireAndIce, destinations: [.village, .cedarHalf, .iceHalf, .roseCity], ride: { _ in }) {} }
#Preview("Play") {
    ZStack(alignment: .top) {
        Color(red: 0.2, green: 0.33, blue: 0.42).ignoresSafeArea()
        PlayDisplay(state: Sample.display, actions: [PlayAction(sign: "house", title: "Go home") {}, PlayAction(sign: "send", title: "Send pack") {}]) {}
        TouchArt(stick: .init(base: CGPoint(x: 90, y: 640), knob: CGPoint(x: 112, y: 628)), jumpCenter: CGPoint(x: 340, y: 680),
                 isJumpHeld: false, hookCenter: CGPoint(x: 266, y: 614), isHookHeld: true, pickaxeCenter: CGPoint(x: 242, y: 688), pickaxeLevel: 1, isPickaxeHeld: false,
                 crackerCenter: CGPoint(x: 346, y: 568), crackers: 3)
    }
}
#Preview("Finds") {
    VStack(spacing: 16) {
        ArrivalBanner(title: "Fire and Ice", detail: "Layer 2, 60 m down")
        FindCard(.stamp(.iceland), catsLeft: 4)
        FindCard(.ability(.grapple), catsLeft: 4)
        FindCard(.treasure(.daruma), catsLeft: 4)
        FindCard(.elara(.cedarRoots), catsLeft: 4)
        Toast(text: "Your pack is full")
        AchievementNotice(achievement: .firstRepair)
    }
}
#Preview("Treasures") {
    MenuFrame(title: "Found", close: {}) { size in
        Page {
            TreasureShelf(found: Sample.village.treasures, width: size.width)
            StampPage(found: Sample.village.stamps, size: size)
        }
    }
    .background { ScreenArt.texture("waves").ignoresSafeArea() }
}
#endif
