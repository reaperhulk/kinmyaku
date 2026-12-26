import SwiftUI

/// Everything a player has to know, one small print for each move. It opens from the pause page, and scrolls.
struct HowToPlayScreen: View {
    /// The stick is under the other thumb when jump is on the left.
    var jumpOnLeft = false
    let close: () -> Void

    var body: some View {
        MenuFrame(title: "How to play", close: close) { size in
            Page {
                RowColumns(width: size.width) {
                    ForEach(Lesson.allCases) { LessonRow(lesson: $0, text: $0.text(jumpOnLeft: jumpOnLeft)) }
                }
            }
        }
    }
}

/// What the page teaches, in the order a new player needs it. Each raw value is the name of its picture.
enum Lesson: String, CaseIterable, Identifiable {
    case walk, jump, dig, climb, swing, lamp, home, village

    var id: Self { self }

    var title: String {
        switch self {
        case .walk: "Walk"
        case .jump: "Jump and float"
        case .dig: "Dig"
        case .climb: "Climb"
        case .swing: "Swing the pickaxe"
        case .lamp: "Lamp and hearts"
        case .home: "Go home"
        case .village: "Sell and mend"
        }
    }

    /// The sign of the button or the prompt that belongs to it.
    var sign: LessonSign {
        switch self {
        case .walk: .stick
        case .jump: .jump
        case .dig: .dig
        case .climb: .climb
        case .swing: .swing
        case .lamp: .lamp
        case .home: .home
        case .village: .coin
        }
    }

    func text(jumpOnLeft: Bool) -> String {
        switch self {
        case .walk: "Rest your \(jumpOnLeft ? "right" : "left") thumb on the screen and push the way you want to go."
        case .jump: "Press the arrow. Keep holding it as you fall, and you float down slowly."
        case .dig: "Stand on the ground and push into it, or into a wall beside you."
        case .climb: "Push toward a wall in the air and press jump again and again. This never digs."
        case .swing: "Press the pickaxe to knock back an animal that is about to hurt you. On a wall, it digs."
        case .lamp: "The lamp burns down below ground. If you lose your last heart, you wake at home with half of your ore."
        case .home: "Climb out, or pause and choose Go home. That costs half of your ore, but no gold. Later there is a lift."
        case .village: "Sell your ore, fill your lamp and buy tools. Your gold mends the village."
        }
    }
}

private struct LessonRow: View {
    let lesson: Lesson
    let text: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // Very large letters need the whole width, so there the picture stands above them.
        let isLarge = typeSize.isAccessibilitySize
        let line = isLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(alignment: .center, spacing: 13))
        VStack(spacing: 0) {
            line {
                Drawing("Lessons/\(lesson.rawValue)", 112, 88)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Sign(lesson.sign.picture, size: 19)
                        Text(lesson.title).font(.carved(17)).fixedSize(horizontal: false, vertical: true)
                    }
                    Text(text).font(.printed(15, .subheadline)).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 8)
            RowLine()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(lesson.title). \(text)")
    }
}
