import GameCore
import Story
import SwiftUI

/// The display and the menus over the world. Everything to read or press stays inside the control area, clear of the fold.
struct Overlay: View {
    @Bindable var session: GameSession

    /// Hides the world without covering it completely. The system stops taking pictures from a view that cannot be seen at all,
    /// and the game would stand still for a second, waiting to hand over the next one.
    static let cover = 0.99

    var body: some View {
        let layout = session.layout
        ZStack(alignment: .topLeading) {
            Color.clear
            if layout.arrangement != .full {
                waves(layout.controlHalf)
                if session.screen == .play { pocketMap }
            }
            if session.screen == .play {
                TouchArt(stick: session.touch.stick.map { .init(base: $0.base, knob: $0.knob) },
                         jumpCenter: layout.jumpCenter, isJumpHeld: session.touch.isJumpHeld,
                         hookCenter: session.status.hasLine ? layout.toolCenter : nil, isHookHeld: session.touch.isToolHeld)
            }
            if let speech = session.speech, session.screen == .play { SpeechBubble(speech: speech, point: session.speechPoint, area: layout.playArea) }
            if session.screen == .story { StoryPage(session: session) }
            backdrop
            inArea { page }
            if session.screen == .title || (session.screen == .settings && !session.isPausedInPlay) { title }
            if session.screen == .settings, !session.isPausedInPlay { inArea { settings } }
        }
        .frame(width: layout.size.width, height: layout.size.height)
        .animation(.easeOut(duration: 0.2), value: session.screen)
        .animation(.spring(duration: 0.35, bounce: 0.15), value: session.finds)
        .animation(.easeOut(duration: 0.2), value: session.toast)
        .animation(.easeOut(duration: 0.2), value: session.speech)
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
            PlayPage(session: session)
            if session.isAskingToGoHome { GoHome(session: session) }
        case .title, .riding: EmptyView()
        case .village:
            // Reading `status` keeps this page in step with the rules.
            let _ = session.status
            VillageMenu(state: VillageState(session.game.progress), tab: $session.villageTab, rest: session.rest, buy: session.buy,
                        mend: session.make, toggleCharm: session.toggle, readMessage: session.readMessage, showCredits: session.showCredits, close: session.close)
        case .lift:
            LiftMenu(here: session.liftStop, destinations: session.status.liftDestinations, ride: session.ride, close: session.close)
        case .pause:
            // With its type given, because the compiler gives up on a choice between nil and a method.
            let goHome: (() -> Void)? = session.status.isAtSurface ? nil : { session.askToGoHome() }
            PauseScreen(resume: session.close, openMap: { session.open(.map) }, openStamps: { session.open(.stamps) },
                        openSettings: { session.open(.settings) }, goHome: goHome)
        case .map: MapScreen(state: session.map, close: session.close)
        case .stamps:
            MenuFrame(title: "Stamps", close: session.close) { size in
                Page { StampPage(found: VillageState(session.game.progress).stamps, size: size) }
            }
        case .settings: if session.isPausedInPlay { settings }
        case .story: EmptyView()
        case .message: Message(session: session)
        }
    }

    private var settings: some View { SettingsScreen(settings: $session.settings, close: session.close) }

    private var title: some View {
        TitleScreen(layout: session.layout, hasGame: session.hasGame, start: session.start, openSettings: { session.open(.settings) }) {
            TitleMiner()
        }
        .overlay { if session.screen == .settings { Color.black.opacity(0.58) } }
        .accessibilityHidden(session.screen == .settings)
        .transition(.opacity.animation(.easeInOut(duration: 0.8)))
    }

    @ViewBuilder private var backdrop: some View {
        switch session.screen {
        case .village, .map, .stamps: waves(session.layout.controlHalf)
        case .pause, .settings, .lift: Color.black.opacity(0.58)
        case .riding: Color.black.opacity(Self.cover).transition(.opacity.animation(.easeInOut(duration: 0.4)))
        case .play where session.isAskingToGoHome: Color.black.opacity(0.58)
        default: EmptyView()
        }
    }

    private func waves(_ area: CGRect) -> some View {
        ScreenArt.texture("waves")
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

/// The display, the buttons under it, and what comes up for a moment.
private struct PlayPage: View {
    let session: GameSession

    var body: some View {
        VStack(spacing: 10) {
            PlayDisplay(state: PlayDisplayState(session.status), actions: actions, pause: session.pause)
            if let find = session.finds.first {
                FindCard(find, catsLeft: session.catsLeft, vibrates: session.settings.vibration).id(find)
            }
            if let toast = session.toast { Toast(text: toast) }
        }
    }

    private var actions: [PlayAction] {
        let status = session.status
        var actions: [PlayAction] = []
        if status.isAtSurface { actions.append(PlayAction(sign: "village", title: "Village", action: session.openVillage)) }
        if !status.liftDestinations.isEmpty { actions.append(PlayAction(sign: "lift", title: "Lift", action: session.openLift)) }
        if status.canSendPack { actions.append(PlayAction(sign: "send", title: "Send pack", action: session.sendPack)) }
        if status.canVisitFootBath { actions.append(PlayAction(sign: "paw", title: "Foot bath", action: session.visitFootBath)) }
        // Always offered below ground, so there is a way home from any spot.
        if !status.isAtSurface { actions.append(PlayAction(sign: "house", title: "Go home", action: session.askToGoHome)) }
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
            // Names stay whole, and as many on one line as on the next.
            ViewThatFits(in: .horizontal) {
                ForEach(1..<4) { names(in: $0).fixedSize() }
                names(in: 3)
            }
            .font(.printed(16))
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

/// The words of a villager over their head, or the note on a door.
private struct SpeechBubble: View {
    let speech: Speech
    let point: CGPoint
    let area: CGRect

    var body: some View {
        let width: CGFloat = min(280, area.width - 24)
        let x = min(max(point.x, area.minX + 12 + width / 2), area.maxX - 12 - width / 2)
        Text(speech.text)
            .font(.printed(16, .callout))
            .foregroundStyle(ScreenArt.ink)
            .multilineTextAlignment(speech.isNote ? .center : .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .paperSheet()
            .overlay(alignment: .bottom) {
                if !speech.isNote {
                    Tail().fill(ScreenArt.paper).stroke(ScreenArt.ink, lineWidth: 1.5)
                        .frame(width: 16, height: 11)
                        .offset(x: min(max(point.x - x, -width / 2 + 24), width / 2 - 24), y: 9)
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .frame(width: width, height: 240, alignment: .bottom)
            .position(x: x, y: point.y - 120 - 14)
            .allowsHitTesting(false)
            .transition(.opacity)
            .accessibilityAddTraits(.updatesFrequently)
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
            Text("Half of the ore in your pack settles back into the rock. You keep all of your gold.")
                .font(.printed(16)).multilineTextAlignment(.center)
            Button("Go home", action: session.giveUp).buttonStyle(InkButtonStyle(kind: .red, height: 54, fills: true))
            Button("Keep digging") { session.isAskingToGoHome = false }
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
                ScrollView { sheet }.scrollIndicators(.hidden)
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
