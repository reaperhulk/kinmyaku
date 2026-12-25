/// One movement, such as a run or a blink.
public struct Clip: Sendable {
    enum Channel: String, CaseIterable, Sendable {
        case angle, x, y, scaleX, scaleY
        var neutral: Double { self == .scaleX || self == .scaleY ? 1 : 0 }
    }
    struct Track: Sendable { let bone: Int; let channel: Channel; let keys: [(time: Double, value: Double)] }

    public let duration: Double
    public let loops: Bool
    let tracks: [Track]
    let shows: [String: [(time: Double, option: String)]]
    let marks: [(time: Double, name: String)]

    init(_ file: File.Clip, bones: [String: Int]) throws {
        guard file.duration > 0 else { throw RigError("a clip needs a duration") }
        let duration = file.duration
        func check(_ times: [Double], _ name: String) throws {
            guard let last = times.last, times[0] >= 0, last <= duration, zip(times, times.dropFirst()).allSatisfy(<)
            else { throw RigError("keys for \(name) must be in order and inside the clip") }
        }
        var tracks: [Track] = []
        for (name, channels) in file.bones ?? [:] {
            guard let bone = bones[name] else { throw RigError("clip names unknown bone \(name)") }
            for (channelName, keys) in channels {
                guard let channel = Channel(rawValue: channelName) else { throw RigError("unknown movement \(channelName)") }
                try check(keys.map(\.time), name)
                tracks.append(Track(bone: bone, channel: channel, keys: keys.map { ($0.time, $0.value) }))
            }
        }
        for (group, keys) in file.shows ?? [:] { try check(keys.map(\.time), group) }
        self.duration = duration
        loops = file.loops ?? false
        self.tracks = tracks
        shows = (file.shows ?? [:]).mapValues { $0.map { ($0.time, $0.value) } }
        marks = (file.marks ?? []).map { ($0.time, $0.value) }
    }

    /// A curve through the keys that is smooth across the join of a loop.
    func value(_ track: Track, at time: Double) -> Double {
        let keys = track.keys, n = keys.count
        guard n > 1 else { return keys[0].value }
        func key(_ i: Int) -> (time: Double, value: Double) {
            if loops {
                let turn = (Double(i) / Double(n)).rounded(.down)
                let k = keys[i - Int(turn) * n]
                return (k.time + turn * duration, k.value)
            }
            return keys[min(max(i, 0), n - 1)]
        }
        let next = keys.firstIndex { $0.time > time } ?? n
        if !loops {
            if next == 0 { return keys[0].value }
            if next == n { return keys[n - 1].value }
        }
        let (a, b, c, d) = (key(next - 2), key(next - 1), key(next), key(next + 1))
        let span = c.time - b.time
        guard span > 0 else { return b.value }
        func slope(_ p: (time: Double, value: Double), _ q: (time: Double, value: Double)) -> Double {
            q.time > p.time ? (q.value - p.value) / (q.time - p.time) : 0
        }
        let t = (time - b.time) / span
        let (t2, t3) = (t * t, t * t * t)
        return (2 * t3 - 3 * t2 + 1) * b.value + (t3 - 2 * t2 + t) * span * slope(a, c)
            + (3 * t2 - 2 * t3) * c.value + (t3 - t2) * span * slope(b, d)
    }

    func option(_ group: String, at time: Double) -> String? {
        guard let keys = shows[group] else { return nil }
        return keys.last { $0.time <= time }?.option ?? (loops ? keys.last?.option : keys.first?.option)
    }
}
