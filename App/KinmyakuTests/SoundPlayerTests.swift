import AVFoundation
import Scenery
import Testing
@testable import Kinmyaku

@MainActor
struct SoundPlayerTests {
    /// Every loop of the scenery starts when it is wanted and stops once it has faded.
    @Test func loopsOfThePlaceComeAndGo() async throws {
        let player = SoundPlayer()
        for name in SceneSounds.loops.sorted() {
            #expect(player.hasLoop(name), "\(name)")
            player.setScene([name: 0.5])
            for _ in 0..<20 { player.update(elapsed: 0.05) }
            #expect(player.sounding == [name])
            player.setScene([:])
            for _ in 0..<20 { player.update(elapsed: 0.05) }
            #expect(player.sounding.isEmpty, "\(name)")
        }
    }

    /// The credits change with their music, so it starts at the first bar, and again the next time. Everything else keeps to the beat.
    @Test func theCreditsStartTheirMusicFromTheBeginning() async throws {
        let player = SoundPlayer(), began = CACurrentMediaTime()
        try await Task.sleep(for: .seconds(2))
        for _ in 0..<2 {
            player.setMusic(["music_credits": 1, "music_village": 1], fade: 0.2)
            for _ in 0..<10 { player.update(elapsed: 0.05) }
            let credits = try #require(player.position(of: "music_credits")), village = try #require(player.position(of: "music_village"))
            // The other tests can hold this one up for minutes, and then the village has come round to its beginning by itself. The file is two seconds longer than its loop.
            let length = 120.0, off = abs((CACurrentMediaTime() - began - village).remainder(dividingBy: length))
            #expect(credits < 1 && off < 0.5, "credits \(credits), village \(village), off by \(off)")
            player.setMusic([:], fade: 0.2)
            for _ in 0..<10 { player.update(elapsed: 0.05) }
            #expect(player.sounding.isEmpty)
        }
    }

    /// A fade takes as long however low the music is set.
    @Test(arguments: [Float(1), 0.2]) func fadesTakeTheirTime(_ level: Float) {
        let player = SoundPlayer()
        player.musicLevel = level
        player.setMusic(["music_credits": 1], fade: 0.2)
        for _ in 0..<10 { player.update(elapsed: 0.05) }
        player.setMusic([:], fade: 2)
        for _ in 0..<35 { player.update(elapsed: 0.05) }
        #expect(player.sounding == ["music_credits"])
        for _ in 0..<7 { player.update(elapsed: 0.05) }
        #expect(player.sounding.isEmpty)
    }

    /// The same nodes as those of an effect, drawn into memory.
    private struct Voice {
        let engine = AVAudioEngine(), node = AVAudioPlayerNode(), speed = AVAudioUnitVarispeed()
        let mono = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 1)!, stereo = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2)!

        init() throws {
            try engine.enableManualRenderingMode(.offline, format: stereo, maximumFrameCount: 4096)
            engine.attach(node)
            engine.attach(speed)
            try engine.connectNode(node, to: speed, format: mono)
            try engine.connectNode(speed, to: engine.mainMixerNode, format: mono)
            try engine.start()
        }

        func play(_ seconds: Double, level: Float = 0.5) throws {
            let count = Int(seconds * 48_000), tone = AVAudioPCMBuffer(pcmFormat: mono, frameCapacity: AVAudioFrameCount(count))!
            tone.frameLength = AVAudioFrameCount(count)
            for index in 0..<count { tone.floatChannelData![0][index] = sin(Float(index) * 0.06) * level }
            node.scheduleBuffer(tone, at: nil, options: .interrupts)
            if !node.isPlaying { try node.playAudio() }
        }

        /// How much there is to hear on the left and on the right in the next `seconds`.
        func power(_ seconds: Double) throws -> SIMD2<Float> {
            let out = AVAudioPCMBuffer(pcmFormat: stereo, frameCapacity: 4096)!
            var power = SIMD2<Float>()
            for _ in 0..<Int(seconds * 48_000 / 4096) {
                #expect(try engine.renderOffline(4096, to: out) == .success)
                for index in 0..<Int(out.frameLength) { for ear in 0...1 { power[ear] += pow(out.floatChannelData![ear][index], 2) } }
            }
            return power
        }
    }

    /// The side is set on the player, before the node that changes the speed.
    @Test(arguments: [Float(-0.7), 0, 0.7]) func theSideReachesTheMixer(_ side: Float) throws {
        let voice = try Voice()
        voice.node.pan = side
        try voice.play(1)
        let power = try voice.power(0.5)
        #expect(power.max() > 1)
        #expect(side == 0 ? abs(power.x / power.y - 1) < 0.01 : (side < 0) == (power.x > power.y * 2))
    }

    /// An effect takes the place of another without a stop in between, and a voice that has fallen silent sounds again.
    @Test func aVoiceIsUsedAgain() throws {
        let voice = try Voice()
        try voice.play(3)
        #expect(try voice.power(0.5).x > 1)
        try voice.play(0.5, level: 0)
        _ = try voice.power(0.2)
        #expect(try voice.power(1.5).x < 0.01)
        try voice.play(1)
        #expect(try voice.power(0.5).x > 1)
    }
}
