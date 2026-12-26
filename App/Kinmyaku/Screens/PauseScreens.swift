import GameCore
import SwiftUI

/// A sheet of paper in the middle of the screen. It scrolls when large text or a low screen leaves too little room.
struct PaperCard<Content: View>: View {
    let width: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .vertical) {
            sheet
            ScrollView { sheet }.scrollIndicators(.hidden).focusScroller()
        }
        .frame(maxWidth: width)
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var sheet: some View {
        VStack(spacing: 10) { content }
            .padding(.horizontal, 24)
            .padding(.vertical, 22)
            .paperSheet()
    }
}

struct PauseScreen: View {
    /// How many houses are mended.
    var mended = 0
    let resume: () -> Void
    let openMap: () -> Void
    let openStamps: () -> Void
    let openAchievements: () -> Void
    let openSettings: () -> Void
    let openHowToPlay: () -> Void
    let openAssist: () -> Void
    /// Nil at the surface, where there is nowhere to go home from.
    var goHome: (() -> Void)?
    /// Nil until the story is over.
    var readMessage: (() -> Void)?
    var showCredits: (() -> Void)?
    /// Only in the versions for trying things out.
    var openSlots: (() -> Void)?
    var openGoTo: (() -> Void)?
    /// The ways home that also have buttons in play, for hands that hold a controller.
    var climbRope: (() -> Void)?
    var sendPack: (() -> Void)?
    var blowWhistle: (() -> Void)?

    var body: some View {
        GeometryReader { space in
            let isLow = space.size.height < 560 && space.size.width > 420, isLarge = min(space.size.width, space.size.height) >= 700
            PaperCard(width: isLow ? 560 : isLarge ? 440 : 360) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Paused").font(.carved(28, .title)).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    Text("\(mended) of \(Repair.allCases.count) mended").font(.printed(16, .callout))
                }
                if !isLow { GoldLine(share: Double(mended) / Double(Repair.allCases.count)) }
                choice("play", "Keep digging", .red, resume)
                grid(isLow || isLarge ? 3 : 2) {
                    tile("map", "Map", isLow, openMap)
                    tile("stamp", "Stamp book", isLow, openStamps)
                    tile("medal", "Achievements", isLow, openAchievements)
                    tile("settings", "Settings", isLow, openSettings)
                    tile("help", "How to play", isLow, openHowToPlay)
                    tile("heart", "Assist", isLow, openAssist)
                }
                let rest = others
                if rest.count == 1, let only = rest.first {
                    choice(only.sign, only.title, only.kind, only.action)
                } else if !rest.isEmpty {
                    grid(isLow && rest.count > 2 ? 3 : 2) { ForEach(rest) { choice($0.sign, $0.title, $0.kind, $0.action) } }
                }
            }
        }
    }

    private struct Other: Identifiable {
        let sign: String, title: String, kind: InkButtonStyle.Kind, action: () -> Void
        var id: String { title }
    }

    /// What is only there some of the time.
    private var others: [Other] {
        let all: [(String, String, InkButtonStyle.Kind, (() -> Void)?)] = [
            ("house", "Rope home", .paper, climbRope), ("whistle", "Whistle", .paper, blowWhistle), ("send", "Send pack", .paper, sendPack), ("house", "Go home", .paper, goHome),
            ("stamp", "Message", .gold, readMessage), ("play", "Credits", .gold, showCredits),
            ("back", "Saved games", .paper, openSlots), ("map", "Test: go to", .paper, openGoTo)
        ]
        return all.compactMap { sign, title, kind, action in action.map { Other(sign: sign, title: title, kind: kind, action: $0) } }
    }

    private func grid(_ count: Int, @ViewBuilder _ content: () -> some View) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 9), count: count), spacing: 9, content: content)
    }

    private func choice(_ sign: String, _ title: String, _ kind: InkButtonStyle.Kind, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 9) { Sign(sign, size: 22); Text(title) }
        }
        .buttonStyle(InkButtonStyle(kind: kind, size: 18, height: 54, fills: true))
    }

    /// A page to open, with its sign above its name.
    private func tile(_ sign: String, _ title: String, _ isLow: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) { Sign(sign, size: isLow ? 24 : 32); Text(title) }
        }
        .buttonStyle(InkButtonStyle(kind: .blue, size: 16, height: isLow ? 64 : 84, fills: true))
    }
}

struct ScreenSettings: Equatable, Codable, Sendable {
    /// Both run from 0 to 1.
    var music = 0.7
    var sounds = 0.9
    var vibration = true
    var jumpOnLeft = false
    var turn = ScreenTurn.automatic
    var graphics = GraphicsChoice.automatic

    init() {}

    /// Settings from an older version lack the newer ones, and must not be lost for that.
    init(from decoder: any Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        music = try saved.decodeIfPresent(Double.self, forKey: .music) ?? music
        sounds = try saved.decodeIfPresent(Double.self, forKey: .sounds) ?? sounds
        vibration = try saved.decodeIfPresent(Bool.self, forKey: .vibration) ?? vibration
        jumpOnLeft = try saved.decodeIfPresent(Bool.self, forKey: .jumpOnLeft) ?? jumpOnLeft
        turn = (try? saved.decodeIfPresent(ScreenTurn.self, forKey: .turn)) ?? turn
        graphics = (try? saved.decodeIfPresent(GraphicsChoice.self, forKey: .graphics)) ?? graphics
    }
}

/// How much the graphics chip is given to do.
enum GraphicsChoice: String, Codable, CaseIterable, Sendable {
    case automatic, low, medium, high

    /// Nil leaves it to the device.
    var level: GraphicsLevel? {
        switch self {
        case .automatic: nil
        case .low: .low
        case .medium: .medium
        case .high: .high
        }
    }

    var use: String {
        switch self {
        case .automatic: "Chosen for this device, and lower when it gets hot"
        case .low: "Softer picture, coolest and longest on a battery"
        case .medium: "Sharp picture, with a few effects left out"
        case .high: "Everything, as sharp as the screen can show"
        }
    }
}

struct SettingsScreen: View {
    @Binding var settings: ScreenSettings
    /// Starts the short prompts again.
    var showTips: () -> Void = {}
    let close: () -> Void
    @State private var hasShownTips = false

    var body: some View {
        GeometryReader { space in card(isLow: space.size.height < 470, isWide: space.size.width >= 780) }
    }

    /// Two beside each other on a low screen, so that nothing has to be scrolled to.
    private func card(isLow: Bool, isWide: Bool) -> some View {
        let pair = isLow ? AnyLayout(HStackLayout(spacing: 26)) : AnyLayout(VStackLayout(spacing: 10))
        let choices = isLow && isWide ? AnyLayout(HStackLayout(alignment: .top, spacing: 26)) : AnyLayout(VStackLayout(spacing: 10))
        return PaperCard(width: isLow ? isWide ? 780 : 660 : 400) {
            HStack {
                Text("Settings").font(.carved(26, .title)).accessibilityAddTraits(.isHeader)
                Spacer()
                RoundButton(sign: "close", title: "Close", kind: .red, action: close)
            }
            pair {
                InkSlider(sign: "music", title: "Music", value: $settings.music)
                InkSlider(sign: "sound", title: "Sounds", value: $settings.sounds)
            }
            RowLine()
            pair {
                row("touch", "Vibration", $settings.vibration)
                row("back", "Jump on the left", $settings.jumpOnLeft)
            }
            Button { showTips(); hasShownTips = true } label: {
                HStack(spacing: 9) {
                    Sign(hasShownTips ? "tick" : "help", size: 20)
                    Text(hasShownTips ? "The tips will come again" : "Show the tips again")
                }
            }
            .buttonStyle(InkButtonStyle(kind: .paper, size: 15, height: 46, fills: true))
            .disabled(hasShownTips)
            RowLine()
            choices {
                choice("Graphics", settings.graphics.use, $settings.graphics)
                // An iPad or a Mac may give the game a window of any shape, and then nothing here could turn it.
                if UIDevice.current.userInterfaceIdiom == .phone { choice("Screen", nil, $settings.turn) }
            }
        }
    }

    private func choice<Value: CaseIterable & Hashable & RawRepresentable>(_ title: String, _ use: String?, _ value: Binding<Value>) -> some View
    where Value.RawValue == String, Value.AllCases: RandomAccessCollection {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.carved(17))
            HStack(spacing: 6) {
                ForEach(Value.allCases, id: \.self) { item in
                    Button(item.rawValue == "automatic" ? "Auto" : item.rawValue.capitalized) { value.wrappedValue = item }
                        .buttonStyle(InkButtonStyle(kind: value.wrappedValue == item ? .blue : .paper, size: 14, height: 46, fills: true))
                        .accessibilityLabel("\(title), \(item.rawValue)")
                        .accessibilityAddTraits(value.wrappedValue == item ? .isSelected : [])
                }
            }
            if let use { Text(use).font(.printed(14, .subheadline)).fixedSize(horizontal: false, vertical: true) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func row(_ sign: String, _ title: String, _ isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Sign(sign, size: 26)
            Text(title).font(.carved(17)).frame(maxWidth: .infinity, alignment: .leading)
            Button { isOn.wrappedValue.toggle() } label: { Text(isOn.wrappedValue ? "On" : "Off").frame(minWidth: 44) }
                .buttonStyle(InkButtonStyle(kind: isOn.wrappedValue ? .blue : .paper, height: 46))
        }
        // The whole row can be tapped, not only its plate.
        .contentShape(.rect)
        .onTapGesture { isOn.wrappedValue.toggle() }
        .accessibilityElement(children: .ignore)
        .accessibilityRepresentation { Toggle(title, isOn: isOn) }
    }
}

/// A slider with the same knob as the stick.
private struct InkSlider: View {
    let sign: String
    let title: String
    @Binding var value: Double

    var body: some View {
        HStack(spacing: 12) {
            Sign(sign, size: 26)
            Text(title).font(.carved(17)).frame(minWidth: 74, alignment: .leading)
            GeometryReader { space in
                let travel = max(space.size.width - 36, 1)
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(red: 0.86, green: 0.78, blue: 0.58)).frame(height: 8)
                    Capsule().fill(ScreenArt.indigo).frame(width: 18 + travel * value, height: 8)
                    Capsule().stroke(ScreenArt.ink, lineWidth: 1.5).frame(height: 8)
                    Drawing("stick_knob", 36).offset(x: travel * value)
                }
                .frame(maxHeight: .infinity)
                .contentShape(.rect)
                .gesture(DragGesture(minimumDistance: 0).onChanged { touch in
                    value = min(max((touch.location.x - 18) / travel, 0), 1)
                })
            }
            .frame(height: 46)
        }
        .focusTarget(adjust: { value = min(max(value + $0, 0), 1) }) {}
        .accessibilityElement(children: .ignore)
        .accessibilityRepresentation { Slider(value: $value, in: 0...1) { Text(title) } }
    }
}

/// Every place where the lift stops, from the top down, so that it is clear how far the mountain goes. A stop opens once she has been there on foot.
/// The one where she stands is red.
struct LiftMenu: View {
    let here: LiftStop?
    let destinations: [LiftStop]
    let ride: (LiftStop) -> Void
    let close: () -> Void

    var body: some View {
        GeometryReader { space in
            // On a low, wide screen four stand beside each other, so that nothing has to be scrolled to.
            let isLow = space.size.height < 470 && space.size.width >= 700
            let stops = LiftStop.allCases.sorted { $0.row < $1.row }
            MenuFrame(title: "Lift", close: close) { _ in
                Page {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: isLow ? 4 : 2), spacing: 7) {
                        ForEach(isLow ? stops : Array(stops.dropLast()), id: \.self) { stop($0) }
                    }
                    if !isLow, let last = stops.last { stop(last).padding(.top, 7) }
                }
            }
            .frame(maxWidth: isLow ? 880 : 520, maxHeight: isLow ? 310 : 510)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func stop(_ stop: LiftStop) -> some View {
        let isHere = stop == here, isOpen = destinations.contains(stop)
        return Button { ride(stop) } label: {
            HStack(spacing: 8) {
                Sign(isHere ? "here" : stop == .village ? "village" : isOpen ? "lift" : "lock", size: 20)
                VStack(alignment: .leading, spacing: 0) {
                    Text(stop.isHalfway ? "Halfway" : stop.title)
                    Text(stop == .village ? "Home" : "\(stop.row) m").font(.printed(14, .subheadline)).opacity(0.9)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(InkButtonStyle(kind: isHere ? .red : .blue, size: 16, height: 54, fills: true))
        .disabled(!isOpen && !isHere)
        .allowsHitTesting(!isHere)
        .accessibilityLabel("\(stop.isHalfway ? "Halfway through " : "")\(stop.title)\(stop == .village ? "" : ", \(stop.row) metres down")")
        .accessibilityHint(isHere ? "You are here" : isOpen ? "" : "Not reached yet")
    }
}
