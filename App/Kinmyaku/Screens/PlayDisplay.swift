import GameCore
import SwiftUI

/// Hearts, lamp and pack, as shown while playing.
struct PlayDisplayState: Equatable {
    var health = 3
    var maxHealth = 3
    /// 0 to 1.
    var lamp = 1.0
    var packCount = 0
    /// The pieces that take up room, or nil when all of them do.
    var packLoad: Int?
    var packCapacity = 12
    /// Coins that the pack would sell for, or nil to leave it out.
    var packWorth: Int?
    var packGold = 0
    /// Only at home, where they can be spent. What is in the pack counts below ground.
    var isAtHome = false
    var coins = 0
    var gold = 0
    /// Bubbles of air left, or nil out of the water.
    var bubbles: Int?
    var mostBubbles = 8
}

/// One of the buttons under the display, such as Go home.
struct PlayAction: Identifiable {
    let sign: String
    let title: String
    let action: () -> Void
    var id: String { title }
}

struct PlayDisplay: View {
    let state: PlayDisplayState
    let actions: [PlayAction]
    let pause: () -> Void
    /// Opens the pack page.
    var openPack: () -> Void = {}

    var body: some View {
        VStack(spacing: 10) {
            ViewThatFits(in: .horizontal) {
                // The buttons go between the others where there is room for them.
                HStack(alignment: .top, spacing: 8) {
                    health
                    Spacer(minLength: 0)
                    buttons
                    Spacer(minLength: 0)
                    stores
                    pauseButton
                }
                VStack(spacing: 10) { plates; ViewThatFits(in: .horizontal) { buttons; pairs } }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private var plates: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 8) {
                health
                Spacer(minLength: 0)
                stores
                pauseButton
            }
            VStack(alignment: .trailing, spacing: 6) {
                HStack(alignment: .top, spacing: 8) { health; Spacer(minLength: 0); pauseButton }
                stores
            }
        }
    }

    private var buttons: some View { row(actions) }

    /// Two in a row, where there is no room for all of them.
    private var pairs: some View {
        VStack(spacing: 8) {
            ForEach(Array(stride(from: 0, to: actions.count, by: 2)), id: \.self) { row(Array(actions[$0..<min($0 + 2, actions.count)])) }
        }
    }

    private func row(_ actions: [PlayAction]) -> some View {
        HStack(spacing: 8) {
            ForEach(actions) { item in
                Button(action: item.action) {
                    HStack(spacing: 7) {
                        Sign(item.sign, size: 20)
                        Text(item.title).font(.carved(15, .callout)).lineLimit(1).fixedSize()
                    }
                    .padding(.horizontal, 13)
                    .frame(minHeight: 44)
                    .plaque()
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .takesRoom()
            }
        }
    }

    private var pauseButton: some View { RoundButton(sign: "pause", title: "Pause", action: pause).takesRoom() }

    private var health: some View {
        VStack(alignment: .leading, spacing: 4) {
            VStack(alignment: .leading, spacing: 1) {
                ForEach(heartRows, id: \.lowerBound) { row in
                    HStack(spacing: 1) {
                        ForEach(row, id: \.self) { index in
                            Drawing(index < state.health ? "Icons/heart" : "Icons/heart_empty", 21)
                        }
                    }
                }
            }
            .modifier(LastHeartBeat(isBeating: state.health == 1))
            .accessibilityElement()
            .accessibilityLabel("Health \(state.health) of \(state.maxHealth)")
            HStack(spacing: 5) {
                Drawing("Icons/lamp", 20)
                LampGauge(share: state.lamp)
            }
            if let bubbles = state.bubbles {
                HStack(spacing: 3) {
                    ForEach(0..<state.mostBubbles, id: \.self) { index in
                        let isLeft = index < bubbles
                        Circle()
                            .fill(isLeft ? airColor(bubbles) : .clear)
                            .stroke(airColor(bubbles), lineWidth: 1.6)
                            .frame(width: 13, height: 13)
                            .scaleEffect(isLeft ? 1 : 0.8)
                    }
                }
                .padding(.leading, 2)
                .accessibilityElement()
                .accessibilityLabel("Air \(bubbles) of \(state.mostBubbles)")
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: state.bubbles)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .plaque()
        .takesRoom()
        .allowsHitTesting(false)
    }

    /// In two rows when there are too many for one.
    private var heartRows: [Range<Int>] {
        let count = max(state.maxHealth, 1), length = count > 8 ? (count + 1) / 2 : count
        return stride(from: 0, to: count, by: length).map { $0..<min($0 + length, count) }
    }

    private func airColor(_ bubbles: Int) -> Color {
        bubbles <= 2 ? Color(red: 0.94, green: 0.57, blue: 0.24) : Color(red: 0.64, green: 0.81, blue: 0.80)
    }

    @ViewBuilder private var stores: some View {
        if state.isAtHome, state.packCount == 0 {
            HStack(spacing: 10) {
                Amount.coins(state.coins, size: 19)
                Amount.gold(state.gold)
            }
            .font(.printed(16, .callout))
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .plaque()
            .takesRoom()
            .allowsHitTesting(false)
        } else {
            PackMeter(count: state.packLoad ?? state.packCount, capacity: state.packCapacity, worth: state.packWorth, gold: state.packGold, open: openPack)
                .takesRoom()
        }
    }
}

/// The oil left in the lamp. It pulses slowly below a fifth.
private struct LampGauge: View {
    let share: Double
    @Environment(\.accessibilityReduceMotion) private var isStill

    var body: some View {
        let isLow = share < 0.2
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !isLow || isStill)) { time in
            let pulse = isLow && !isStill ? 0.75 + 0.25 * cos(time.date.timeIntervalSinceReferenceDate * 4) : 1
            Capsule().fill(ScreenArt.deepInk)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(LinearGradient(colors: isLow ? [Color(red: 0.94, green: 0.57, blue: 0.24), Color(red: 0.72, green: 0.28, blue: 0.18)]
                                                 : [Color(red: 0.97, green: 0.87, blue: 0.61), Color(red: 0.89, green: 0.64, blue: 0.30)],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: 112 * min(max(share, 0), 1))
                        .opacity(pulse)
                }
                .clipShape(.capsule)
                .overlay { Capsule().stroke(ScreenArt.paper.opacity(0.8), lineWidth: 1.2) }
        }
        .frame(width: 112, height: 10)
        .accessibilityElement()
        .accessibilityLabel("Lamp \(Int((share * 100).rounded(.up))) percent")
    }
}

/// The last heart beats, twice in quick succession and then a rest.
private struct LastHeartBeat: ViewModifier {
    let isBeating: Bool
    @Environment(\.accessibilityReduceMotion) private var isStill

    func body(content: Content) -> some View {
        TimelineView(.animation(minimumInterval: 1 / 60, paused: !isBeating || isStill)) { time in
            let phase = time.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.2)
            let beat = exp(-pow((phase - 0.10) / 0.05, 2)) + 0.6 * exp(-pow((phase - 0.32) / 0.05, 2))
            content.scaleEffect(isBeating && !isStill ? 1 + 0.12 * beat : 1, anchor: UnitPoint(x: 0.1, y: 0.5))
        }
    }
}

/// The stick, jump and the hook of the grapple line. Drawn only: the game view reads the touches itself. With a controller or a keyboard they are not there.
struct TouchArt: View {
    struct Stick: Equatable {
        var base: CGPoint
        var knob: CGPoint
    }

    /// Nil draws no stick.
    let stick: Stick?
    let jumpCenter: CGPoint
    let isJumpHeld: Bool
    /// Nil until the line is found.
    let hookCenter: CGPoint?
    let isHookHeld: Bool
    let pickaxeCenter: CGPoint
    /// Which of her pickaxes is drawn on it.
    let pickaxeLevel: Int
    let isPickaxeHeld: Bool
    /// Nil while she carries no crackers.
    var crackerCenter: CGPoint?
    var crackers = 0
    var isCrackerHeld = false
    @Environment(\.buttonSigns) private var signs

    var body: some View {
        ZStack {
            if let stick {
                Drawing("stick_base", 120).position(stick.base)
                Drawing("stick_knob", 56).position(stick.knob)
            }
            button("jump", 88, isJumpHeld).position(jumpCenter)
            PickaxePlate(level: pickaxeLevel, size: 64, isHeld: isPickaxeHeld)
                .scaleEffect(isPickaxeHeld ? 0.94 : 1)
                .animation(.easeOut(duration: 0.07), value: isPickaxeHeld)
                .position(pickaxeCenter)
            if let hookCenter { button("grapple", 64, isHookHeld).position(hookCenter) }
        }
        .opacity(signs == nil ? 0.92 : 0)
        .animation(.easeInOut(duration: 0.3), value: signs == nil)
        .overlay {
            // Stays for a controller too, because it tells how many are left.
            if let crackerCenter {
                button("light", 64, isCrackerHeld)
                    .overlay(alignment: .bottomTrailing) {
                        Text("\(crackers)").font(.carved(15)).foregroundStyle(ScreenArt.ink)
                            .frame(width: 23, height: 23)
                            .background(ScreenArt.paper, in: .circle)
                            .overlay { Circle().stroke(ScreenArt.ink, lineWidth: 1.5) }
                    }
                    .pressed(by: signs?.cracker, at: .topLeading, size: 30, over: CGSize(width: -8, height: -8))
                    .opacity(0.92)
                    .position(crackerCenter)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func button(_ name: String, _ size: CGFloat, _ isHeld: Bool) -> some View {
        Drawing(isHeld ? name + "_held" : name, size)
            .scaleEffect(isHeld ? 0.94 : 1)
            .animation(.easeOut(duration: 0.07), value: isHeld)
    }
}

extension PlayDisplayState {
    init(_ status: Status) {
        packWorth = status.packWorth
        packGold = status.pack[.gold, default: 0]
        isAtHome = status.isAtSurface
        health = status.health
        maxHealth = status.maxHealth
        lamp = Double(status.lampPercent) / 100
        packCount = status.packCount
        packLoad = status.packLoad
        packCapacity = status.packCapacity
        coins = status.coins
        gold = status.gold
        bubbles = status.bubbles
        mostBubbles = Status.mostBubbles
    }
}
