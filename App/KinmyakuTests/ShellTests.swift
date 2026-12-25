import CoreGraphics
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
        #expect(!layout.jumpContains(layout.toolCenter) && layout.controlArea.contains(layout.toolCenter))
        controls.began(ObjectIdentifier(touch), at: layout.toolCenter, in: layout)
        #expect(!controls.isToolHeld)
        controls.began(ObjectIdentifier(touch), at: layout.toolCenter, in: layout, hasTool: true)
        controls.began(ObjectIdentifier(thumb), at: layout.jumpCenter, in: layout, hasTool: true)
        #expect(controls.isToolHeld && controls.isJumpHeld)
        controls.wereRead()
        controls.ended(ObjectIdentifier(touch))
        #expect(!controls.isToolHeld && controls.isJumpHeld)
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

    @Test func aLongStallIsDropped() {
        var loop = FixedStepLoop()
        _ = loop.advance(to: 10)
        #expect(loop.advance(to: 60) == 12)
    }
}
