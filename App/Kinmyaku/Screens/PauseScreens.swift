import GameCore
import SwiftUI

/// A sheet of paper in the middle of the screen. It scrolls when large text or a low screen leaves too little room.
struct PaperCard<Content: View>: View {
    let width: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .vertical) {
            sheet
            ScrollView { sheet }.scrollIndicators(.hidden)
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
    let resume: () -> Void
    let openMap: () -> Void
    let openStamps: () -> Void
    let openAchievements: () -> Void
    let openSettings: () -> Void
    let openHowToPlay: () -> Void
    /// Nil at the surface, where there is nowhere to go home from.
    var goHome: (() -> Void)?
    /// Only in the versions for trying things out.
    var openSlots: (() -> Void)?

    var body: some View {
        GeometryReader { space in
            let isLow = space.size.height < 560 && space.size.width > 420
            PaperCard(width: isLow ? 540 : 360) {
                Text("Paused").font(.carved(28, .title)).accessibilityAddTraits(.isHeader)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 9), count: isLow ? 2 : 1), spacing: 9) {
                    choice("play", "Keep digging", .red, resume)
                    choice("map", "Map", .blue, openMap)
                    choice("stamp", "Stamp book", .blue, openStamps)
                    choice("medal", "Achievements", .blue, openAchievements)
                    choice("settings", "Settings", .blue, openSettings)
                    choice("help", "How to play", .blue, openHowToPlay)
                    if let goHome { choice("house", "Go home", .paper, goHome) }
                    if let openSlots { choice("back", "Saved games", .paper, openSlots) }
                }
            }
        }
    }

    private func choice(_ sign: String, _ title: String, _ kind: InkButtonStyle.Kind, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 9) { Sign(sign, size: 22); Text(title) }
        }
        .buttonStyle(InkButtonStyle(kind: kind, size: 18, height: 54, fills: true))
    }
}

struct ScreenSettings: Equatable, Codable, Sendable {
    /// Both run from 0 to 1.
    var music = 0.7
    var sounds = 0.9
    var vibration = true
    var jumpOnLeft = false
    var turn = ScreenTurn.automatic

    init() {}

    /// Settings from an older version lack the newer ones, and must not be lost for that.
    init(from decoder: any Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        music = try saved.decodeIfPresent(Double.self, forKey: .music) ?? music
        sounds = try saved.decodeIfPresent(Double.self, forKey: .sounds) ?? sounds
        vibration = try saved.decodeIfPresent(Bool.self, forKey: .vibration) ?? vibration
        jumpOnLeft = try saved.decodeIfPresent(Bool.self, forKey: .jumpOnLeft) ?? jumpOnLeft
        turn = (try? saved.decodeIfPresent(ScreenTurn.self, forKey: .turn)) ?? turn
    }
}

struct SettingsScreen: View {
    @Binding var settings: ScreenSettings
    let close: () -> Void

    var body: some View {
        GeometryReader { space in card(isLow: space.size.height < 470) }
    }

    /// Two beside each other on a low screen, so that nothing has to be scrolled to.
    private func card(isLow: Bool) -> some View {
        let pair = isLow ? AnyLayout(HStackLayout(spacing: 26)) : AnyLayout(VStackLayout(spacing: 10))
        return PaperCard(width: isLow ? 660 : 400) {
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
            RowLine()
            Text("Screen").font(.carved(17)).frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 8) {
                ForEach(ScreenTurn.allCases, id: \.self) { turn in
                    Button(turn.rawValue.capitalized) { settings.turn = turn }
                        .buttonStyle(InkButtonStyle(kind: settings.turn == turn ? .blue : .paper, size: 14, height: 46, fills: true))
                        .accessibilityAddTraits(settings.turn == turn ? .isSelected : [])
                }
            }
        }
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
        .accessibilityElement(children: .ignore)
        .accessibilityRepresentation { Slider(value: $value, in: 0...1) { Text(title) } }
    }
}

/// The places the lift can go. The stop the player stands at is red and cannot be pressed.
struct LiftMenu: View {
    let here: LiftStop?
    let destinations: [LiftStop]
    let ride: (LiftStop) -> Void
    let close: () -> Void

    var body: some View {
        let stops = LiftStop.allCases.filter { $0 == here || destinations.contains($0) }.sorted { $0.row < $1.row }
        MenuFrame(title: "Lift", close: close) { _ in
            Page {
                VStack(spacing: 8) {
                    ForEach(stops, id: \.self) { stop in
                        Button { if stop != here { ride(stop) } } label: {
                            HStack(spacing: 12) {
                                Sign(stop == here ? "here" : stop == .village ? "village" : "lift", size: 24)
                                Text(stop.title).frame(maxWidth: .infinity, alignment: .leading)
                                if stop != .village {
                                    Text("\(stop.row) m").font(.printed(15, .subheadline))
                                }
                            }
                        }
                        .buttonStyle(InkButtonStyle(kind: stop == here ? .red : .blue, size: 19, height: 62, fills: true))
                        .allowsHitTesting(stop != here)
                        .accessibilityHint(stop == here ? "You are here" : "")
                    }
                }
            }
        }
        // As tall as its stops, so that all of them are seen at once where the screen allows it.
        .frame(maxWidth: 432, maxHeight: 122 + 70 * CGFloat(stops.count))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
