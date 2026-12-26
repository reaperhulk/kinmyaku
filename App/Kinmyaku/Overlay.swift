import GameCore
import Story
import SwiftUI

/// The display and the menus over the world. Everything to read or press stays inside the control area, clear of the fold.
struct Overlay: View {
    @Bindable var session: GameSession

    /// From her feet to where the things over her head begin, in tiles.
    static let head: CGFloat = 1.35
    /// From the street up to the sign that shows somebody new where to go, in tiles.
    static let signHeight: Float = 2.4

    /// Hides the world without covering it completely. The system stops taking pictures from a view that cannot be seen at all,
    /// and the game would stand still for a second, waiting to hand over the next one.
    static let cover = 0.99

    var body: some View {
        let layout = session.layout
        ZStack(alignment: .topLeading) {
            Color.clear
            if layout.arrangement != .full {
                cloth(layout.controlHalf)
                if session.screen == .play { pocketMap }
            }
            if session.screen == .play, shows("buttons") { Buttons(session: session) }
            if session.screen == .story { StoryPage(session: session) }
            backdrop
            ZStack(alignment: .topLeading) {
                if session.screen == .play, !session.isPaused, shows("labels") {
                    Street(session: session)
                    OverHead(session: session)
                }
                inArea { page }
            }
                .frame(width: layout.size.width, height: layout.size.height, alignment: .topLeading)
                .backgroundPreferenceValue(TakenKey.self) { taken in
                    if session.screen == .play, shows("voices") { Voices(session: session, taken: taken) }
                }
            if session.isAtTitle {
                title
                inArea { if session.screen == .settings { settings } else if session.screen == .slots { slots } }
            }
        }
        .environment(\.buttonSigns, session.signs)
        .frame(width: layout.size.width, height: layout.size.height)
        // Only for what changes with the page. Whatever comes and goes during play brings its own: an animation up here moves the whole
        // display with it, and then every third frame of the game comes late until it ends.
        .animation(.easeOut(duration: 0.2), value: session.screen)
    }

    private func inArea(@ViewBuilder _ content: () -> some View) -> some View {
        let area = session.layout.controlArea
        return ZStack(alignment: .top, content: content)
            .frame(width: area.width, height: area.height, alignment: .top)
            .offset(x: area.minX, y: area.minY)
    }

    @ViewBuilder private var page: some View {
        switch session.screen {
        case .play:
            if shows("page") { PlayPage(session: session).environment(\.takesFocus, false).allowsHitTesting(!session.isAsking) }
            if session.isAskingToGoHome { GoHome(session: session) }
            if session.isOfferingAssist { AssistOffer(open: session.openAssist, close: session.declineAssist) }
        case .title, .riding: EmptyView()
        case .village:
            // Reading `status` keeps this page in step with the rules.
            let _ = session.status
            VillageMenu(state: VillageState(session.game.progress), tab: $session.villageTab, rest: session.rest, buy: session.buy,
                        buyRope: session.buyRope, buyCracker: session.buyCracker, buyLeaf: session.buyLeaf, buyRocket: session.buyRocket, toggleCharm: session.toggle, hear: session.hear, close: session.close)
        case .pack: PackPage(state: VillageState(session.game.progress), close: session.close)
        case .lift:
            LiftMenu(here: session.liftStop, destinations: session.status.liftDestinations, ride: session.ride, close: session.close)
        case .pause:
            // With its type given, because the compiler gives up on a choice between nil and a method.
            let goHome: (() -> Void)? = session.status.isAtSurface ? nil : { session.askToGoHome() }
            let isOver = session.game.progress.isFinished && session.status.isAtSurface
            let message: (() -> Void)? = isOver ? { session.readMessage() } : nil, credits: (() -> Void)? = isOver ? { session.showCredits() } : nil
            PauseScreen(mended: session.game.progress.repairs.count, resume: session.close, openMap: { session.open(.map) }, openStamps: { session.open(.stamps) },
                        openAchievements: { session.open(.achievements) }, openSettings: { session.open(.settings) }, openHowToPlay: { session.open(.help) }, openAssist: { session.open(.assist) }, goHome: goHome,
                        readMessage: message, showCredits: credits, openSlots: SaveSlots.areShown ? { session.open(.slots) } : nil, openGoTo: SaveSlots.areShown ? { session.open(.goTo) } : nil,
                        climbRope: session.hands != .touch && session.status.canClimbRope ? { session.close(); session.climbRope() } : nil,
                        sendPack: session.hands != .touch && session.status.canSendPack ? { session.close(); session.sendPack() } : nil,
                        blowWhistle: session.hands != .touch && session.status.canBlowWhistle ? { session.close(); session.blowWhistle() } : nil)
        case .map: MapScreen(state: session.map, close: session.close)
        case .stamps:
            MenuFrame(title: "Found", close: session.close) { size in
                let found = VillageState(session.game.progress)
                Page {
                    TreasureShelf(found: found.treasures, width: size.width)
                    StampPage(found: found.stamps, size: size)
                }
            }
        case .achievements: AchievementsScreen(state: AchievementsState(session.game), close: session.close)
        case .help: HowToPlayScreen(jumpOnLeft: session.settings.jumpOnLeft, close: session.close)
        case .assist: AssistScreen(assist: session.game.progress.assist, change: session.setAssist, close: session.close)
        case .settings: if !session.isAtTitle { settings }
        case .slots: if !session.isAtTitle { slots }
        case .goTo: GoToScreen(places: Warp.all.map { .init(title: $0.title, group: $0.group.rawValue) }, go: { session.go(to: Warp.all[$0]) }, close: session.close)
        case .story: EmptyView()
        case .message: Message(session: session)
        }
    }

    private var settings: some View { SettingsScreen(settings: $session.settings, showTips: session.forgetLessons, close: session.close) }

    private var slots: some View {
        SlotsScreen(slots: GameSession.slots, play: session.play, erase: session.erase, close: session.close)
    }

    private var title: some View {
        TitleScreen(layout: session.layout, hasGame: session.hasGame, start: session.start, openSettings: { session.open(.settings) },
                    openSlots: SaveSlots.areShown ? { session.open(.slots) } : nil) {
            TitleMiner()
        }
        .environment(\.takesFocus, session.screen == .title)
        .overlay { if session.screen != .title { Color.black.opacity(0.58) } }
        .accessibilityHidden(session.screen != .title)
        .transition(.opacity.animation(.easeInOut(duration: 0.8)))
    }

    @ViewBuilder private var backdrop: some View {
        switch session.screen {
        case .village, .pack, .map, .stamps, .achievements, .help, .assist, .goTo: cloth(session.layout.controlHalf)
        case .pause, .settings, .slots, .lift: Color.black.opacity(0.58)
        case .riding: Color.black.opacity(Self.cover).transition(.opacity.animation(.easeInOut(duration: 0.4)))
        case .play where session.isAsking: Color.black.opacity(0.58)
        default: EmptyView()
        }
    }

    private func cloth(_ area: CGRect) -> some View {
        ScreenArt.texture("cloth")
            .frame(width: area.width, height: area.height)
            .clipped()
            .offset(x: area.minX, y: area.minY)
            // Only a menu may keep touches from the stick.
            .allowsHitTesting(session.isPaused)
    }

    /// Fills the control half of a half-open Duo.
    private var pocketMap: some View {
        let area = session.layout.controlArea
        let frame = session.layout.arrangement == .sideBySide
            ? CGRect(x: area.minX + 12, y: area.minY + 190, width: area.width - 24, height: area.height - 366)
            : CGRect(x: area.midX - 155, y: area.minY + 146, width: 310, height: area.height - 158)
        return PocketMap(state: session.map, pack: session.status.pack, depth: session.status.depth)
            .frame(width: max(frame.width, 0), height: max(frame.height, 0))
            .offset(x: frame.minX, y: frame.minY)
    }
}

/// A run that measures can leave a part out.
@MainActor private func shows(_ part: String) -> Bool {
    #if MEASURE
    !Soak.hidden.contains(part)
    #else
    true
    #endif
}

// What moves with her or with a finger changes in every frame. Each of these is a view of its own, so that the rest of the
// display is not worked out again with it.

/// The stick and the buttons.
private struct Buttons: View {
    let session: GameSession

    var body: some View {
        let layout = session.layout, touch = session.touch, status = session.status
        TouchArt(stick: touch.stick.map { .init(base: $0.base, knob: $0.knob) },
                 jumpCenter: layout.jumpCenter, isJumpHeld: touch.isJumpHeld,
                 hookCenter: status.hasLine ? layout.toolCenter : nil, isHookHeld: touch.isToolHeld,
                 pickaxeCenter: layout.pickaxeCenter, pickaxeLevel: status.pickaxe, isPickaxeHeld: touch.isPickaxeHeld,
                 crackerCenter: status.crackers > 0 ? layout.crackerCenter : nil, crackers: status.crackers, isCrackerHeld: touch.isCrackerHeld)
    }
}

/// The names of the buildings. Only the place of the whole row changes while she runs.
private struct Street: View {
    let session: GameSession

    var body: some View {
        let area = session.layout.playArea, place = session.streetPlace
        ZStack(alignment: .topLeading) {
            // On a half-open Duo they may not reach into the other half.
            if !session.streetSigns.isEmpty, place.y + StreetSigns.drop + 20 < area.maxY {
                StreetSigns(signs: session.streetSigns, tile: session.layout.tile, silent: Set(session.offers.compactMap(\.act.sign) + [session.signpost?.building].compactMap(\.self)))
                    .equatable()
                    .offset(x: place.x - area.minX, y: place.y - area.minY)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.3), value: session.streetSigns.isEmpty)
        .frame(width: area.width, height: area.height, alignment: .topLeading)
        .clipped()
        .offset(x: area.minX, y: area.minY)
    }
}

private extension Signpost {
    /// The building it already names.
    var building: StreetSign.Kind? {
        switch self {
        case .hatch: nil
        case .sell, .tools: .shop
        case .lift: .house(.lift)
        }
    }
}

private extension DoorOffer.Act {
    /// The building whose name this makes needless.
    var sign: StreetSign.Kind? {
        switch self {
        case .shop: .shop
        case .lift: .house(.lift)
        case .footBath: .house(.bathhouse)
        case .message, .credits: .house(.shrine)
        case .mend(let repair): .house(repair)
        case .enter: nil
        }
    }
}

/// What was picked up, and what can be done at a door.
private struct OverHead: View {
    let session: GameSession

    var body: some View {
        let layout = session.layout
        let pickups = session.pickups.pickups
        if let signpost = session.signpost { WaySign(signpost: signpost, point: session.signPlace, area: layout.wordArea) }
        let isCardUp = !session.finds.isEmpty || session.lesson != nil || session.toast != nil || session.achievement != nil
        PickupStack(pickups: pickups, point: pickups.isEmpty ? .zero : session.headPlace, area: layout.wordArea, isCardUp: isCardUp).allowsHitTesting(false)
        ZStack(alignment: .topLeading) {
            if !session.offers.isEmpty {
                // In a low window the rows of the display reach down to her head.
                let isLow = layout.playArea.height < 640
                DoorButtons(offers: session.offers, point: isLow ? CGPoint(x: session.headPlace.x, y: session.headPlace.y + (Overlay.head + 0.3) * layout.tile) : session.headPlace,
                            isBelow: isLow, area: layout.wordArea, act: session.act)
                    .environment(\.takesFocus, false)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: session.offers)
    }
}

/// A small sign over the place in the street where somebody new should go next. When that is out of sight, it waits at the edge and points there.
private struct WaySign: View {
    let signpost: Signpost
    let point: CGPoint
    let area: CGRect
    private static let halfWidth: CGFloat = 112
    @Environment(\.accessibilityReduceMotion) private var isStill
    @State private var isNudging = false

    /// Selling the first ore and mending the lift are what the first trips are for, so their signs are large and red.
    private var isStrong: Bool { signpost == .sell || signpost == .lift }

    var body: some View {
        let low = area.minX + Self.halfWidth, high = max(area.maxX - Self.halfWidth, low)
        let x = min(max(point.x, low), high)
        let isLeft = point.x < area.minX + 20, isRight = point.x > area.maxX - 20
        HStack(spacing: 8) {
            if isLeft { arrow(-90) }
            Sign(picture, size: isStrong ? 27 : 20)
            Text(title).font(.carved(isStrong ? 21 : 16)).lineLimit(1)
            if !isLeft { arrow(isRight ? 90 : 180) }
        }
        .foregroundStyle(isStrong ? ScreenArt.paper : ScreenArt.ink)
        .padding(.horizontal, isStrong ? 15 : 12)
        .padding(.vertical, isStrong ? 12 : 8)
        .background { ScreenArt.stretching(isStrong ? "button_red" : "button_paper", 14, 14, 16, 14) }
        .fixedSize()
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title + (isLeft ? ", to the left" : isRight ? ", to the right" : ""))
        .takesRoom()
        .position(x: x, y: min(max(point.y, area.minY + 24), area.maxY - 24))
        .allowsHitTesting(false)
        .transition(.opacity)
        .onAppear { isNudging = !isStill }
    }

    /// It nudges the way that it points.
    private func arrow(_ turned: Double) -> some View {
        Sign("arrow", size: isStrong ? 22 : 15).offset(y: isNudging ? -3 : 2)
            // Only the arrow: the place of the sign follows the camera and must not lag behind.
            .animation(isStill ? nil : .easeInOut(duration: 0.55).repeatForever(), value: isNudging)
            .rotationEffect(.degrees(turned))
    }

    private var title: String {
        switch signpost {
        case .hatch: "Way down"
        case .sell: "Sell your ore"
        case .tools: "Better tools"
        case .lift: "Mend the lift"
        }
    }

    private var picture: String {
        switch signpost {
        case .hatch: "dig"
        case .sell, .tools: "shop"
        case .lift: "mend"
        }
    }
}

/// What somebody says, clear of what is `taken` by the display.
private struct Voices: View {
    let session: GameSession
    let taken: [Anchor<CGRect>]

    var body: some View {
        if let call = session.call, !session.isPaused { SmallVoice(call: call, layout: session.layout, status: session.status) }
        ZStack(alignment: .topLeading) {
            if let speech = session.speech {
                GeometryReader { space in SpeechBubble(speech: speech, around: around(speech, taken.map { space[$0] })) }.transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: session.speech)
    }

    private func around(_ speech: Speech, _ display: [CGRect]) -> BubblePlacement.Surroundings {
        let layout = session.layout, place = session.speechPlace, tile = layout.tile
        func circle(_ center: CGPoint, _ radius: CGFloat) -> CGRect { CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2) }
        var taken = display + [circle(layout.jumpCenter, ScreenLayout.jumpRadius), circle(layout.pickaxeCenter, ScreenLayout.toolRadius)]
        if let camera = layout.cameraCorner { taken.append(camera) }
        if session.status.hasLine { taken.append(circle(layout.toolCenter, ScreenLayout.toolRadius)) }
        if session.status.crackers > 0 { taken.append(circle(layout.crackerCenter, ScreenLayout.toolRadius)) }
        return .init(point: place.point, ground: place.ground, isNote: speech.isNote,
                     miner: CGRect(x: place.feet.x - tile * 0.35, y: place.feet.y - tile * 1.1, width: tile * 0.7, height: tile * 1.1),
                     area: layout.wordArea.insetBy(dx: 12, dy: 6), taken: taken)
    }
}

/// One thing at a time comes up under the buttons for a moment.
private struct Cards: View {
    let session: GameSession

    var body: some View {
        VStack(spacing: 10) {
            if let find = session.finds.first {
                FindCard(find, catsLeft: session.catsLeft, vibrates: session.settings.vibration).id(find)
            }
            else if let lesson = session.lesson { LessonCard(lesson, signs: session.signs).id(lesson).takesRoom() }
            else if let toast = session.toast { Toast(text: toast).takesRoom() }
            else if let achievement = session.achievement { AchievementNotice(achievement: achievement).takesRoom().id(achievement) }
        }
        .animation(.easeOut(duration: 0.3), value: session.finds)
        .animation(.easeOut(duration: 0.2), value: session.toast)
        .animation(.easeInOut(duration: 0.4), value: session.lesson)
        .animation(.easeOut(duration: 0.3), value: session.achievement)
    }
}

/// The display, the buttons under it, and what comes up for a moment.
private struct PlayPage: View {
    let session: GameSession

    var body: some View {
        VStack(spacing: 10) {
            if shows("plates") { PlayDisplay(state: PlayDisplayState(session.status), actions: shows("actions") ? actions : [], pause: session.pause, openPack: session.openPack) }
            if shows("cards") { Cards(session: session) }
        }
    }

    private var actions: [PlayAction] {
        let status = session.status
        var actions: [PlayAction] = []
        // In the village everything has its own door.
        guard !status.isAtSurface else { return [] }
        if !status.liftDestinations.isEmpty { actions.append(PlayAction(sign: "lift", title: "Lift", action: session.openLift)) }
        if status.canBlowWhistle { actions.append(PlayAction(sign: "whistle", title: "Whistle", action: session.blowWhistle)) }
        if status.canSendPack { actions.append(PlayAction(sign: "send", title: "Send pack", action: session.sendPack)) }
        if status.canClimbRope { actions.append(PlayAction(sign: "climb", title: status.hasFreeRopes ? "Rope home" : "Rope home (\(status.ropes))", action: session.climbRope)) }
        // Always offered, so there is a way home from any spot.
        actions.append(PlayAction(sign: "house", title: "Go home", action: session.askToGoHome))
        return actions
    }
}

/// A few words on a strip of paper, in the upper part of the picture.
private struct StoryWords: View {
    let card: StoryCard
    let play: CGSize

    var body: some View {
        VStack(spacing: 4) {
            Text(card.title).font(.carved(24))
            if !card.lines.isEmpty {
                // Names stay whole, and as many on one line as on the next.
                ViewThatFits(in: .horizontal) {
                    ForEach(1..<4) { names(in: $0).fixedSize() }
                    names(in: 3)
                }
                .font(.printed(16))
            }
        }
        .multilineTextAlignment(.center)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .padding(.horizontal, 26)
        .padding(.vertical, 14)
        .paperSheet()
        .frame(maxWidth: min(play.width - 40, 420))
        .padding(.top, max(16, play.height * 0.13))
        .frame(width: play.width)
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
    }

    private func names(in rows: Int) -> Text {
        let length = (card.lines.count + rows - 1) / rows
        let lines = stride(from: 0, to: card.lines.count, by: length).map { card.lines[$0..<min($0 + length, card.lines.count)].joined(separator: " · ") }
        return Text(lines.joined(separator: "\n"))
    }
}

/// What lies over a scene: the paper between two pictures, the words on the scroll, and a way on.
private struct StoryPage: View {
    let session: GameSession

    var body: some View {
        let play = session.layout.playArea
        ZStack(alignment: .topLeading) {
            ScreenArt.paper.opacity(min(Double(session.storyVeil), Overlay.cover)).allowsHitTesting(false)
            if let card = session.storyCard { StoryWords(card: card, play: play.size).opacity(Double(session.storyCardStrength)) }
            if let place = session.storyMessage {
                ViewThatFits(in: .vertical) {
                    words
                    ScrollView { words }
                }
                .frame(width: place.width, height: place.height)
                .offset(x: place.minX, y: place.minY)
                .transition(.opacity.animation(.easeIn(duration: 0.8)))
            }
        }
        .frame(width: play.width, height: play.height, alignment: .topLeading)
        .clipped()
        .offset(x: play.minX, y: play.minY)
        let area = session.layout.controlArea
        // Under the scroll, or beside it where the screen is too low for that.
        let isLow = session.layout.arrangement == .full && play.width > play.height
        ZStack(alignment: session.isStoryWaiting && !isLow ? .bottom : .bottomTrailing) {
            Color.clear.allowsHitTesting(false)
            if session.isStoryWaiting {
                Button("Go on", action: session.closeStory).buttonStyle(InkButtonStyle(kind: .gold, height: 54))
            } else if session.canSkipStory {
                Button("Skip", action: session.skipStory).buttonStyle(InkButtonStyle(kind: .paper, size: 15, height: 44)).opacity(0.8)
            }
        }
        .padding(16)
        .frame(width: area.width, height: area.height)
        .offset(x: area.minX, y: area.minY)
    }

    private var words: some View {
        Text(GameSession.message)
            .font(.printed(18))
            .foregroundStyle(ScreenArt.ink)
            .multilineTextAlignment(.center)
            .padding(8)
            .frame(maxWidth: .infinity)
    }
}

/// What the words of the villagers must not hide or be hidden by.
struct TakenKey: PreferenceKey {
    static var defaultValue: [Anchor<CGRect>] { [] }
    static func reduce(value: inout [Anchor<CGRect>], nextValue: () -> [Anchor<CGRect>]) { value += nextValue() }
}

extension View {
    func takesRoom() -> some View { anchorPreference(key: TakenKey.self, value: .bounds) { [$0] } }
}

/// "Obey!" from somewhere out of sight: small letters at the edge of the picture, on the side they come from.
private struct SmallVoice: View {
    let call: SmallCall
    let layout: ScreenLayout
    let status: Status
    @Environment(\.accessibilityReduceMotion) private var isStill
    @State private var isHeard = false

    var body: some View {
        let size = CGSize(width: 96, height: 44), area = layout.wordArea, room = area.insetBy(dx: size.width / 2 + 10, dy: size.height / 2 + 10)
        let edge = CGPoint(x: min(max(call.point.x, room.minX), room.maxX), y: min(max(call.point.y, room.minY), room.maxY))
        let place = layout.clearOfButtons(edge, size, hasTool: status.hasLine, hasCracker: status.crackers > 0)
        // It leans toward whoever is calling.
        let lean = call.point.x < area.midX ? -7.0 : 7.0
        Text("Obey!")
            .font(.carvedAlways(17 + 9 * call.nearness))
            .foregroundStyle(ScreenArt.paper)
            .shadow(color: ScreenArt.ink, radius: 0, x: 1.5, y: 1.5)
            .shadow(color: ScreenArt.ink.opacity(0.9), radius: 3)
            .rotationEffect(.degrees(lean))
            .scaleEffect(isHeard || isStill ? 1 : 0.4)
            .opacity(isHeard ? 0.7 + 0.3 * call.nearness : 0)
            .position(place)
            .allowsHitTesting(false)
            .accessibilityAddTraits(.updatesFrequently)
            .task(id: call.number) {
                isHeard = false
                withAnimation(.spring(duration: 0.35, bounce: 0.5)) { isHeard = true }
                AccessibilityNotification.Announcement(call.isFinn ? "Obey!" : "Obey! " + (call.point.x < area.midX ? "From the left" : "From the right")).post()
                try? await Task.sleep(for: .seconds(1.7))
                withAnimation(.easeOut(duration: 0.6)) { isHeard = false }
            }
    }
}

/// The words of a villager, or the note on a door.
private struct SpeechBubble: View {
    let speech: Speech
    let around: BubblePlacement.Surroundings

    var body: some View {
        Placed(around: around) {
            Text(speech.text)
                .font(.printed(16, .callout))
                .foregroundStyle(ScreenArt.ink)
                .multilineTextAlignment(speech.isNote ? .center : .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: speech.isNote ? .center : .leading)
                .paperCard()
            if !speech.isNote {
                // One for each side, and three of them out of sight.
                ForEach(Placed.sides, id: \.angle) { side in
                    Tail().fill(ScreenArt.paper).stroke(ScreenArt.ink, lineWidth: 1.5)
                        .frame(width: 16, height: 11)
                        .rotationEffect(side.angle)
                        .frame(width: 16, height: 16)
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .allowsHitTesting(false)
        .accessibilityAddTraits(.updatesFrequently)
    }

    private struct Placed: Layout {
        static let sides: [(side: BubblePlacement.Side, angle: Angle, out: CGVector)] = [
            (.above, .zero, CGVector(dx: 0, dy: 1)), (.left, .degrees(-90), CGVector(dx: 1, dy: 0)),
            (.right, .degrees(90), CGVector(dx: -1, dy: 0)), (.below, .degrees(180), CGVector(dx: 0, dy: -1)),
        ]
        let around: BubblePlacement.Surroundings

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { proposal.replacingUnspecifiedDimensions() }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            guard let words = subviews.first else { return }
            let place = BubblePlacement.find(around) { words.sizeThatFits(ProposedViewSize(width: $0, height: nil)).height }
            words.place(at: CGPoint(x: bounds.minX + place.rect.minX, y: bounds.minY + place.rect.minY), proposal: ProposedViewSize(place.rect.size))
            for (view, side) in zip(subviews.dropFirst(), Self.sides) {
                // Its open end covers the frame of the paper.
                let tail = side.side == place.side ? place.tail ?? .zero : CGPoint(x: -1000, y: -1000)
                view.place(at: CGPoint(x: bounds.minX + tail.x + side.out.dx * 3.5, y: bounds.minY + tail.y + side.out.dy * 3.5), anchor: .center, proposal: .unspecified)
            }
        }
    }

    private struct Tail: Shape {
        func path(in rect: CGRect) -> Path {
            Path { path in
                path.move(to: CGPoint(x: rect.minX, y: rect.minY))
                path.addLine(to: CGPoint(x: rect.midX - 2, y: rect.maxY))
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            }
        }
    }
}

private struct GoHome: View {
    let session: GameSession

    var body: some View {
        PaperCard(width: 360) {
            Text("Go straight home?").font(.carved(24, .title2)).accessibilityAddTraits(.isHeader)
            Text(session.game.progress.losesOre ? "Half of the ore in your pack settles back into the rock. You keep all of your gold." : "Everything in your pack comes home with you.")
                .font(.printed(16)).multilineTextAlignment(.center)
            Button("Go home", action: session.giveUp).buttonStyle(InkButtonStyle(kind: .red, height: 54, fills: true))
            Button("Keep digging", action: session.back)
                .buttonStyle(InkButtonStyle(kind: .paper, height: 54, fills: true))
        }
    }
}

private struct Message: View {
    let session: GameSession
    /// From the middle of the bowl to its rim at the end of the last scene, with a little air.
    private static let halfBowl: CGFloat = 134

    var body: some View {
        GeometryReader { space in
            // Clear of the mended bowl in the middle: under it, or beside it on a wide screen.
            let layout = session.layout, isWide = layout.arrangement == .full && layout.size.width > layout.size.height
            let beside = layout.controlArea.maxX - layout.playArea.midX - Self.halfBowl
            ViewThatFits(in: .vertical) {
                sheet
                ScrollView { sheet }.scrollIndicators(.hidden).focusScroller()
            }
            .frame(maxWidth: isWide ? min(max(beside - 12, 190), 300) : 420)
            .padding(isWide ? 6 : 12)
            .frame(width: space.size.width, height: space.size.height, alignment: isWide ? .trailing : .bottom)
        }
    }

    private var sheet: some View {
        VStack(spacing: 10) {
            Text("The shrine is mended").font(.carved(26, .title)).accessibilityAddTraits(.isHeader)
            Text(GameSession.message).font(.printed(18)).multilineTextAlignment(.center)
            Button("Continue", action: session.closeMessage).buttonStyle(InkButtonStyle(kind: .gold, height: 54, fills: true))
        }
        .multilineTextAlignment(.center)
        .padding(22)
        .paperSheet(mended: true)
    }
}

/// The miner in the lit cave of the title. She only breathes.
private struct TitleMiner: View {
    @Environment(\.accessibilityReduceMotion) private var isStill
    @State private var isBreathing = false

    var body: some View {
        ScreenArt.image("Title/miner").resizable().scaledToFit()
            .scaleEffect(y: isBreathing ? 1.012 : 1, anchor: .bottom)
            .onAppear {
                guard !isStill else { return }
                withAnimation(.easeInOut(duration: 1.7).repeatForever()) { isBreathing = true }
            }
    }
}
