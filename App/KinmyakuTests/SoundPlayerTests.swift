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

    /// The effects are built from a player and a node that changes the speed. The side is set on the player, before that node.
    @Test(arguments: [Float(-0.7), 0, 0.7]) func theSideReachesTheMixer(_ side: Float) throws {
        let engine = AVAudioEngine(), node = AVAudioPlayerNode(), speed = AVAudioUnitVarispeed()
        let mono = try #require(AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 1))
        let stereo = try #require(AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2))
        try engine.enableManualRenderingMode(.offline, format: stereo, maximumFrameCount: 4096)
        engine.attach(node)
        engine.attach(speed)
        try engine.connectNode(node, to: speed, format: mono)
        try engine.connectNode(speed, to: engine.mainMixerNode, format: mono)
        try engine.start()
        let tone = try #require(AVAudioPCMBuffer(pcmFormat: mono, frameCapacity: 48_000))
        tone.frameLength = 48_000
        for index in 0..<48_000 { tone.floatChannelData![0][index] = sin(Float(index) * 0.06) * 0.5 }
        node.pan = side
        node.scheduleBuffer(tone, at: nil)
        try node.playAudio()
        let out = try #require(AVAudioPCMBuffer(pcmFormat: stereo, frameCapacity: 4096))
        var power = SIMD2<Float>()
        for _ in 0..<6 {
            #expect(try engine.renderOffline(4096, to: out) == .success)
            for index in 0..<Int(out.frameLength) { for ear in 0...1 { power[ear] += pow(out.floatChannelData![ear][index], 2) } }
        }
        #expect(power.max() > 1)
        #expect(side == 0 ? abs(power.x / power.y - 1) < 0.01 : (side < 0) == (power.x > power.y * 2))
    }
}
