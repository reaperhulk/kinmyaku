import SwiftUI

/// What a game controller or a keyboard can move to on a page. The system has no such thing for controllers, so every button
/// tells here where it is and what it does. Nothing shows until a controller or a keyboard is used, and a touch hides it again.
@MainActor @Observable
final class MenuFocus {
    static let shared = MenuFocus()

    enum Way: CaseIterable { case up, down, left, right }

    struct Target {
        var frame: CGRect
        var act: () -> Void
        /// For a slider: left and right change it instead of moving on.
        var adjust: ((Double) -> Void)?
        /// Close buttons and the like, where nobody wants to begin.
        var isMinor = false
    }

    struct Scroller {
        var frame: CGRect
        var canMove: (Double) -> Bool
        var move: (Double) -> Void
    }

    private(set) var current: UUID?
    private(set) var isShown = false
    @ObservationIgnored private(set) var targets: [UUID: Target] = [:]
    @ObservationIgnored private var scrollers: [UUID: Scroller] = [:]

    func set(_ id: UUID, _ target: Target?) {
        targets[id] = target
        if target == nil, current == id { current = nil }
    }

    func set(_ id: UUID, scroller: Scroller?) { scrollers[id] = scroller }

    func hide() { if isShown { isShown = false } }

    /// Shows where it is, and chooses a place to begin when there is none.
    func show() {
        if !isShown { isShown = true }
        if current.flatMap({ targets[$0] }) == nil { current = Self.first(in: targets) }
    }

    func move(_ way: Way) {
        guard isShown, let id = current, let here = targets[id] else { return show() }
        if let adjust = here.adjust, way == .left || way == .right { return adjust(way == .left ? -0.1 : 0.1) }
        let places = targets.filter { $0.key != id }.map { ($0.key, $0.value.frame) }
        let step = way == .down ? 1.0 : -1
        guard let next = Self.next(from: here.frame, to: places, way) else {
            // More may lie further on, not made yet because it can't be seen.
            if way == .up || way == .down { scrollers.values.first { $0.canMove(step) }?.move(step * 160) }
            return
        }
        current = next
        guard let frame = targets[next]?.frame, let page = scrollers.values.first(where: { $0.frame.minX <= frame.midX && frame.midX <= $0.frame.maxX }) else { return }
        // Only what belongs to the page can lie outside it, above or below.
        let margin = min(24, page.frame.height / 8)
        if frame.minY < page.frame.minY, way != .down || frame.maxY < page.frame.minY, page.canMove(-1) {
            page.move(frame.minY - page.frame.minY - margin)
        } else if frame.maxY > page.frame.maxY, page.canMove(1) {
            page.move(frame.maxY - page.frame.maxY + margin)
        }
    }

    func press() {
        guard isShown, let id = current, let target = targets[id] else { return show() }
        target.act()
    }

    // MARK: Where to go

    /// The first one that matters, reading from the top.
    static func first(in targets: [UUID: Target]) -> UUID? {
        targets.min { a, b in
            if a.value.isMinor != b.value.isMinor { return !a.value.isMinor }
            return abs(a.value.frame.midY - b.value.frame.midY) > 8 ? a.value.frame.midY < b.value.frame.midY : a.value.frame.minX < b.value.frame.minX
        }?.key
    }

    /// The nearest one in a direction. One that is straight ahead wins over a nearer one far to the side.
    static func next<ID>(from here: CGRect, to places: [(ID, CGRect)], _ way: Way) -> ID? {
        func gap(_ low: CGFloat, _ high: CGFloat, _ otherLow: CGFloat, _ otherHigh: CGFloat) -> CGFloat { max(0, max(low - otherHigh, otherLow - high)) }
        return places.compactMap { id, place -> (ID, CGFloat)? in
            let ahead: CGFloat, aside: CGFloat, off: CGFloat
            switch way {
            case .up: (ahead, aside, off) = (here.midY - place.midY, gap(here.minX, here.maxX, place.minX, place.maxX), place.midX - here.midX)
            case .down: (ahead, aside, off) = (place.midY - here.midY, gap(here.minX, here.maxX, place.minX, place.maxX), place.midX - here.midX)
            case .left: (ahead, aside, off) = (here.midX - place.midX, gap(here.minY, here.maxY, place.minY, place.maxY), place.midY - here.midY)
            case .right: (ahead, aside, off) = (place.midX - here.midX, gap(here.minY, here.maxY, place.minY, place.maxY), place.midY - here.midY)
            }
            guard ahead > 6 else { return nil }
            // To the side, only what is in the same row.
            if way == .left || way == .right, aside > 0 { return nil }
            return (id, ahead + aside * 2.5 + abs(off) * 0.1)
        }.min { $0.1 < $1.1 }?.0
    }
}

extension EnvironmentValues {
    /// False for buttons that lie under another page.
    @Entry var takesFocus = true
}

extension View {
    /// Lets a controller or a keyboard reach this button.
    func focusTarget(isMinor: Bool = false, adjust: ((Double) -> Void)? = nil, _ act: @escaping () -> Void) -> some View {
        modifier(FocusTarget(act: act, adjust: adjust, isMinor: isMinor))
    }

    /// Lets a controller or a keyboard scroll this.
    func focusScroller() -> some View { modifier(FocusScroller()) }
}

private struct FocusTarget: ViewModifier {
    let act: () -> Void
    let adjust: ((Double) -> Void)?
    let isMinor: Bool
    /// What the button does now. It can change each time the view is made again.
    private final class Deed { var act: () -> Void = {}, adjust: ((Double) -> Void)? }
    @State private var deed = Deed()
    @State private var id = UUID()
    @State private var frame = CGRect.zero
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.takesFocus) private var takesFocus

    func body(content: Content) -> some View {
        let focus = MenuFocus.shared, isHere = focus.isShown && focus.current == id
        let _ = (deed.act, deed.adjust) = (act, adjust)
        content
            .overlay {
                if isHere {
                    RoundedRectangle(cornerRadius: 12).stroke(ScreenArt.ink, lineWidth: 6).padding(-4)
                    RoundedRectangle(cornerRadius: 12).stroke(Color(red: 0.98, green: 0.80, blue: 0.36), lineWidth: 3).padding(-4)
                }
            }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame = $0; tell() }
            .onChange(of: Key(isOpen: isEnabled && takesFocus, frame: frame), initial: true) { tell() }
            .onDisappear { focus.set(id, nil) }
    }

    private struct Key: Equatable { let isOpen: Bool, frame: CGRect }

    private func tell() {
        let isOpen = isEnabled && takesFocus && frame.width > 0
        MenuFocus.shared.set(id, isOpen ? .init(frame: frame, act: { [deed] in deed.act() }, adjust: adjust == nil ? nil : { [deed] in deed.adjust?($0) }, isMinor: isMinor) : nil)
    }
}

private struct FocusScroller: ViewModifier {
    private struct Place: Equatable { var offset, most: CGFloat }
    @State private var id = UUID()
    @State private var position = ScrollPosition(edge: .top)
    @State private var place = Place(offset: 0, most: 0)

    func body(content: Content) -> some View {
        content
            .scrollPosition($position)
            .onScrollGeometryChange(for: Place.self) { Place(offset: $0.contentOffset.y, most: max(0, $0.contentSize.height - $0.containerSize.height)) }
                action: { place = $1 }
            .background {
                GeometryReader { space in
                    let frame = space.frame(in: .global)
                    Color.clear.onChange(of: [frame.minX, frame.minY, frame.width, frame.height, place.offset, place.most], initial: true) {
                        MenuFocus.shared.set(id, scroller: .init(frame: frame, canMove: { $0 < 0 ? place.offset > 1 : place.offset < place.most - 1 }, move: { step in
                            withAnimation(.easeOut(duration: 0.18)) { position.scrollTo(y: min(max(place.offset + step, 0), place.most)) }
                        }))
                    }
                }
            }
            .onDisappear { MenuFocus.shared.set(id, scroller: nil) }
    }
}
