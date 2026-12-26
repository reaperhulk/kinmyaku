import Testing
@testable import Kinmyaku

struct PictureQueueTests {
    @Test func leavesOutOnePictureWhenEveryFrameWaits() {
        var queue = PictureQueue(), skipped: [Int] = []
        for frame in 0..<120 {
            if queue.skips(at: Double(frame) / 120) { skipped.append(frame) } else { queue.waited(skipped.isEmpty ? 0.006 : 0) }
        }
        #expect(skipped == [4])
    }

    @Test func leavesNothingOutForSingleWaits() {
        var queue = PictureQueue()
        for frame in 0..<1200 {
            let skips = queue.skips(at: Double(frame) / 120)
            #expect(!skips)
            queue.waited(frame % 4 == 0 ? 0 : 0.008)
        }
    }

    /// When the graphics chip itself is too slow, every frame waits whatever is left out.
    @Test func leavesOutTwoASecondAtMost() {
        var queue = PictureQueue(), skipped = 0
        for frame in 0..<1200 { if queue.skips(at: Double(frame) / 120) { skipped += 1 } else { queue.waited(0.012) } }
        #expect((15...21).contains(skipped))
    }
}
