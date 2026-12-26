import GameCore
import SwiftUI

/// What a building of the village is and how it stands, to be read while she runs past it.
struct StreetSign: Equatable, Identifiable {
    enum Kind: Hashable { case shop, house(Repair) }
    enum State: Equatable {
        /// Something can be done there now.
        case open
        /// There is enough gold to mend it.
        case ready
        case broken
        case mended
    }

    let kind: Kind
    let title: String
    let state: State
    /// The column of its door.
    let x: Double

    var id: Kind { kind }

    /// The shop, and every house with a door in the street. Lamp posts stand everywhere and explain themselves, and the shrine is
    /// the gate of the mine until the rest of the village is mended.
    static func all(_ game: Game, door: (Repair) -> Double?) -> [StreetSign] {
        let progress = game.progress
        return [StreetSign(kind: .shop, title: "Shop", state: .open, x: World.shop)] + Repair.allCases.compactMap { repair in
            guard repair != .lanterns, repair != .shrine || progress.isAvailable(repair) || progress.repairs.contains(repair), let x = door(repair) else { return nil }
            return StreetSign(kind: .house(repair), title: repair.title, state: state(of: repair, game), x: x)
        }
    }

    private static func state(of repair: Repair, _ game: Game) -> State {
        let progress = game.progress
        guard progress.repairs.contains(repair) else {
            return DoorCard.Standing(repair, progress) == .ready ? .ready : .broken
        }
        return switch repair {
        case .lift: progress.reached.contains { $0 != .village } ? .open : .mended
        case .bathhouse: progress.isFamilyTogether ? .open : .mended
        case .shrine: .open
        default: .mended
        }
    }
}

/// The names of the buildings, on the dark ground under the street, where they hide nothing. They pass with the houses.
struct StreetSigns: View, Equatable {
    let signs: [StreetSign]
    /// The width of a tile in points.
    let tile: CGFloat
    /// The house she stands at has a card or a button that says more.
    var silent: Set<StreetSign.Kind> = []

    /// From the street to the middle of the signs.
    static let drop: CGFloat = 32

    var body: some View {
        ZStack {
            ForEach(signs) { sign in
                StreetPlate(sign: sign)
                    .opacity(silent.contains(sign.kind) ? 0 : 1)
                    .position(x: CGFloat(sign.x) * tile, y: Self.drop)
            }
        }
        .frame(width: 0, height: 0, alignment: .topLeading)
        .animation(.easeOut(duration: 0.2), value: silent)
        // The names have to fit between their neighbours.
        .dynamicTypeSize(...DynamicTypeSize.large)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct StreetPlate: View {
    let sign: StreetSign

    var body: some View {
        HStack(spacing: 7) {
            Sign(picture, size: 15)
                .foregroundStyle(ScreenArt.paper)
                .frame(width: 26, height: 26)
                .background { if isLit { Drawing("round_red", 26) } }
            Text(sign.title).font(.carved(isLit ? 17 : 15, .subheadline))
        }
        .foregroundStyle(sign.state == .ready ? ScreenArt.gold : ScreenArt.paper)
        .padding(.leading, 6)
        .padding(.trailing, 12)
        .frame(height: 36)
        .background { if isLit { ScreenArt.stretching("plaque", 14, 14, 14, 14) } }
        .shadow(color: ScreenArt.deepInk, radius: isLit ? 0 : 2)
        .opacity(sign.state == .broken ? 0.62 : 1)
        .fixedSize()
    }

    /// Only what can be used now stands out.
    private var isLit: Bool { sign.state == .open || sign.state == .ready }

    private var picture: String {
        switch (sign.kind, sign.state) {
        case (.shop, _): "shop"
        case (_, .ready), (_, .broken): "mend"
        case (.house(.lift), _): "lift"
        case (_, .mended): "tick"
        case (.house(.bathhouse), .open): "paw"
        case (_, .open): "stamp"
        }
    }
}
