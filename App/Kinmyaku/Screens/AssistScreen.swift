import GameCore
import SwiftUI

/// Help that can be switched on and off at any time, one thing at a time. It opens from the pause page.
struct AssistScreen: View {
    let change: (Assist) -> Void
    let close: () -> Void
    @State private var assist: Assist

    init(assist: Assist, change: @escaping (Assist) -> Void, close: @escaping () -> Void) {
        (self.change, self.close) = (change, close)
        _assist = State(initialValue: assist)
    }

    var body: some View {
        MenuFrame(title: "Assist", close: close) { size in
            Page {
                Text("Play the way that feels good today. Change it whenever you like. Everything in the mountain stays open to you.")
                    .font(.printed(15, .subheadline)).fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 8)
                RowLine()
                RowColumns(width: size.width) {
                    row("heart", "More hearts", "\(Assist.extraHearts) more hearts to spend", $assist.moreHearts)
                    row("paw", "Nothing hurts", "Animals, boulders and deep water do no harm", $assist.staysWell)
                    choice("lamp", "Lamp", assist.lamp, $assist.lamp)
                    choice("play", "Speed", assist.pace, $assist.pace)
                    row("coin", "Keep all ore", "Fainting or going straight home costs nothing", $assist.keepsOre)
                    row("swing", "Stronger digging", "Each blow counts twice", $assist.strongArms)
                    row("climb", "Easy climbing", "Push against a wall and hold jump to climb it", $assist.easyClimb)
                    row("house", "Free ropes home", "Go home from anywhere, with all that you carry", $assist.freeRopes)
                    row("map", "Hints", "The map marks hidden things, and hidden rooms tell how they are solved", $assist.hints)
                }
            }
        }
        .onChange(of: assist) { change(assist) }
    }

    private func row(_ sign: String, _ title: String, _ use: String, _ isOn: Binding<Bool>) -> some View {
        MenuRow(title: title, detail: use) {
            Sign(sign, size: 26)
        } extra: {
            EmptyView()
        } trailing: {
            Button { isOn.wrappedValue.toggle() } label: { Text(isOn.wrappedValue ? "On" : "Off").frame(minWidth: 40) }
                .buttonStyle(InkButtonStyle(kind: isOn.wrappedValue ? .blue : .paper, height: 46))
        }
        // The whole row can be tapped, not only its plate.
        .contentShape(.rect)
        .onTapGesture { isOn.wrappedValue.toggle() }
        .accessibilityElement(children: .ignore)
        .accessibilityRepresentation { Toggle(isOn: isOn) { Text(title); Text(use) } }
    }

    private func choice<Value: AssistChoice>(_ sign: String, _ title: String, _ now: Value, _ value: Binding<Value>) -> some View {
        MenuRow(title: title, detail: now.use) {
            Sign(sign, size: 26)
        } extra: {
            HStack(spacing: 6) {
                ForEach(Array(Value.allCases), id: \.self) { item in
                    Button(item.title) { value.wrappedValue = item }
                        .buttonStyle(InkButtonStyle(kind: now == item ? .blue : .paper, size: 14, height: 46, fills: true))
                        .accessibilityLabel("\(title), \(item.title)")
                        .accessibilityAddTraits(now == item ? .isSelected : [])
                }
            }
            .padding(.top, 5)
        } trailing: {
            EmptyView()
        }
    }
}

/// One of a few steps, with a name for its button and a line about what it does.
private protocol AssistChoice: CaseIterable, Hashable {
    var title: String { get }
    var use: String { get }
}

extension Assist.Lamp: AssistChoice {
    fileprivate var title: String { switch self { case .usual: "Usual"; case .long: "Longer"; case .endless: "Endless" } }
    fileprivate var use: String {
        switch self {
        case .usual: "Burns down on each trip"
        case .long: "Burns twice as long"
        case .endless: "Never goes out"
        }
    }
}

extension Assist.Pace: AssistChoice {
    fileprivate var title: String { switch self { case .usual: "Usual"; case .slower: "Slower"; case .slowest: "Slowest" } }
    fileprivate var use: String {
        switch self {
        case .usual: "Everything moves as it always does"
        case .slower: "A little more time for everything"
        case .slowest: "Much more time for everything"
        }
    }
}

/// Comes up once, when someone has fainted a few times without getting any further.
struct AssistOffer: View {
    let open: () -> Void
    let close: () -> Void

    var body: some View {
        PaperCard(width: 360) {
            Text("The mountain can be gentler").font(.carved(24, .title2)).accessibilityAddTraits(.isHeader)
            Text("More hearts, a longer lamp, a slower pace: switch on whatever you like. It is always under Assist when you pause.")
                .font(.printed(16)).multilineTextAlignment(.center)
            Button("Have a look", action: open).buttonStyle(InkButtonStyle(kind: .blue, height: 54, fills: true))
            Button("Keep digging", action: close).buttonStyle(InkButtonStyle(kind: .paper, height: 54, fills: true))
        }
    }
}
