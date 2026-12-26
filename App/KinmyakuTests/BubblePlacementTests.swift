import CoreGraphics
import GameCore
import Testing
@testable import Kinmyaku

/// Every screen the game is played on, both ways up, with the display and the buttons as they lie there.
private let screens: [(name: String, layout: ScreenLayout, isNarrow: Bool)] = [
    ("phone", ScreenLayout(size: CGSize(width: 440, height: 956), insets: .init(top: 62, bottom: 34)), true),
    ("small phone", ScreenLayout(size: CGSize(width: 375, height: 667), insets: .init(top: 20)), true),
    ("phone on its side", ScreenLayout(size: CGSize(width: 956, height: 440), insets: .init(left: 62, bottom: 20, right: 62)), false),
    ("shut", ScreenLayout(size: CGSize(width: 466, height: 678), insets: .init(bottom: 34, right: 84)), true),
    ("shut on its side", ScreenLayout(size: CGSize(width: 678, height: 466), insets: .init(left: 84, bottom: 21)), false),
    ("open", ScreenLayout(size: CGSize(width: 951, height: 669), insets: .init(top: 24, bottom: 21)), false),
    ("open and upright", ScreenLayout(size: CGSize(width: 669, height: 951), insets: .init(top: 24, bottom: 21)), false),
    ("iPad", ScreenLayout(size: CGSize(width: 1032, height: 1376), insets: .init(top: 32, bottom: 20)), false),
    ("iPad on its side", ScreenLayout(size: CGSize(width: 1194, height: 834), insets: .init(top: 24, bottom: 20)), false),
    ("half open", ScreenLayout(size: CGSize(width: 669, height: 951), insets: .init(top: 24, bottom: 21), fold: CGRect(x: 0, y: 465, width: 669, height: 20)), false),
    ("half open like a book", ScreenLayout(size: CGSize(width: 951, height: 669), insets: .init(top: 24, bottom: 21), fold: CGRect(x: 465, y: 0, width: 20, height: 669)), true),
]

struct BubblePlacementTests {
    /// The hearts, the stores, pause, and three buttons.
    private static func display(_ layout: ScreenLayout, isNarrow: Bool) -> [CGRect] {
        let area = layout.controlArea, top = area.minY + 8, right = area.maxX - 12
        let stores = CGRect(x: right - 203 - (isNarrow ? 0 : 52), y: top + (isNarrow ? 50 : 0), width: 203, height: 44)
        return [CGRect(x: area.minX + 12, y: top, width: 170, height: 56), CGRect(x: right - 44, y: top, width: 44, height: 44), stores,
                CGRect(x: area.midX - 165, y: top + (isNarrow ? 104 : 66), width: 330, height: 44)]
    }

    private static func around(_ layout: ScreenLayout, isNarrow: Bool, speaker: CGFloat, tall: CGFloat = 1.02, isNote: Bool = false) -> BubblePlacement.Surroundings {
        let play = layout.playArea, ground = play.minY + play.height * 0.567 + 0.13999938964844, tile = ScreenLayout.tileSize
        let radius = ScreenLayout.jumpRadius, jump = CGRect(x: layout.jumpCenter.x - radius, y: layout.jumpCenter.y - radius, width: radius * 2, height: radius * 2)
        return .init(point: CGPoint(x: play.midX + speaker * tile, y: ground - (isNote ? 2.2 : tall) * tile), ground: ground, isNote: isNote,
                     miner: CGRect(x: play.midX - tile * 0.35, y: ground - tile * 1.1, width: tile * 0.7, height: tile * 1.1),
                     area: layout.wordArea.insetBy(dx: 12, dy: 6), taken: display(layout, isNarrow: isNarrow) + [jump] + [layout.cameraCorner].compactMap(\.self))
    }

    /// About as high as the words come out in the app, and as uneven.
    private static func height(_ text: String) -> (CGFloat) -> CGFloat {
        { width in ((CGFloat(text.count) * 8.2 / (width - 40)).rounded(.up)) * 23.333333333333332 + 24 }
    }

    @Test(arguments: screens.indices) func theWordsAreClearOfEverything(_ index: Int) {
        let (name, layout, isNarrow) = screens[index]
        for repair in Repair.allCases {
            let lines = repair.lines
            let words = [(lines.thanks, false), (lines.note, true)] + (0..<6).flatMap { [(lines.chat(visit: $0, isFinished: false), false), (lines.chat(visit: $0, isFinished: true), false)] }
            for (text, isNote) in words {
                // Someone right beside her, on either side, or a door that she stands at.
                for step in -8...8 where isNote ? abs(step) < 4 : abs(step) > 2 {
                    // Tall and small, and one who sits.
                    for tall in [1.17, 1.02, 0.9, 0.68] {
                        let around = Self.around(layout, isNarrow: isNarrow, speaker: CGFloat(step) * 0.3, tall: tall, isNote: isNote)
                        let place = BubblePlacement.find(around, height: Self.height(text)), what = Comment(rawValue: "\(name), \(step), \(place.side): \(text)")
                        #expect(around.area.insetBy(dx: -0.01, dy: -0.01).contains(place.rect), what)
                        #expect(around.taken.allSatisfy { !$0.insetBy(dx: 0.01, dy: 0.01).intersects(place.rect) }, what)
                        #expect(!around.miner.insetBy(dx: 0.01, dy: 0.01).intersects(place.rect), what)
                        // An open Duo and a phone held upright have all the room there is.
                        if ["phone", "open and upright", "half open"].contains(name) { #expect(place.side == .above, what) }
                        guard let tail = place.tail else { #expect(isNote, what); continue }
                        // It leaves the edge that faces the speaker, right at them.
                        switch place.side {
                        case .above: #expect(tail.y == place.rect.maxY && tail.y < around.point.y && abs(tail.x - around.point.x) < 1, what)
                        case .below: #expect(tail.y == place.rect.minY && tail.y > around.ground && abs(tail.x - around.point.x) < 1, what)
                        case .left: #expect(tail.x == place.rect.maxX && tail.x < around.point.x && place.rect.minY < tail.y && place.rect.maxY > tail.y, what)
                        case .right: #expect(tail.x == place.rect.minX && tail.x > around.point.x && place.rect.minY < tail.y && place.rect.maxY > tail.y, what)
                        }
                    }
                }
            }
        }
    }

    @Test func onlyACornerIsKeptForTheCameraOfAShutDuo() {
        #expect(screens.filter { $0.layout.cameraCorner != nil }.map(\.name) == ["shut", "shut on its side"])
        #expect(screens[3].layout.cameraCorner == CGRect(x: 382, y: 0, width: 84, height: 84))
        #expect(screens[4].layout.cameraCorner == CGRect(x: 0, y: 0, width: 84, height: 84))
        #expect(screens[2].layout.wordArea == screens[2].layout.controlArea)
    }

    /// Over the head is best, and where there is room the words are right in the middle.
    @Test func theyStayOverTheHeadWhereTheyCan() {
        let around = Self.around(screens[0].layout, isNarrow: true, speaker: 1)
        let place = BubblePlacement.find(around) { _ in 84 }
        #expect(place.side == .above && abs(place.rect.midX - around.point.x) < 22)
        #expect(place.rect.maxY == around.point.y - 14)
    }

    /// With nothing in the way but one button, the words only move over.
    @Test func theyMoveOverForOneButton() {
        var around = Self.around(screens[5].layout, isNarrow: false, speaker: 1)
        around.taken = [CGRect(x: around.point.x - 160, y: around.point.y - 80, width: 60, height: 44)]
        let place = BubblePlacement.find(around) { _ in 84 }
        #expect(place.side == .above && place.rect.minX == around.taken[0].maxX + 8 && place.tail?.x == around.point.x)
    }

    /// Nothing fits, but there are words all the same.
    @Test func thereAreAlwaysWords() {
        var around = Self.around(screens[4].layout, isNarrow: false, speaker: 1)
        around.taken.append(around.area)
        #expect(BubblePlacement.find(around) { _ in 300 }.rect.width > 0)
    }
}
