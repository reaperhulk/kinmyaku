import AVFoundation
import OSLog
import Scenery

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
    /// The effects that were read when they were needed, the one played last at the end.
    private var recent: [String] = []
    private static let mostRecent = 40
    private var monoVoices = (0..<12).map { _ in Voice() }
    private var stereoVoices = (0..<2).map { _ in Voice() }
    /// One long loop, played straight from its file. Only the frames in `loop` repeat; the second on either side is padding.
    @MainActor private final class Track {
        let node = AVAudioPlayerNode()
        let file: AVAudioFile
        let loop: Range<AVAudioFramePosition>
        var isRunning = false
        /// Goes up at every start, so that late callbacks from the last run are ignored.
        var run = 0
        init(file: AVAudioFile, loop: Range<AVAudioFramePosition>) { (self.file, self.loop) = (file, loop) }
    }
    /// The music and background sounds that have been heard so far, by file name. Only those with a volume run.
    private var tracks: [String: Track] = [:]
    private var loops: [String: Range<AVAudioFramePosition>] = [:]
    /// When the first bar began. Every track keeps to this beat, however late it joins.
    private var beginning = CACurrentMediaTime()
    private var ambience: [Ambience: AVAudioPlayerNode] = [:]

    private var musicTarget: [String: Float] = [:]
    /// Loops of the things around her, by file name.
    private var sceneTarget: [String: Float] = [:]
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

    /// Heard all the time, so they are read at launch. The rest are read when they are first played: together they would take 180 MB.
    private static let common = ["hit_", "broke_", "step_", "landed_", "jumped_", "collected_", "too_hard_", "menu_"] + Ambience.allCases.map(\.rawValue)

    private func loadEffects() {
        let urls = Bundle.main.urls(forResourcesWithExtension: "wav", subdirectory: Self.folder) ?? []
        if urls.isEmpty { log.error("No sound files in the app") }
        load(urls.filter { url in Self.common.contains { url.lastPathComponent.hasPrefix($0) } })
    }

    private func load(_ urls: [URL]) {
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
        loops = try loopPoints()
    }

    /// Opens a track the first time it is wanted.
    private func track(_ name: String) -> Track? {
        if let track = tracks[name] { return track }
        guard let url = url(name, "m4a") ?? url(name, "wav"), let loop = loops[name], let file = try? AVAudioFile(forReading: url) else { return nil }
        let track = Track(file: file, loop: loop)
        engine.attach(track.node)
        do {
            try engine.connectNode(track.node, to: engine.mainMixerNode, format: file.processingFormat)
        } catch {
            log.error("\(name): \(error)")
            return nil
        }
        track.node.volume = 0
        tracks[name] = track
        return track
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
            // The loops start again by themselves, on the beat, as their volumes are next set.
            for track in tracks.values {
                track.isRunning = false
                track.run += 1
                track.node.stop()
            }
        } catch {
            log.error("Audio engine: \(error)")
        }
    }

    func resume() {
        if !engine.isRunning { start() }
    }

    /// Joins the music at the frame that the other tracks have reached.
    private func run(_ track: Track) {
        let start = CACurrentMediaTime() + 0.1
        let rate = track.file.processingFormat.sampleRate, length = Int64(track.loop.count)
        let into = Int64((start - beginning) * rate) % length
        track.run += 1
        track.node.stop()
        track.node.scheduleSegment(track.file, startingFrame: track.loop.lowerBound + into, frameCount: AVAudioFrameCount(length - into), at: nil)
        queueLoop(track, run: track.run)
        queueLoop(track, run: track.run)
        track.isRunning = (try? track.node.playAudio(at: AVAudioTime(hostTime: AVAudioTime.hostTime(forSeconds: start)))) != nil
    }

    /// Two loops are always queued. Decoded, each piece of music takes 45 MB.
    private func queueLoop(_ track: Track, run: Int) {
        track.node.scheduleSegment(
            track.file, startingFrame: track.loop.lowerBound,
            frameCount: AVAudioFrameCount(track.loop.count), at: nil,
            completionCallbackType: .dataPlayedBack
        ) { [weak self, weak track] _ in
            Task { @MainActor in
                guard let self, let track, track.run == run else { return }
                self.queueLoop(track, run: run)
            }
        }
    }

    /// Goes up every second time round, when a layer may change to its other piece.
    var musicRound: Int { Int((CACurrentMediaTime() - beginning) / 244) }

    /// From the settings, 0 to 1.
    var musicLevel: Float = 1
    var soundLevel: Float = 1

    /// The loops that can be heard now.
    var sounding: Set<String> { Set(tracks.filter { $0.value.isRunning && $0.value.node.volume > 0 }.keys) }

    func hasLoop(_ name: String) -> Bool { loops[name] != nil }

    /// Lets the long sounds that are playing now fade away.
    func hush(_ seconds: Double) { hushing = Float(max(seconds, 0.05)) }
    private var hushing: Float?

    // MARK: Playing

    /// `side` goes from -1 on the left to 1 on the right.
    func play(_ name: String, varied: Bool = false, volume: Float = 1, side: Float = 0) {
        guard engine.isRunning else { return }
        if buffers[name] == nil, let url = url(name, "wav") { load([url]) }
        guard let buffer = buffers[name] else { return }
        if !Self.common.contains(where: name.hasPrefix) {
            recent.removeAll { $0 == name }
            recent.append(name)
            // A voice that still plays the oldest one keeps it until it is done.
            if recent.count > Self.mostRecent { buffers[recent.removeFirst()] = nil }
        }
        let rate: Float = varied ? .random(in: 0.96...1.04) : 1
        let seconds = Double(buffer.frameLength) / buffer.format.sampleRate / Double(rate)
        if buffer.format.channelCount == 1 {
            Self.play(buffer, rate, volume * soundLevel, side, seconds, on: &monoVoices)
        } else {
            hushing = nil
            Self.play(buffer, rate, volume * soundLevel, side, seconds, on: &stereoVoices)
        }
    }

    /// Uses the voice that has been free longest, or the one nearest its end.
    private static func play(_ buffer: AVAudioPCMBuffer, _ rate: Float, _ volume: Float, _ side: Float, _ seconds: Double, on voices: inout [Voice]) {
        guard let index = voices.indices.min(by: { voices[$0].busyUntil < voices[$1].busyUntil }) else { return }
        voices[index].busyUntil = CACurrentMediaTime() + seconds
        voices[index].speed.rate = rate
        voices[index].node.stop()
        voices[index].node.volume = volume
        voices[index].node.pan = side
        voices[index].node.scheduleBuffer(buffer, at: nil)
        // Fails only if the engine stopped a moment ago, and then silence is right.
        try? voices[index].node.playAudio()
    }

    /// Volumes by file name. Tracks that are not named fall silent.
    func setMusic(_ volumes: [String: Float], fade: Float) {
        musicTarget = volumes
        musicFade = fade
    }

    /// The loops of the things around her, by file name.
    func setScene(_ volumes: [String: Float]) { sceneTarget = volumes }

    func setAmbience(_ kind: Ambience, _ volume: Float) { ambienceTarget[kind] = volume }

    /// Moves every volume a little towards its target. Call once a frame.
    func update(elapsed: Float) {
        for name in Set(musicTarget.keys).union(sceneTarget.keys).union(tracks.keys) {
            guard let track = track(name) else { continue }
            let isScene = SceneSounds.loops.contains(name)
            let target = ((isScene ? sceneTarget : musicTarget)[name] ?? 0) * (name.hasPrefix("music_") ? musicLevel : soundLevel)
            if target > 0, !track.isRunning, engine.isRunning { run(track) }
            track.node.volume = Self.approach(track.node.volume, target, elapsed / (isScene ? 0.8 : musicFade))
            if target == 0, track.node.volume == 0, track.isRunning {
                track.isRunning = false
                track.run += 1
                track.node.stop()
            }
        }
        if let seconds = hushing {
            for voice in stereoVoices { voice.node.volume = Self.approach(voice.node.volume, 0, elapsed / seconds) }
            if stereoVoices.allSatisfy({ $0.node.volume == 0 }) { hushing = nil }
        }
        for (kind, node) in ambience {
            node.volume = Self.approach(node.volume, (ambienceTarget[kind] ?? 0) * soundLevel, elapsed / 0.3)
        }
    }

    private static func approach(_ value: Float, _ target: Float, _ step: Float) -> Float {
        value + min(max(target - value, -step), step)
    }
}
