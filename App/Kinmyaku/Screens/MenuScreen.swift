import SwiftUI

/// The pages of the shop.
enum VillageTab: String, CaseIterable, Identifiable {
    case shop, charm

    var id: Self { self }
    var title: String {
        switch self {
        case .shop: "Shop"
        case .charm: "Charms"
        }
    }
}

/// The shop and the map share this frame: a curtain above, a sheet of paper below, and tabs between them.
/// On a wide screen the tabs stand on the left, so that the height is kept for the paper.
struct MenuFrame<Content: View>: View {
    let title: String
    var coins: Int?
    var gold: Int?
    var tab: Binding<VillageTab>?
    /// On an iPad a page keeps the size of a page, in the middle.
    var most = CGSize(width: 880, height: 840)
    let close: () -> Void
    /// Given the room inside the paper.
    @ViewBuilder let content: (CGSize) -> Content

    var body: some View {
        // Only a page that is wide enough to stand free keeps to a height. On a phone it takes all there is.
        GeometryReader { room in
            page
                .frame(maxWidth: most.width, maxHeight: room.size.width < 600 ? .infinity : most.height)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var page: some View {
        GeometryReader { space in
            let isWide = space.size.width >= 600
            VStack(spacing: 6) {
                Curtain(title: title, coins: coins, gold: gold, isLow: space.size.height < 470, close: close)
                    .padding(.horizontal, 8)
                if isWide {
                    HStack(alignment: .top, spacing: 6) {
                        if let tab {
                            VStack(spacing: 8) { ForEach(VillageTab.allCases) { sideTab($0, tab) } }
                        }
                        sheet
                    }
                    .padding(.horizontal, 4)
                } else {
                    VStack(spacing: -4) {
                        if let tab {
                            HStack(spacing: 2) {
                                ForEach(VillageTab.allCases) { topTab($0, tab, hasSign: space.size.width >= 400) }
                            }
                            .padding(.horizontal, 12)
                            .zIndex(1)
                        }
                        sheet
                    }
                }
            }
            .padding(.horizontal, 6)
            .padding(.top, 4)
            .padding(.bottom, 8)
        }
    }

    private var sheet: some View {
        GeometryReader { space in content(space.size) }
            .clipShape(.rect(cornerRadius: 14))
            .paperSheet()
    }

    private func topTab(_ item: VillageTab, _ tab: Binding<VillageTab>, hasSign: Bool) -> some View {
        let isOn = tab.wrappedValue == item
        return Button { tab.wrappedValue = item } label: {
            HStack(spacing: 4) {
                if hasSign { Sign(item.rawValue, size: 16) }
                Text(item.title).font(.carved(13, .subheadline)).lineLimit(1).minimumScaleFactor(0.6)
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .foregroundStyle(isOn ? ScreenArt.ink : ScreenArt.paper)
            .padding(.top, isOn ? 0 : 5)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background { ScreenArt.stretching(isOn ? "tab_on" : "tab_off", 20, 22, 6, 22) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .focusTarget(isMinor: true) { tab.wrappedValue = item }
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func sideTab(_ item: VillageTab, _ tab: Binding<VillageTab>) -> some View {
        let isOn = tab.wrappedValue == item
        return Button { tab.wrappedValue = item } label: {
            VStack(spacing: 2) {
                Sign(item.rawValue, size: 24)
                Text(item.title).font(.carved(13, .caption)).lineLimit(1).minimumScaleFactor(0.6)
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .foregroundStyle(isOn ? ScreenArt.ink : ScreenArt.paper)
            .padding(.bottom, 4)
            .frame(width: 76, height: 64)
            .background { ScreenArt.stretching(isOn ? "button_paper" : "button_blue", 14, 14, 16, 14) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .focusTarget(isMinor: true) { tab.wrappedValue = item }
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Rows in one column, or in two when there is room.
struct RowColumns<Content: View>: View {
    let width: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        let column = GridItem(.flexible(), spacing: 22, alignment: .top)
        LazyVGrid(columns: width >= 700 ? [column, column] : [column], spacing: 0) { content }
    }
}

/// A page that scrolls inside the paper, clear of its border.
struct Page<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) { content }
                .padding(.horizontal, 20)
                .padding(.vertical, 9)
        }
        .scrollBounceBehavior(.basedOnSize)
        .focusScroller()
        // What scrolls away ends inside the border, not on it.
        .padding(.vertical, 9)
    }
}
