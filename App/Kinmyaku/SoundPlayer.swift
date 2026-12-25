import AVFoundation
import OSLog

/// Plays the music and background loops of every place, the effects and two steady sounds.
/// If the sound files are missing the game runs silent.
@MainActor
final class SoundPlayer {
    private static let folder = "Assets/Sounds"

    private struct Voice {
        let node = AVAudioPlayerNode()
        let speed = AVAudioUnitVarispeed()
        var busyUntil = 0.0
    }

    enum Ambience: String, CaseIterable { case steam = "steam_loop", purr = "cat_purr_loop", water = "underwater", reel = "grapple_reel" }

    private let engine = AVAudioEngine()
    private let mono = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 1)!
    private let stereo = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2)!
    private let log = Logger(subsystem: "com.reaperhulk.kinmyaku", category: "sound")

    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private var monoVoices = (0..<12).map { _ in Voice() }
    private var stereoVoices = (0..<2).map { _ in Voice() }
    /// One long loop. Only the frames in `loop` repeat; the second on either side is padding.
    private struct Track {
        let node = AVAudioPlayerNode()
        let file: AVAudioFile
        let loop: Range<AVAudioFramePosition>
    }
    /// The music of every place, then the background sound of every place, in the order of `SoundMix.places`.
    private var tracks: [Track] = []
    private var ambience: [Ambience: AVAudioPlayerNode] = [:]
    /// Goes up when the loops restart, so late callbacks from the old run are ignored.
    private var musicRun = 0

    private var musicTarget = SoundMix.silent
    private var musicFade: Float = 3
    private var ambienceTarget: [Ambience: Float] = [:]

    init() {
        do {
            // Respects the silent switch and mixes with the player's own music.
            try AVAudioSession.sharedInstance().setCategory(.ambient)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            log.error("Audio session: \(error)")
        }
        loadEffects()
        do {
            try connect()
        } catch {
            log.error("Audio connections: \(error)")
        }
        // A new output, such as headphones, stops the engine. So does a phone call.
        for name in [Notification.Name.AVAudioEngineConfigurationChange,
                     AVAudioSession.resumptionRecommendationNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.start() }
            }
        }
        start()
    }

    // MARK: Setting up

    private func url(_ name: String, _ type: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: type, subdirectory: Self.folder)
    }

    private func loadEffects() {
        let urls = Bundle.main.urls(forResourcesWithExtension: "wav", subdirectory: Self.folder) ?? []
        if urls.isEmpty { log.error("No sound files in the app") }
        for url in urls {
            do {
                let file = try AVAudioFile(forReading: url)
                let name = url.deletingPathExtension().lastPathComponent
                // Steady sounds keep only the part that repeats.
                let range: Range<AVAudioFramePosition> = switch Ambience(rawValue: name) {
                case .steam: 48_000..<240_000
                case .purr: 48_000..<336_000
                case .water: 48_000..<528_000
                case .reel: 48_000..<144_000
                case nil: 0..<file.length
                }
                let count = AVAudioFrameCount(range.count)
                guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: count) else { continue }
                file.framePosition = range.lowerBound
                try file.read(into: buffer, frameCount: count)
                buffers[name] = buffer
            } catch {
                log.error("\(url.lastPathComponent): \(error)")
            }
        }
    }

    private func connect() throws {
        let mixer = engine.mainMixerNode
        for voice in monoVoices {
            engine.attach(voice.node)
            engine.attach(voice.speed)
            try engine.connectNode(voice.node, to: voice.speed, format: mono)
            try engine.connectNode(voice.speed, to: mixer, format: mono)
        }
        for voice in stereoVoices {
            engine.attach(voice.node)
            try engine.connectNode(voice.node, to: mixer, format: stereo)
        }
        for kind in Ambience.allCases {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            try engine.connectNode(node, to: mixer, format: mono)
            node.volume = 0
            ambience[kind] = node
        }
        let loops = try loopPoints()
        for name in SoundMix.places.map({ "music_\($0)" }) + SoundMix.places.map({ "ambient_\($0)" }) {
            guard let url = url(name, "m4a"), let loop = loops[name] else { throw CocoaError(.fileNoSuchFile) }
            let track = Track(file: try AVAudioFile(forReading: url), loop: loop)
            engine.attach(track.node)
            try engine.connectNode(track.node, to: mixer, format: track.file.processingFormat)
            track.node.volume = 0
            tracks.append(track)
        }
    }

    private func loopPoints() throws -> [String: Range<AVAudioFramePosition>] {
        struct Entry: Decodable { let name: String; let loop: [AVAudioFramePosition]? }
        guard let url = url("sounds", "json") else { throw CocoaError(.fileNoSuchFile) }
        let entries = try JSONDecoder().decode([Entry].self, from: Data(contentsOf: url))
        return entries.reduce(into: [:]) { loops, entry in
            if let loop = entry.loop, loop.count == 2 { loops[entry.name] = loop[0]..<loop[1] }
        }
    }

    /// Starts everything, or starts it again after a call, a new output or a spell in the background.
    private func start() {
        do {
            if !engine.isRunning { try engine.start() }
            for (kind, node) in ambience {
                guard let buffer = buffers[kind.rawValue] else { continue }
                node.stop()
                node.scheduleBuffer(buffer, at: nil, options: .loops)
                try node.playAudio()
            }
            musicRun += 1
            for index in tracks.indices {
                tracks[index].node.stop()
                queueLoop(index, run: musicRun)
                queueLoop(index, run: musicRun)
            }
            // One shared start time keeps all the music on the same beat.
            let begin = AVAudioTime(hostTime: mach_absolute_time() + AVAudioTime.hostTime(forSeconds: 0.2))
            for track in tracks { try track.node.playAudio(at: begin) }
        } catch {
            log.error("Audio engine: \(error)")
        }
    }

    func resume() {
        if !engine.isRunning { start() }
    }

    /// Two loops are always queued, played straight from the file. Decoded, each piece of music takes 45 MB.
    private func queueLoop(_ index: Int, run: Int) {
        let track = tracks[index]
        track.node.scheduleSegment(
            track.file, startingFrame: track.loop.lowerBound,
            frameCount: AVAudioFrameCount(track.loop.count), at: nil,
            completionCallbackType: .dataPlayedBack
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.musicRun == run else { return }
                self.queueLoop(index, run: run)
            }
        }
    }

    // MARK: Playing

    func play(_ name: String, varied: Bool = false) {
        guard engine.isRunning, let buffer = buffers[name] else { return }
        let rate: Float = varied ? .random(in: 0.96...1.04) : 1
        let seconds = Double(buffer.frameLength) / buffer.format.sampleRate / Double(rate)
        if buffer.format.channelCount == 1 {
            Self.play(buffer, rate, seconds, on: &monoVoices)
        } else {
            Self.play(buffer, rate, seconds, on: &stereoVoices)
        }
    }

    /// Uses the voice that has been free longest, or the one nearest its end.
    private static func play(_ buffer: AVAudioPCMBuffer, _ rate: Float, _ seconds: Double, on voices: inout [Voice]) {
        guard let index = voices.indices.min(by: { voices[$0].busyUntil < voices[$1].busyUntil }) else { return }
        voices[index].busyUntil = CACurrentMediaTime() + seconds
        voices[index].speed.rate = rate
        voices[index].node.stop()
        voices[index].node.scheduleBuffer(buffer, at: nil)
        // Fails only if the engine stopped a moment ago, and then silence is right.
        try? voices[index].node.playAudio()
    }

    /// One volume for each track: the music of every place, then its background sound.
    func setMusic(_ volumes: [Float], fade: Float) {
        musicTarget = volumes
        musicFade = fade
    }

    func setAmbience(_ kind: Ambience, _ volume: Float) { ambienceTarget[kind] = volume }

    /// Moves every volume a little towards its target. Call once a frame.
    func update(elapsed: Float) {
        for (index, track) in tracks.enumerated() {
            track.node.volume = Self.approach(track.node.volume, musicTarget[index], elapsed / musicFade)
        }
        for (kind, node) in ambience {
            node.volume = Self.approach(node.volume, ambienceTarget[kind] ?? 0, elapsed / 0.3)
        }
    }

    private static func approach(_ value: Float, _ target: Float, _ step: Float) -> Float {
        value + min(max(target - value, -step), step)
    }
}
