import Foundation

/// One character being animated.
public struct Puppet: Sendable {
    private struct Playing: Sendable {
        let clip: String
        var time = 0.0
        var speed: Double
        /// 0 when the clip has just started, 1 when it is fully in.
        var weight: Double
        let fade: Double
        var leaving = false
    }
    private struct Swing: Sendable { var tip, velocity: Point }

    public let rig: Rig
    /// Where the feet are, in tiles.
    public var position = Point(0, 0)
    /// 1 when facing right, -1 when facing left.
    public var facing = 1.0
    /// Wind in tiles per second squared.
    public var wind = Point(0, 0)
    /// Extra turn for a bone in degrees, for looking around or aiming the pickaxe.
    public var adjustments: [String: Double] = [:]
    /// Every vertex in tiles, ready to draw. `Rig.Part` says which belong to it.
    public private(set) var vertices: [Point]

    private var layers: [Int: [Playing]] = [:]
    private var swings: [Swing?]
    private var bones: [Transform]

    public init(rig: Rig) {
        self.rig = rig
        vertices = rig.rest
        swings = Array(repeating: nil, count: rig.bones.count)
        bones = rig.bones.map { $0.restInverse.inverse }
        pose(0)
    }

    /// Starts a clip on a layer, fading from what was there. A clip that is already playing just carries on.
    public mutating func play(_ clip: String, layer: Int = 0, speed: Double = 1, fade: Double = 0.12, restart: Bool = false) {
        guard rig.clips[clip] != nil else { return }
        var list = layers[layer] ?? []
        if let last = list.last, last.clip == clip, !last.leaving, !restart {
            list[list.count - 1].speed = speed
        } else {
            list.append(Playing(clip: clip, speed: speed, weight: fade > 0 ? 0 : 1, fade: fade))
        }
        layers[layer] = list
    }

    /// Fades a layer out, handing its bones back to the layers below.
    public mutating func stop(layer: Int, fade: Double = 0.12) {
        guard let last = layers[layer]?.last, !last.leaving else { return }
        layers[layer] = [Playing(clip: last.clip, time: last.time, speed: last.speed, weight: last.weight, fade: fade, leaving: true)]
    }

    public func isPlaying(_ clip: String) -> Bool {
        layers.values.contains { $0.last.map { $0.clip == clip && !$0.leaving } ?? false }
    }

    /// Moves time on and returns the names of the marks that were passed.
    @discardableResult
    public mutating func update(_ dt: Double) -> [String] {
        var marks: [String] = []
        for (layer, list) in layers {
            var kept: [Playing] = []
            for (index, var p) in list.enumerated() {
                let clip = rig.clips[p.clip]!
                let before = p.time
                p.time += dt * p.speed
                if index == list.count - 1, !p.leaving {
                    marks += clip.marks.filter { mark in
                        mark.time >= before && mark.time < p.time
                            || clip.loops && mark.time + clip.duration >= before && mark.time + clip.duration < p.time
                    }.map(\.name)
                }
                if clip.loops { p.time = p.time.truncatingRemainder(dividingBy: clip.duration) }
                else if p.time >= clip.duration, layer > 0, !p.leaving, index == list.count - 1 {
                    // A finished one-off on an upper layer lets go by itself.
                    p.leaving = true
                }
                let change = p.fade > 0 ? dt / p.fade : 1
                p.weight = min(max(p.weight + (p.leaving ? -change : change), 0), 1)
                if p.leaving, p.weight == 0 { continue }
                if p.weight == 1, !p.leaving { kept = [] }
                kept.append(p)
            }
            layers[layer] = kept.isEmpty ? nil : kept
        }
        pose(dt)
        return marks
    }

    /// Whether to draw a part now, given the option its group is showing.
    public func isShown(_ part: Rig.Part) -> Bool {
        guard let group = part.group else { return true }
        for (_, list) in layers.sorted(by: { $0.key > $1.key }) {
            for p in list.reversed() where p.weight >= 0.5 {
                let clip = rig.clips[p.clip]!
                if let option = clip.option(group, at: min(p.time, clip.duration)) { return option == part.option }
            }
        }
        return rig.defaults[group] == part.option
    }

    /// Where a bone starts, in tiles. For the lantern's light and the pickaxe's sparks.
    public func location(of bone: String) -> Point? {
        rig.boneIndex[bone].map { toWorld(Point(bones[$0].tx, bones[$0].ty)) }
    }

    /// Lets swinging parts settle at once, for use after the character is moved to a new place.
    public mutating func settle() {
        swings = Array(repeating: nil, count: swings.count)
        pose(0)
    }

    // MARK: Posing

    private func toWorld(_ p: Point) -> Point {
        Point(position.x + p.x * facing / rig.unitsPerTile, position.y + p.y / rig.unitsPerTile)
    }

    private func toDrawing(_ p: Point) -> Point {
        Point((p.x - position.x) * rig.unitsPerTile / facing, (p.y - position.y) * rig.unitsPerTile)
    }

    private mutating func pose(_ dt: Double) {
        let channels = Clip.Channel.allCases
        var values = rig.bones.map { _ in channels.map(\.neutral) }
        for (_, list) in layers.sorted(by: { $0.key < $1.key }) {
            for p in list {
                let clip = rig.clips[p.clip]!
                let ease = p.weight * p.weight * (3 - 2 * p.weight)
                let time = min(p.time, clip.duration)
                var target: [Int: [Double]] = [:]
                for track in clip.tracks {
                    let channel = channels.firstIndex(of: track.channel)!
                    target[track.bone, default: channels.map(\.neutral)][channel] = clip.value(track, at: time)
                }
                // On the bottom layer, a bone the new clip leaves alone returns to rest.
                if p.clip == layers[0]?.last?.clip, list.count > 1 {
                    for bone in values.indices where target[bone] == nil { target[bone] = channels.map(\.neutral) }
                }
                for (bone, goal) in target {
                    for i in channels.indices { values[bone][i] += (goal[i] - values[bone][i]) * ease }
                }
            }
        }
        for (name, degrees) in adjustments { if let i = rig.boneIndex[name] { values[i][0] += degrees } }

        for (i, bone) in rig.bones.enumerated() {
            let v = values[i]
            let local = Transform(
                x: bone.x + v[1], y: bone.y + v[2], degrees: bone.angle + v[0], scaleX: v[3], scaleY: v[4])
            bones[i] = bone.parent.map { bones[$0] * local } ?? local
            if let spring = bone.spring { swing(i, spring, length: bone.length, dt) }
        }
        let skin = zip(bones, rig.bones).map { $0 * $1.restInverse }
        for i in rig.rest.indices {
            var sum = Point(0, 0)
            for w in rig.weights[i] {
                let p = skin[w.bone] * rig.rest[i]
                sum.x += p.x * w.amount
                sum.y += p.y * w.amount
            }
            vertices[i] = toWorld(sum)
        }
    }

    /// Lets the tip of a bone chase its posed place, so it lags, overshoots and settles.
    private mutating func swing(_ i: Int, _ spring: Rig.Spring, length: Double, _ dt: Double) {
        let base = toWorld(Point(bones[i].tx, bones[i].ty))
        let goal = toWorld(bones[i] * Point(length, 0))
        let reach = hypot(goal.x - base.x, goal.y - base.y)
        // A jump of several tiles is a lift ride or a new game, not a movement to lag behind.
        guard dt > 0, reach > 0, var s = swings[i], hypot(s.tip.x - base.x, s.tip.y - base.y) < reach + 2 else {
            if dt > 0 || swings[i] == nil { swings[i] = Swing(tip: goal, velocity: Point(0, 0)) }
            return
        }
        let steps = max(1, Int((min(dt, 0.1) * 240).rounded(.up)))
        let h = min(dt, 0.1) / Double(steps)
        for _ in 0..<steps {
            let old = s.tip
            let fall = spring.gravity / rig.unitsPerTile
            s.velocity.x += ((goal.x - s.tip.x) * spring.stiffness - s.velocity.x * spring.damping + wind.x * spring.wind) * h
            s.velocity.y += ((goal.y - s.tip.y) * spring.stiffness - s.velocity.y * spring.damping + wind.y * spring.wind + fall) * h
            var next = Point(s.tip.x + s.velocity.x * h, s.tip.y + s.velocity.y * h)
            let distance = hypot(next.x - base.x, next.y - base.y)
            if distance > 1e-9 {
                next = Point(base.x + (next.x - base.x) * reach / distance, base.y + (next.y - base.y) * reach / distance)
            } else {
                next = goal
            }
            s.tip = next
            s.velocity = Point((next.x - old.x) / h, (next.y - old.y) / h)
            let speed = hypot(s.velocity.x, s.velocity.y)
            if speed > 40 { s.velocity = Point(s.velocity.x * 40 / speed, s.velocity.y * 40 / speed) }
        }
        swings[i] = s
        let origin = Point(bones[i].tx, bones[i].ty)
        let (from, to) = (bones[i] * Point(length, 0), toDrawing(s.tip))
        bones[i].turn(by: atan2(to.y - origin.y, to.x - origin.x) - atan2(from.y - origin.y, from.x - origin.x))
    }
}
