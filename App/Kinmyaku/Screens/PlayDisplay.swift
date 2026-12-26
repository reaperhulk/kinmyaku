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

    // While she digs something changes many times a second. Each plate is worked out again only when what it shows is new,
    // and none of them is laid out more than once.
    var body: some View {
        PlayArrangement {
            HealthPlate(health: state.health, maxHealth: state.maxHealth, lamp: state.lamp, bubbles: state.bubbles, mostBubbles: state.mostBubbles)
                .equatable()
                .takesRoom()
                .layoutValue(key: PlayPart.self, value: .health)
            StorePlate(state: state.stores, open: openPack)
                .equatable()
                .takesRoom()
                .layoutValue(key: PlayPart.self, value: .stores)
            PausePlate(pause: pause)
                .equatable()
                .takesRoom()
                .layoutValue(key: PlayPart.self, value: .pause)
            ForEach(actions) { ActionPlate(item: $0).equatable().takesRoom() }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

private extension PlayDisplayState {
    var stores: StorePlate.State {
        isAtHome && packCount == 0 ? .init(coins: coins, gold: gold) : .init(count: packLoad ?? packCount, capacity: packCapacity, worth: packWorth, gold: isAtHome ? gold + packGold : packGold, isAtHome: isAtHome)
    }
}

/// Which part of the display a view is. All others are buttons.
private struct PlayPart: LayoutValueKey {
    enum Part { case health, stores, pause, button }
    static let defaultValue = Part.button
}

/// Hearts on the left, the pack and pause on the right, and the buttons between them where there is room, or else below.
struct PlayArrangement: Layout {
    private static let gap: CGFloat = 8, rowGap: CGFloat = 10, storeGap: CGFloat = 6

    struct Sizes: Equatable {
        var health = CGSize.zero, stores = CGSize.zero, pause = CGSize.zero, buttons: [CGSize] = []
    }

    /// Where everything goes, in the order of `Sizes`, from the top left corner.
    static func places(_ sizes: Sizes, width: CGFloat) -> (health: CGPoint, stores: CGPoint, pause: CGPoint, buttons: [CGPoint], height: CGFloat) {
        let health = sizes.health, stores = sizes.stores, pause = sizes.pause
        let atSides = health.width + gap + stores.width + gap + pause.width, row = length(sizes.buttons)
        let pausePlace = CGPoint(x: width - pause.width, y: 0)
        if atSides + (sizes.buttons.isEmpty ? 0 : row + 2 * gap) <= width {
            let storesPlace = CGPoint(x: pausePlace.x - gap - stores.width, y: 0)
            let start = (health.width + storesPlace.x - row) / 2
            return (.zero, storesPlace, pausePlace, line(sizes.buttons, from: CGPoint(x: start, y: 0)),
                    ([health, stores, pause] + sizes.buttons).map(\.height).max() ?? 0)
        }
        let isWide = atSides <= width, top = max(health.height, pause.height)
        let storesPlace = isWide ? CGPoint(x: pausePlace.x - gap - stores.width, y: 0) : CGPoint(x: width - stores.width, y: top + storeGap)
        var bottom = max(top, storesPlace.y + stores.height), places: [CGPoint] = []
        // Two in a row, where there is no room for all of them, or one where even two are too wide.
        var first = 0
        while first < sizes.buttons.count {
            var part = Array(sizes.buttons[first...])
            if row > width { part = Array(part.prefix(length(Array(part.prefix(2))) <= width ? 2 : 1)) }
            let y = bottom + (first == 0 ? rowGap : gap)
            first += part.count
            places += line(part, from: CGPoint(x: (width - length(part)) / 2, y: y))
            bottom = y + (part.map(\.height).max() ?? 0)
        }
        return (.zero, storesPlace, pausePlace, places, bottom)
    }

    private static func length(_ sizes: [CGSize]) -> CGFloat { sizes.reduce(0) { $0 + $1.width } + gap * CGFloat(max(sizes.count - 1, 0)) }

    private static func line(_ sizes: [CGSize], from start: CGPoint) -> [CGPoint] {
        var x = start.x
        return sizes.map { size in defer { x += size.width + gap }; return CGPoint(x: x, y: start.y) }
    }

    private func sizes(_ views: Subviews) -> Sizes {
        var sizes = Sizes()
        for view in views {
            let size = view.sizeThatFits(.unspecified)
            switch view[PlayPart.self] {
            case .health: sizes.health = size
            case .stores: sizes.stores = size
            case .pause: sizes.pause = size
            case .button: sizes.buttons.append(size)
            }
        }
        return sizes
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions(by: CGSize(width: 400, height: 0)).width
        return CGSize(width: width, height: Self.places(sizes(subviews), width: width).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let places = Self.places(sizes(subviews), width: bounds.width)
        var button = 0
        for view in subviews {
            let place = switch view[PlayPart.self] {
            case .health: places.health
            case .stores: places.stores
            case .pause: places.pause
            case .button: places.buttons[button]
            }
            if view[PlayPart.self] == .button { button += 1 }
            view.place(at: CGPoint(x: bounds.minX + place.x, y: bounds.minY + place.y), proposal: .unspecified)
        }
    }
}

// What a button does never changes while its title stays, so the titles are enough to tell two of them apart.

private struct ActionPlate: View, @MainActor Equatable {
    let item: PlayAction
    static func == (one: Self, other: Self) -> Bool { one.item.sign == other.item.sign && one.item.title == other.item.title }

    var body: some View {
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
    }
}

private struct PausePlate: View, @MainActor Equatable {
    let pause: () -> Void
    static func == (one: Self, other: Self) -> Bool { true }
    var body: some View { RoundButton(sign: "pause", title: "Pause", action: pause) }
}

/// Hearts, the lamp, and the air under water.
private struct HealthPlate: View, @MainActor Equatable {
    let health: Int
    let maxHealth: Int
    let lamp: Double
    let bubbles: Int?
    let mostBubbles: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Hearts(health: health, most: maxHealth)
                .frame(width: Hearts.space(maxHealth).width, height: Hearts.space(maxHealth).height)
                .accessibilityElement()
                .accessibilityLabel("Health \(health) of \(maxHealth)")
            HStack(spacing: 5) {
                Drawing("Icons/lamp", 20)
                LampGauge(share: lamp)
            }
            if let bubbles {
                HStack(spacing: 3) {
                    ForEach(0..<mostBubbles, id: \.self) { index in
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
                .accessibilityLabel("Air \(bubbles) of \(mostBubbles)")
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: bubbles)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .plaque()
        .allowsHitTesting(false)
    }

    private func airColor(_ bubbles: Int) -> Color {
        bubbles <= 2 ? Color(red: 0.94, green: 0.57, blue: 0.24) : Color(red: 0.64, green: 0.81, blue: 0.80)
    }
}

/// What she carries, or at home what she owns.
private struct StorePlate: View, @MainActor Equatable {
    struct State: Equatable {
        var coins = 0
        /// Nil at home with an empty pack.
        var count: Int?
        var capacity = 0
        var worth: Int?
        var gold = 0
        var isAtHome = false
    }

    let state: State
    let open: () -> Void
    static func == (one: Self, other: Self) -> Bool { one.state == other.state }

    var body: some View {
        if let count = state.count {
            PackMeter(count: count, capacity: state.capacity, worth: state.worth, gold: state.gold, isAtHome: state.isAtHome, open: open)
        } else {
            HStack(spacing: 10) {
                Amount.coins(state.coins, size: 19)
                Amount.gold(state.gold)
            }
            .font(.printed(16, .callout))
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .plaque()
            .allowsHitTesting(false)
        }
    }
}

/// The oil left in the lamp. It pulses slowly below a fifth.
private struct LampGauge: View {
    let share: Double
    @Environment(\.accessibilityReduceMotion) private var isStill

    var body: some View {
        let isLow = share < 0.2
        GaugeBar(share: share, colors: isLow ? [Color(red: 0.94, green: 0.57, blue: 0.24), Color(red: 0.72, green: 0.28, blue: 0.18)]
                                             : [Color(red: 0.97, green: 0.87, blue: 0.61), Color(red: 0.89, green: 0.64, blue: 0.30)], pulses: isLow && !isStill)
        .frame(width: 112, height: 10)
        .accessibilityElement()
        .accessibilityLabel("Lamp \(Int((share * 100).rounded(.up))) percent")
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
