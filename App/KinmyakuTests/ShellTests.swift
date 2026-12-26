import CoreGraphics
import Foundation
import simd
import Testing
import GameCore
@testable import Kinmyaku

private final class Token {}

struct ScreenLayoutTests {
    let size = CGSize(width: 700, height: 900)

    @Test func noFoldFillsTheScreen() {
        let layout = ScreenLayout(size: size, insets: .init(top: 50, bottom: 30))
        #expect(layout.arrangement == .full)
        #expect(layout.playArea == CGRect(origin: .zero, size: size))
        #expect(layout.controlArea == CGRect(x: 0, y: 50, width: 700, height: 820))
    }

    @Test func jumpStaysInTheThumbCornerBesideACamera() {
        let layout = ScreenLayout(size: CGSize(width: 466, height: 678), insets: .init(bottom: 34, right: 84))
        #expect(layout.jumpCenter == CGPoint(x: 398, y: 576))
    }

    /// The 13-inch, the 11-inch and the mini, both ways up.
    @Test(arguments: [CGSize(width: 1032, height: 1376), CGSize(width: 834, height: 1194), CGSize(width: 744, height: 1133)], [false, true])
    func anIPadShowsMoreAndKeepsItsButtonsUnderTheThumbs(upright: CGSize, isTurned: Bool) {
        let size = isTurned ? CGSize(width: upright.height, height: upright.width) : upright
        let layout = ScreenLayout(size: size, insets: .init(top: 32, bottom: 20)), phone = ScreenLayout(size: CGSize(width: 440, height: 956))
        #expect(size.width * size.height / (layout.tile * layout.tile) > 1.5 * phone.size.width * phone.size.height / (phone.tile * phone.tile))
        #expect(layout.tile >= phone.tile && layout.tile <= 72)
        // Beside the lower half of the screen, where the hands hold it, and not in the corner.
        #expect(layout.jumpCenter.y > size.height * 0.6 && layout.jumpCenter.y < size.height * 0.85)
        #expect(size.width - layout.pickaxeCenter.x < 200)
    }

    /// A window can be pulled to any size, and nothing may leap about on the way.
    @Test func resizingAWindowMovesTheButtonsLittleByLittle() {
        var last: CGFloat?
        for side in stride(from: 500 as CGFloat, through: 1000, by: 2) {
            let layout = ScreenLayout(size: CGSize(width: side, height: 1000), insets: .init(top: 32, bottom: 20))
            #expect(layout.controlArea.contains(layout.toolCenter) && layout.controlArea.contains(layout.jumpCenter))
            if let last { #expect(abs(layout.jumpCenter.y - last) < 6) }
            last = layout.jumpCenter.y
        }
    }

    @Test func horizontalFoldStacks() {
        let layout = ScreenLayout(size: size, fold: CGRect(x: 0, y: 440, width: 700, height: 20))
        #expect(layout.arrangement == .stacked)
        #expect(layout.playArea.maxY == 440)
        #expect(layout.controlArea.minY == 460)
        #expect(!layout.stickZone.intersects(layout.playArea))
        #expect(layout.controlArea.contains(layout.jumpCenter))
    }

    @Test func verticalFoldSplitsSideways() {
        let layout = ScreenLayout(size: size, fold: CGRect(x: 340, y: 0, width: 20, height: 900))
        #expect(layout.arrangement == .sideBySide)
        #expect(layout.playArea.maxX == 340)
        #expect(layout.controlArea.minX == 360)
        #expect(layout.controlArea.contains(layout.jumpCenter))
    }

    @Test func opennessIsClampedAndDoesNotMoveAreas() {
        var layout = ScreenLayout(size: size, hingeOpenness: 1.4)
        #expect(layout.hingeOpenness == 1)
        let before = layout
        layout.hingeOpenness = 0.5
        #expect(layout.hasSameAreas(as: before))
    }
}

struct SettingsTests {
    /// The settings from before the newest one was added must survive.
    @Test func olderSettingsAreKept() throws {
        let old = Data(#"{"music":0.2,"sounds":0.4,"vibration":false,"jumpOnLeft":true}"#.utf8)
        let settings = try JSONDecoder().decode(ScreenSettings.self, from: old)
        #expect(settings.music == 0.2 && settings.sounds == 0.4 && !settings.vibration && settings.jumpOnLeft && settings.turn == .automatic)
        var new = settings
        new.turn = .sideways
        #expect(try JSONDecoder().decode(ScreenSettings.self, from: JSONEncoder().encode(new)) == new)
    }

    /// Every version of the game has to say that it can be turned, whichever way it was built.
    @Test func theGameMayBeTurned() throws {
        let ways = try #require(Bundle.main.infoDictionary?["UISupportedInterfaceOrientations"] as? [String])
        #expect(Set(ways).isSuperset(of: ["UIInterfaceOrientationPortrait", "UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"]))
    }
}

struct TouchControlsTests {
    let layout = ScreenLayout(size: CGSize(width: 400, height: 800))

    @Test func stickAndJumpWorkTogether() {
        let left = Token(), right = Token()
        var controls = TouchControls()
        controls.began(ObjectIdentifier(left), at: CGPoint(x: 100, y: 600), in: layout)
        controls.began(ObjectIdentifier(right), at: layout.jumpCenter, in: layout)
        controls.moved(ObjectIdentifier(left), to: CGPoint(x: 400, y: 600))
        #expect(controls.vector == SIMD2(1, 0))
        #expect(controls.isJumpHeld)

        controls.ended(ObjectIdentifier(left))
        #expect(controls.vector == .zero)
        #expect(controls.isJumpHeld)
        controls.wereRead()
        controls.ended(ObjectIdentifier(right))
        #expect(!controls.isJumpHeld)
    }

    @Test func theLineHasAButtonOnceItIsFound() {
        let touch = Token(), thumb = Token()
        var controls = TouchControls()
        #expect(layout.button(at: layout.toolCenter, hasTool: true) == .tool && layout.controlArea.contains(layout.toolCenter))
        controls.began(ObjectIdentifier(touch), at: layout.toolCenter, in: layout)
        #expect(!controls.isToolHeld)
        controls.began(ObjectIdentifier(touch), at: layout.toolCenter, in: layout, hasTool: true)
        controls.began(ObjectIdentifier(thumb), at: layout.jumpCenter, in: layout, hasTool: true)
        #expect(controls.isToolHeld && controls.isJumpHeld)
        controls.wereRead()
        controls.ended(ObjectIdentifier(touch))
        #expect(!controls.isToolHeld && controls.isJumpHeld)
    }

    @Test func onePressLightsOneCracker() {
        let touch = Token()
        var controls = TouchControls()
        controls.began(ObjectIdentifier(touch), at: layout.crackerCenter, in: layout)
        #expect(!controls.hasNewCracker, "there is no button without crackers")
        controls.began(ObjectIdentifier(touch), at: layout.crackerCenter, in: layout, hasCracker: true)
        #expect(controls.hasNewCracker && controls.isCrackerHeld)
        controls.wereRead()
        #expect(!controls.hasNewCracker && controls.isCrackerHeld)
        controls.ended(ObjectIdentifier(touch))
        #expect(!controls.isCrackerHeld)
    }

    @Test(arguments: [CGSize(width: 440, height: 956), CGSize(width: 956, height: 440), CGSize(width: 466, height: 678), CGSize(width: 669, height: 951), CGSize(width: 1032, height: 1376), CGSize(width: 1194, height: 834)], [false, true])
    func everyButtonIsWhereItIsDrawn(size: CGSize, left: Bool) {
        let layout = ScreenLayout(size: size, insets: .init(bottom: 21), jumpOnLeft: left), screen = CGRect(origin: .zero, size: size)
        for (button, center, radius) in [(ScreenLayout.Button.jump, layout.jumpCenter, ScreenLayout.jumpRadius),
                                         (.tool, layout.toolCenter, ScreenLayout.toolRadius), (.pickaxe, layout.pickaxeCenter, ScreenLayout.toolRadius),
                                         (.cracker, layout.crackerCenter, ScreenLayout.toolRadius)] {
            #expect(screen.contains(CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)))
            for angle in stride(from: 0, to: 2 * CGFloat.pi, by: 0.4) {
                #expect(layout.button(at: CGPoint(x: center.x + cos(angle) * (radius - 1), y: center.y + sin(angle) * (radius - 1)), hasTool: true, hasCracker: true) == button)
            }
        }
        #expect(layout.button(at: CGPoint(x: size.width / 2, y: size.height / 2), hasTool: true, hasCracker: true) == nil)
        // A word at the edge of the picture gives way to all of them, and stays on the screen.
        let word = CGSize(width: 96, height: 44)
        for x in [58, size.width - 58] { for y in stride(from: 32, to: size.height - 32, by: 9) {
            let place = layout.clearOfButtons(CGPoint(x: x, y: y), word, hasTool: true, hasCracker: true)
            let box = CGRect(x: place.x - 48, y: place.y - 22, width: word.width, height: word.height)
            #expect(screen.contains(box) && place.y <= y)
            for (center, radius) in [(layout.jumpCenter, ScreenLayout.jumpRadius), (layout.toolCenter, ScreenLayout.toolRadius), (layout.pickaxeCenter, ScreenLayout.toolRadius), (layout.crackerCenter, ScreenLayout.toolRadius)] {
                let away = CGPoint(x: max(abs(place.x - center.x) - 48, 0), y: max(abs(place.y - center.y) - 22, 0))
                #expect(hypot(away.x, away.y) >= radius - 0.01, "\(size) \(place)")
            }
        } }
    }

    @Test func graphicsGoDownAtOnceAndComeBackSlowly() {
        var judge = GraphicsJudge(isFast: true)
        #expect(judge.level == .high)
        judge.update(at: 0, heat: .fair, savesPower: false)
        #expect(judge.level == .high)
        judge.update(at: 3, heat: .serious, savesPower: false)
        #expect(judge.level == .medium)
        judge.update(at: 6, heat: .critical, savesPower: false)
        #expect(judge.level == .low)
        // Heat that comes and goes changes nothing until it has stayed away.
        for time in stride(from: 9.0, to: 600, by: 3) { judge.update(at: time, heat: Int(time / 30) % 3 == 1 ? .critical : .fair, savesPower: false) }
        #expect(judge.level == .low)
        for time in stride(from: 600.0, to: 600 + GraphicsJudge.patience, by: 3) { judge.update(at: time, heat: .fair, savesPower: false) }
        #expect(judge.level == .low)
        judge.update(at: 603 + GraphicsJudge.patience, heat: .fair, savesPower: false)
        #expect(judge.level == .high)
        judge.update(at: 1000, heat: .nominal, savesPower: true)
        #expect(judge.level == .low)
        // Without a fast screen it never goes higher than medium by itself.
        var slow = GraphicsJudge(isFast: false)
        for time in stride(from: 0.0, to: 900, by: 3) { slow.update(at: time, heat: .nominal, savesPower: false) }
        #expect(slow.level == .medium)
    }

    /// Whatever she carries and however large the letters are.
    @Test(arguments: [256, 296, 351, 416, 520, 700, 832, 1008] as [CGFloat], 0...5)
    func thePartsOfTheDisplayKeepApart(width: CGFloat, count: Int) {
        for plate in [90, 130, 190, 230] as [CGFloat] {
            let sizes = PlayArrangement.Sizes(health: CGSize(width: 136, height: 55), stores: CGSize(width: plate, height: 48), pause: CGSize(width: 44, height: 44),
                                              buttons: (0..<count).map { CGSize(width: 96 + CGFloat($0) * 14, height: 44) })
            let places = PlayArrangement.places(sizes, width: width)
            let boxes = zip([places.health, places.stores, places.pause] + places.buttons, [sizes.health, sizes.stores, sizes.pause] + sizes.buttons).map { CGRect(origin: $0, size: $1) }
            #expect(boxes.count == 3 + count)
            for (index, box) in boxes.enumerated() {
                #expect(box.minX >= -0.01 && box.maxX <= width + 0.01 || box.width * 2 + 8 > width, "\(width) \(count) \(plate) \(index)")
                #expect(box.minY >= 0 && box.maxY <= places.height)
                for other in boxes[..<index] { #expect(!box.insetBy(dx: 2, dy: 2).intersects(other), "\(width) \(count) \(plate) \(index)") }
            }
        }
    }

    @Test func thePickaxeSwingsWhileSheWalksAndJumps() {
        let left = Token(), jump = Token(), swing = Token()
        var controls = TouchControls()
        controls.began(ObjectIdentifier(left), at: CGPoint(x: 100, y: 500), in: layout)
        controls.began(ObjectIdentifier(jump), at: layout.jumpCenter, in: layout)
        controls.began(ObjectIdentifier(swing), at: layout.pickaxeCenter, in: layout)
        #expect(controls.stick != nil && controls.isJumpHeld && controls.isPickaxeHeld)
        controls.wereRead()
        controls.ended(ObjectIdentifier(swing))
        #expect(controls.isJumpHeld && !controls.isPickaxeHeld)
        // A tap between two frames counts as well.
        controls.began(ObjectIdentifier(swing), at: layout.pickaxeCenter, in: layout)
        controls.ended(ObjectIdentifier(swing))
        #expect(controls.isPickaxeHeld)
        controls.wereRead()
        #expect(!controls.isPickaxeHeld)
    }

    @Test func aTapBetweenTwoFramesStillJumps() {
        let touch = Token()
        var controls = TouchControls()
        controls.began(ObjectIdentifier(touch), at: layout.jumpCenter, in: layout)
        controls.ended(ObjectIdentifier(touch))
        #expect(controls.isJumpHeld)
        controls.wereRead()
        #expect(!controls.isJumpHeld)
    }

    @Test func vectorNeverExceedsOne() {
        let touch = Token()
        var controls = TouchControls()
        controls.began(ObjectIdentifier(touch), at: CGPoint(x: 100, y: 600), in: layout)
        controls.moved(ObjectIdentifier(touch), to: CGPoint(x: -300, y: 100))
        #expect(simd_length(controls.vector) <= 1.0001)
        #expect(controls.vector.x < 0 && controls.vector.y < 0)
    }

    @Test func rightSideDoesNotRaiseTheStick() {
        let touch = Token()
        var controls = TouchControls()
        controls.began(ObjectIdentifier(touch), at: CGPoint(x: 300, y: 200), in: layout)
        #expect(controls.stick == nil && !controls.isJumpHeld)
    }
}

struct FixedStepLoopTests {
    /// Steps run over `seconds` of frames, starting from an already started loop.
    private func run(_ loop: inout FixedStepLoop, from start: Double, seconds: Double, fps: Double) -> Int {
        (1...Int(seconds * fps)).reduce(0) { $0 + loop.advance(to: start + Double($1) / fps) }
    }

    @Test(arguments: [60.0, 90, 120]) func alwaysRuns120StepsASecond(fps: Double) {
        var loop = FixedStepLoop()
        _ = loop.advance(to: 10)
        #expect(abs(run(&loop, from: 10, seconds: 2, fps: fps) - 240) <= 1)
    }

    @Test func freezesUntilTheSizeIsStable() {
        var loop = FixedStepLoop()
        _ = loop.advance(to: 10)
        loop.layoutChanged(at: 10)
        loop.layoutChanged(at: 10.1)
        #expect(loop.advance(to: 10.3) == 0)
        #expect(loop.isFrozen(at: 10.34))
        // Resumes from 10.35 without catching up on the frozen time.
        #expect(loop.advance(to: 10.375) == 3)
    }

    @Test func slowerPlayRunsFewerSteps() {
        var loop = FixedStepLoop()
        _ = loop.advance(to: 10)
        let steps = (1...240).reduce(0) { $0 + loop.advance(to: 10 + Double($1) / 120, speed: 0.7) }
        #expect(abs(steps - 168) <= 1)
    }

    @Test func aLongStallIsDropped() {
        var loop = FixedStepLoop()
        _ = loop.advance(to: 10)
        #expect(loop.advance(to: 60) == 12)
    }
}
