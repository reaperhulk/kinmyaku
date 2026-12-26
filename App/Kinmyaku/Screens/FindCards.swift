import GameCore
import SwiftUI

/// The card that comes up for something kept for good. A stamp is pressed onto it by hand.
struct FindCard: View {
    enum Picture: Equatable {
        case stamp(Place)
        case tool(Ability)
        case treasure(Treasure)
        /// A round portrait: "elara" or "finn".
        case portrait(String)
        case letter
    }

    let picture: Picture
    let kind: String
    let title: String
    let detail: String
    var vibrates = true
    @Environment(\.buttonSigns) private var signs
    @State private var hasLanded = false
    @Environment(\.accessibilityReduceMotion) private var isStill

    var body: some View {
        HStack(spacing: 14) {
            art.frame(width: 86, height: 86)
            VStack(alignment: .leading, spacing: 1) {
                Text(kind).font(.carved(14, .caption)).foregroundStyle(ScreenArt.seal)
                Text(title).font(.carved(25, .title2)).minimumScaleFactor(0.6).lineLimit(1)
                Text(detail).font(.printed(14, .subheadline)).opacity(0.85).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .frame(maxWidth: 344, minHeight: 112)
        .paperSheet(mended: true)
        .background { RoundedRectangle(cornerRadius: 14).fill(ScreenArt.deepInk.opacity(0.4)).offset(y: 5) }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityElement(children: .combine)
        .allowsHitTesting(false)
        .sensoryFeedback(.impact(weight: .heavy), trigger: hasLanded) { _, landed in landed && vibrates }
        .task {
            // The card arrives first, then the stamp comes down on it.
            if !isStill { try? await Task.sleep(for: .seconds(0.28)) }
            withAnimation(isStill ? nil : .spring(duration: 0.26, bounce: 0.3)) { hasLanded = true }
            AccessibilityNotification.Announcement("\(kind). \(title). \(detail)").post()
        }
        .transition(isStill ? .opacity : .move(edge: .top).combined(with: .opacity))
    }

    @ViewBuilder private var art: some View {
        switch picture {
        case .stamp(let place):
            Drawing("Stamps/\(place.rawValue)", 86)
                .rotationEffect(.degrees(hasLanded ? -7 : -14))
                .scaleEffect(hasLanded ? 1 : 1.6)
                .opacity(hasLanded ? 1 : 0)
        case .tool(let ability):
            Drawing("Tools/\(ability.pictureName)", 70).scaleEffect(hasLanded ? 1 : 0.8)
                .pressed(by: ability == .grapple ? signs?.line : nil, at: .bottomTrailing, size: 30, over: CGSize(width: 8, height: 6))
        case .letter:
            Drawing("Tools/letter", 76).rotationEffect(.degrees(hasLanded ? -5 : 8)).scaleEffect(hasLanded ? 1 : 0.8)
        case .treasure(let treasure): MendedPicture(treasure: treasure, size: 80)
        case .portrait(let name):
            Drawing("Portraits/\(name)", 86)
                .rotationEffect(.degrees(hasLanded ? -4 : 0))
                .scaleEffect(hasLanded ? 1 : 0.6)
        }
    }
}

/// A broken treasure, made whole while one watches: gold runs through its cracks from the bottom left to the top right.
struct MendedPicture: View {
    let treasure: Treasure
    let size: CGFloat
    /// When the gold sets out, and how long it runs. The sound counts on both.
    nonisolated static let wait = 0.4, run = 1.2
    @State private var isWhole = false
    @Environment(\.accessibilityReduceMotion) private var isStill

    var body: some View {
        GoldRun(treasure: treasure, size: size, share: isWhole || isStill ? 1 : 0)
            .onAppear { withAnimation(isStill ? nil : .easeInOut(duration: Self.run).delay(Self.wait)) { isWhole = true } }
    }
}

private struct GoldRun: View, @MainActor Animatable {
    let treasure: Treasure
    let size: CGFloat
    /// How far the gold has come, from 0 to 1.
    var share: Double
    var animatableData: Double { get { share } set { share = newValue } }

    var body: some View {
        let glow = sin(min(max(share, 0), 1) * .pi)
        Drawing("Treasures/\(treasure.rawValue)_broken", size)
            .overlay {
                Drawing("Treasures/\(treasure.rawValue)", size).mask {
                    // A soft edge, a fifth of the way wide.
                    LinearGradient(stops: [.init(color: .black, location: share * 1.2 - 0.2), .init(color: .clear, location: share * 1.2)],
                                   startPoint: .bottomLeading, endPoint: .topTrailing)
                }
            }
            .shadow(color: ScreenArt.gold.opacity(0.9 * glow), radius: 9)
            .scaleEffect(1 + 0.06 * glow)
    }
}

private extension Ability {
    var pictureName: String {
        switch self {
        case .springBoots: "springBoots"
        case .grapple: "grapple_line"
        case .mirrorLamp: "mirrorLamp"
        case .divingBell: "divingBell"
        case .umbrella: "umbrella"
        }
    }
}

extension FindCard {
    /// The words for each kind of find. `catsLeft` is the number of layers where Elara still hides.
    init(_ find: Find, catsLeft: Int, vibrates: Bool = true) {
        self.vibrates = vibrates
        switch find {
        case .stamp(let place):
            (picture, kind, title, detail) = (.stamp(place), "Travel stamp", place.title, place.charm)
        case .ability(let ability):
            let use = ability.use
            (picture, kind, title, detail) = (.tool(ability), "New tool", ability.title, use.prefix(1).uppercased() + use.dropFirst())
        case .treasure(let treasure):
            (picture, kind, title, detail) = (.treasure(treasure), "Treasure", treasure.name, treasure.perk)
        case .elara:
            (picture, kind, title) = (.portrait("elara"), "You found", "Elara")
            detail = switch catsLeft {
            case 0: "That was her last hiding place"
            case 1: "One more place to look"
            default: "\(catsLeft) more places to look"
            }
        case .letter(let letter):
            (picture, kind, title, detail) = (.letter, "Lost letter", "For \(letter.address)", "Bring it to the door it was written for")
        case .keepsake(let keepsake):
            (picture, kind, title, detail) = (.portrait("finn"), "For Finn, \(keepsake.number) of \(Keepsake.allCases.count)", keepsake.title, keepsake.detail)
        case .pebble:
            (picture, kind, title, detail) = (.portrait("finn"), "From Finn, for you", "A pebble", "It is the best one he has")
        case .finn:
            (picture, kind, title, detail) = (.portrait("finn"), "You found", "Finn", "He was here all along")
        }
    }
}

/// One line that passes, such as a full pack.
struct Toast: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.printed(17, .callout))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .frame(minHeight: 44)
            .plaque()
            .padding(.horizontal, 12)
            .allowsHitTesting(false)
            .transition(.opacity)
    }
}

/// The name of a layer, the first time it is reached. The gold line runs out from the middle under it.
struct ArrivalBanner: View {
    let title: String
    let detail: String
    @State private var isOpen = false
    @Environment(\.accessibilityReduceMotion) private var isStill

    var body: some View {
        VStack(spacing: 2) {
            Text(title).font(.carved(36, .largeTitle)).lineLimit(1).minimumScaleFactor(0.5)
            ScreenArt.image("gold_line").resizable().frame(width: 220, height: 15)
                .mask { Rectangle().scaleEffect(x: isOpen || isStill ? 1 : 0) }
                .accessibilityHidden(true)
            Text(detail).font(.printed(15, .subheadline))
        }
        .foregroundStyle(ScreenArt.paper)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background {
            let ink = ScreenArt.deepInk
            LinearGradient(stops: [.init(color: ink.opacity(0), location: 0), .init(color: ink.opacity(0.85), location: 0.25),
                                   .init(color: ink.opacity(0.85), location: 0.75), .init(color: ink.opacity(0), location: 1)],
                           startPoint: .leading, endPoint: .trailing)
        }
        .accessibilityElement(children: .combine)
        .allowsHitTesting(false)
        .onAppear { withAnimation(.easeOut(duration: 0.9).delay(0.2)) { isOpen = true } }
        .transition(.opacity)
    }
}
