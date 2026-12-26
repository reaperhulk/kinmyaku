import AVFoundation
import Foundation
import OSLog
import Scenery

/// Plays the music and background loops of every place, the effects and two steady sounds.
/// Everything is only handed on here. Starting a sound can take 10 ms, which is longer than a frame.
@MainActor
final class SoundPlayer {
    private let queue = DispatchQueue(label: "sound", qos: .userInteractive)
    private let mixer: Mixer
    private let loops: Set<String>
    /// When the first bar began. Every track keeps to this beat, however late it joins.
    private let beginning = CACurrentMediaTime()

    private var music: [String: Float] = [:], scene: [String: Float] = [:], ambience: [Ambience: Float] = [:]
    private var musicFade: Float = 3
    private var space: Space?
    private var waiting: Float = 0
    /// From the settings, 0 to 1.
    var musicLevel: Float = 1
    var soundLevel: Float = 1

    enum Ambience: String, CaseIterable { case steam = "steam_loop", purr = "cat_purr_loop", water = "underwater", reel = "grapple_reel", slide = "wall_slide_loop", umbrella = "umbrella_glide_loop", rocket = "rocket_loop" }

    init() {
        let points = Mixer.loopPoints()
        loops = Set(points.keys)
        mixer = Mixer(queue, loops: points, beginning: beginning)
        // A new output, such as headphones, stops the engine. So does a phone call.
        for name in [Notification.Name.AVAudioEngineConfigurationChange, AVAudioSession.resumptionRecommendationNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { [queue, mixer] _ in queue.async { mixer.start() } }
        }
        queue.async { [mixer] in mixer.open() }
    }

    func resume() { queue.async { [mixer] in mixer.resume() } }
    func hasLoop(_ name: String) -> Bool { loops.contains(name) }
    /// Goes up every second time round, when a layer may change to its other piece.
    var musicRound: Int { Int((CACurrentMediaTime() - beginning) / 244) }
    /// The loops that can be heard now. Waits for everything that was asked for before.
    var sounding: Set<String> { queue.sync { [mixer] in mixer.sounding } }
    func position(of name: String) -> Double? { queue.sync { [mixer] in mixer.position(of: name) } }

    /// `side` goes from -1 on the left to 1 on the right.
    func play(_ name: String, varied: Bool = false, volume: Float = 1, side: Float = 0) {
        queue.async { [mixer, soundLevel] in mixer.play(name, varied: varied, volume: volume * soundLevel, side: side) }
    }

    /// Lets the long sounds that are playing now fade away.
    func hush(_ seconds: Double) { queue.async { [mixer] in mixer.hushing = Float(max(seconds, 0.05)) } }

    /// Volumes by file name. Tracks that are not named fall silent.
    func setMusic(_ volumes: [String: Float], fade: Float) { (music, musicFade) = (volumes, fade) }
    /// The loops of the things around her, by file name.
    func setScene(_ volumes: [String: Float]) { scene = volumes }
    func setAmbience(_ kind: Ambience, _ volume: Float) { ambience[kind] = volume }

    /// The cave around her, or nil in the open air.
    func setSpace(_ space: Space?) { self.space = space }

    /// Moves every volume a little towards its target. Call once a frame.
    func update(elapsed: Float) {
        waiting += elapsed
        guard waiting > 0.015 else { return }
        let targets = Mixer.Targets(music: music, scene: scene, ambience: ambience, space: space, musicFade: musicFade, musicLevel: musicLevel, soundLevel: soundLevel)
        queue.async { [mixer, waiting] in mixer.update(targets, elapsed: waiting) }
        waiting = 0
    }
}

/// The engine behind `SoundPlayer`. Only to be used on its queue. If the sound files are missing the game runs silent.
private final class Mixer: @unchecked Sendable {
    typealias Ambience = SoundPlayer.Ambience

    /// What the volumes move towards.
    struct Targets: Sendable {
        let music, scene: [String: Float]
        let ambience: [Ambience: Float]
        let space: Space?
        let musicFade, musicLevel, soundLevel: Float
    }

    private static let folder = "Assets/Sounds"
    private let queue: DispatchQueue

    private struct Voice {
        let node = AVAudioPlayerNode()
        let speed = AVAudioUnitVarispeed()
        var busyUntil = 0.0
    }

    private let engine = AVAudioEngine()
    private let mono = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 1)!
    private let stereo = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2)!
    private let log = Logger(subsystem: "com.reaperhulk.kinmyaku", category: "sound")

    private var buffers: [String: AVAudioPCMBuffer] = [:]
    /// The effects that were read when they were needed, the one played last at the end.
    private var recent: [String] = []
    private var recentBytes = 0
    private static let mostRecentBytes = 24_000_000
    private var monoVoices = (0..<12).map { _ in Voice() }
    private var stereoVoices = (0..<2).map { _ in Voice() }
    /// One long loop, played straight from its file. Only the frames in `loop` repeat; the second on either side is padding.
    private final class Track: @unchecked Sendable {
        let node = AVAudioPlayerNode()
        let file: AVAudioFile
        let loop: Range<AVAudioFramePosition>
        var isRunning = false
        /// Goes up at every start, so that late callbacks from the last run are ignored.
        var run = 0
        /// When a piece with a beginning of its own was started, until it falls silent.
        var began: Double?
        /// How far it has faded in, from 0 to 1, before the volume in her settings.
        var share: Float = 0
        init(file: AVAudioFile, loop: Range<AVAudioFramePosition>) { (self.file, self.loop) = (file, loop) }
    }
    /// The music and background sounds that have been heard so far, by file name. Only those with a volume run.
    private var tracks: [String: Track] = [:]
    private let loops: [String: Range<AVAudioFramePosition>]
    private let beginning: Double
    private var ambience: [Ambience: AVAudioPlayerNode] = [:]

    /// The effects meet here on their way through the cave.
    private let effects = AVAudioMixerNode()
    private let cave = AVAudioUnitReverb()
    private var space: Space?
    private var caveShare: Float = 0

    var hushing: Float?

    init(_ queue: DispatchQueue, loops: [String: Range<AVAudioFramePosition>], beginning: Double) {
        (self.queue, self.loops, self.beginning) = (queue, loops, beginning)
    }

    func open() {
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
        start()
    }

    // MARK: Setting up

    private static func url(_ name: String, _ type: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: type, subdirectory: folder)
    }

    /// Heard all the time, so they are read at launch. The rest are read when they are first played: together they would take 250 MB.
    /// Every layer has only a few of the many sounds of digging, and each of those is read in a moment.
    private static let common = ["step_", "landed_", "jumped_", "collected_", "clink_", "too_hard_", "menu_", "swing_", "strike_", "count_"] + Ambience.allCases.map(\.rawValue)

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
                case .slide: 48_000..<192_000
                case .umbrella, .rocket, nil: 0..<file.length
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
        engine.attach(effects)
        engine.attach(cave)
        try engine.connectNode(effects, to: cave, format: stereo)
        try engine.connectNode(cave, to: mixer, format: stereo)
        cave.wetDryMix = 0
        cave.bypass = true
        for voice in monoVoices {
            engine.attach(voice.node)
            engine.attach(voice.speed)
            try engine.connectNode(voice.node, to: voice.speed, format: mono)
            try engine.connectNode(voice.speed, to: effects, format: mono)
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
    }

    /// Opens a track the first time it is wanted.
    private func track(_ name: String) -> Track? {
        if let track = tracks[name] { return track }
        guard let url = Self.url(name, "m4a") ?? Self.url(name, "wav"), let loop = loops[name], let file = try? AVAudioFile(forReading: url) else { return nil }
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

    static func loopPoints() -> [String: Range<AVAudioFramePosition>] {
        struct Entry: Decodable { let name: String; let loop: [AVAudioFramePosition]? }
        guard let url = url("sounds", "json"), let data = try? Data(contentsOf: url), let entries = try? JSONDecoder().decode([Entry].self, from: data) else { return [:] }
        return entries.reduce(into: [:]) { loops, entry in
            if let loop = entry.loop, loop.count == 2 { loops[entry.name] = loop[0]..<loop[1] }
        }
    }

    /// Starts everything, or starts it again after a call, a new output or a spell in the background.
    func start() {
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

    /// The scene that this one goes with changes in time with it, so it starts at its first bar.
    private static let fromTheStart: Set<String> = ["music_credits"]

    /// Joins the music at the frame that the other tracks have reached.
    private func run(_ track: Track, _ name: String) {
        let start = CACurrentMediaTime() + 0.1
        if Self.fromTheStart.contains(name), track.began == nil { track.began = start }
        let rate = track.file.processingFormat.sampleRate, length = Int64(track.loop.count)
        let into = Int64((start - (track.began ?? beginning)) * rate) % length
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
        ) { [weak self, weak track, queue] _ in
            queue.async { [weak self, weak track] in
                guard let self, let track, track.run == run else { return }
                self.queueLoop(track, run: run)
            }
        }
    }

    /// The loops that can be heard now.
    var sounding: Set<String> { Set(tracks.filter { $0.value.isRunning && $0.value.node.volume > 0 }.keys) }

    /// How far into its loop a track is, in seconds. For tests.
    func position(of name: String) -> Double? {
        guard let track = tracks[name], track.isRunning else { return nil }
        let length = Double(track.loop.count) / track.file.processingFormat.sampleRate
        return (CACurrentMediaTime() - (track.began ?? beginning)).truncatingRemainder(dividingBy: length)
    }

    // MARK: Playing

    func play(_ name: String, varied: Bool, volume: Float, side: Float) {
        guard engine.isRunning else { return }
        if buffers[name] == nil, let url = Self.url(name, "wav") { load([url]) }
        guard let buffer = buffers[name] else { return }
        if !Self.common.contains(where: name.hasPrefix) {
            if let index = recent.firstIndex(of: name) { recent.remove(at: index) } else { recentBytes += Self.bytes(buffer) }
            recent.append(name)
            // A voice that still plays the oldest one keeps it until it is done.
            while recentBytes > Self.mostRecentBytes, recent.count > 1 { recentBytes -= buffers.removeValue(forKey: recent.removeFirst()).map(Self.bytes) ?? 0 }
        }
        let rate: Float = varied ? .random(in: 0.95...1.05) : 1
        let volume = varied ? volume * .random(in: 0.82...1) : volume
        let seconds = Double(buffer.frameLength) / buffer.format.sampleRate / Double(rate)
        if buffer.format.channelCount == 1 {
            Self.play(buffer, rate, volume, side, seconds, on: &monoVoices)
        } else {
            hushing = nil
            Self.play(buffer, rate, volume, side, seconds, on: &stereoVoices)
        }
    }

    private static func bytes(_ buffer: AVAudioPCMBuffer) -> Int { Int(buffer.frameLength) * Int(buffer.format.channelCount) * MemoryLayout<Float>.size }

    /// Uses the voice that has been free longest, or the one nearest its end.
    private static func play(_ buffer: AVAudioPCMBuffer, _ rate: Float, _ volume: Float, _ side: Float, _ seconds: Double, on voices: inout [Voice]) {
        guard let index = voices.indices.min(by: { voices[$0].busyUntil < voices[$1].busyUntil }) else { return }
        voices[index].busyUntil = CACurrentMediaTime() + seconds
        voices[index].speed.rate = rate
        voices[index].node.volume = volume
        voices[index].node.pan = side
        // Takes the place of what still plays. Stopping the node first would wait for the sound card each time.
        voices[index].node.scheduleBuffer(buffer, at: nil, options: .interrupts)
        // Fails only if the engine stopped a moment ago, and then silence is right.
        if !voices[index].node.isPlaying { try? voices[index].node.playAudio() }
    }

    private static func preset(_ space: Space) -> AVAudioUnitReverbPreset {
        switch space {
        case .burrow: .smallRoom
        case .iceHall: .largeRoom2
        case .tomb: .largeChamber
        case .redCave: .mediumChamber
        case .seaCave: .mediumHall
        case .hallOfGold: .cathedral
        }
    }

    /// One cave falls silent before the next one answers, because a change of room can be heard as a click.
    private func updateCave(_ wanted: Space?, elapsed: Float) {
        if space != wanted, caveShare == 0 {
            space = wanted
            if let wanted { cave.loadFactoryPreset(Self.preset(wanted)) }
        }
        let share = Self.approach(caveShare, space == wanted ? wanted?.share ?? 0 : 0, elapsed * 0.3)
        guard share != caveShare else { return }
        caveShare = share
        cave.wetDryMix = share * 100
        cave.bypass = share == 0
    }

    func update(_ targets: Targets, elapsed: Float) {
        updateCave(targets.space, elapsed: elapsed)
        for name in Set(targets.music.keys).union(targets.scene.keys).union(tracks.keys) {
            guard let track = track(name) else { continue }
            let isScene = SceneSounds.loops.contains(name)
            let target = (isScene ? targets.scene : targets.music)[name] ?? 0, level = name.hasPrefix("music_") ? targets.musicLevel : targets.soundLevel
            if target * level > 0, !track.isRunning, engine.isRunning { run(track, name) }
            track.share = Self.approach(track.share, target, elapsed / (isScene ? 0.8 : targets.musicFade))
            track.node.volume = track.share * level
            if target * level == 0, track.node.volume == 0, track.isRunning {
                track.isRunning = false
                track.began = nil
                track.run += 1
                track.node.stop()
            }
        }
        if let seconds = hushing {
            for voice in stereoVoices { voice.node.volume = Self.approach(voice.node.volume, 0, elapsed / seconds) }
            if stereoVoices.allSatisfy({ $0.node.volume == 0 }) { hushing = nil }
        }
        for (kind, node) in ambience {
            node.volume = Self.approach(node.volume, (targets.ambience[kind] ?? 0) * targets.soundLevel, elapsed / 0.3)
        }
    }

    private static func approach(_ value: Float, _ target: Float, _ step: Float) -> Float {
        value + min(max(target - value, -step), step)
    }
}
