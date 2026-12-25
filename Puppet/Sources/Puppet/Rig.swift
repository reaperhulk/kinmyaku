import Foundation

/// A character's bones, shapes and movements, as loaded from its file. The README describes the format.
public struct Rig: Sendable {
    public struct Part: Sendable {
        public let name: String
        public let color: String
        public let group: String?
        public let option: String?
        /// Positions of this part's vertices in the arrays that `Puppet` returns.
        public let vertices: Range<Int>
        /// Indices into the same arrays, three for each triangle.
        public let triangles: [Int]
        public let lines: [Line]
    }

    public struct Line: Sendable {
        public let points: [Int]
        public let closed: Bool
        public let width: Double
    }

    struct Bone: Sendable {
        let parent: Int?
        let x, y, angle, length: Double
        let restInverse: Transform
        let spring: Spring?
    }

    struct Spring: Sendable { let stiffness, damping, gravity, wind: Double }
    struct Weight: Sendable { let bone: Int; let amount: Double }

    public let unitsPerTile: Double
    public let parts: [Part]
    public let clips: [String: Clip]
    let bones: [Bone]
    let boneIndex: [String: Int]
    let rest: [Point]
    let weights: [[Weight]]
    let defaults: [String: String]

    public init(json: Data) throws {
        let file = try JSONDecoder().decode(File.self, from: json)
        guard file.unitsPerTile > 0 else { throw RigError("unitsPerTile must be positive") }
        unitsPerTile = file.unitsPerTile

        var springs: [String: Spring] = [:]
        for s in file.springs ?? [] {
            for name in s.bones {
                springs[name] = Spring(stiffness: s.stiffness, damping: s.damping, gravity: s.gravity ?? 0, wind: s.wind ?? 0)
            }
        }
        var bones: [Bone] = [], index: [String: Int] = [:], world: [Transform] = []
        for b in file.bones {
            guard index[b.name] == nil else { throw RigError("bone \(b.name) appears twice") }
            let parent = try b.parent.map { name in
                guard let i = index[name] else { throw RigError("bone \(b.name) comes before its parent \(name)") }
                return i
            }
            if springs[b.name] != nil, b.length <= 0 { throw RigError("spring bone \(b.name) needs a length") }
            let local = Transform(x: b.x, y: b.y, degrees: b.angle)
            world.append(parent.map { world[$0] * local } ?? local)
            index[b.name] = bones.count
            bones.append(Bone(
                parent: parent, x: b.x, y: b.y, angle: b.angle, length: b.length,
                restInverse: world.last!.inverse, spring: springs[b.name]))
        }
        for name in springs.keys where index[name] == nil { throw RigError("spring names unknown bone \(name)") }

        var parts: [Part] = [], rest: [Point] = [], weights: [[Weight]] = [], defaults: [String: String] = [:]
        for p in file.parts {
            let base = rest.count, count = p.vertices.count
            guard p.weights.count == count else { throw RigError("part \(p.name) needs one weight list per vertex") }
            guard p.triangles.count.isMultiple(of: 3), p.triangles.allSatisfy({ 0..<count ~= $0 }),
                  (p.lines ?? []).allSatisfy({ $0.points.allSatisfy { 0..<count ~= $0 } })
            else { throw RigError("part \(p.name) has a triangle or line outside its vertices") }
            guard (p.group == nil) == (p.option == nil) else { throw RigError("part \(p.name) needs both group and option") }
            for v in p.vertices {
                guard v.count == 2 else { throw RigError("part \(p.name) has a vertex that is not [x, y]") }
                rest.append(Point(v[0], v[1]))
            }
            for list in p.weights {
                let found = try list.map { w in
                    guard let bone = index[w.bone] else { throw RigError("part \(p.name) names unknown bone \(w.bone)") }
                    return Weight(bone: bone, amount: w.amount)
                }
                let total = found.reduce(0) { $0 + $1.amount }
                guard total > 0 else { throw RigError("part \(p.name) has a vertex with no weight") }
                weights.append(found.map { Weight(bone: $0.bone, amount: $0.amount / total) })
            }
            if let group = p.group, defaults[group] == nil { defaults[group] = p.option }
            parts.append(Part(
                name: p.name, color: p.color, group: p.group, option: p.option,
                vertices: base..<(base + count), triangles: p.triangles.map { $0 + base },
                lines: (p.lines ?? []).map {
                    Line(points: $0.points.map { $0 + base }, closed: $0.closed ?? false, width: $0.width ?? 1)
                }))
        }

        clips = try file.clips.mapValues { try Clip($0, bones: index) }
        self.bones = bones
        boneIndex = index
        self.parts = parts
        self.rest = rest
        self.weights = weights
        self.defaults = defaults
    }
}

public struct RigError: Error, CustomStringConvertible {
    public let description: String
    init(_ description: String) { self.description = description }
}

/// The file as written, before names are looked up.
struct File: Decodable {
    struct Bone: Decodable { let name: String; let parent: String?; let x, y, angle, length: Double }
    struct Line: Decodable { let points: [Int]; let closed: Bool?; let width: Double? }
    struct Spring: Decodable { let bones: [String]; let stiffness, damping: Double; let gravity, wind: Double? }
    struct Part: Decodable {
        let name, color: String
        let group, option: String?
        let vertices: [[Double]]
        let triangles: [Int]
        let weights: [[Weight]]
        let lines: [Line]?
    }
    struct Weight: Decodable {
        let bone: String, amount: Double
        init(from decoder: any Decoder) throws {
            var list = try decoder.unkeyedContainer()
            bone = try list.decode(String.self)
            amount = try list.decode(Double.self)
        }
    }
    struct Key<Value: Decodable>: Decodable {
        let time: Double, value: Value
        init(from decoder: any Decoder) throws {
            var list = try decoder.unkeyedContainer()
            time = try list.decode(Double.self)
            value = try list.decode(Value.self)
        }
    }
    struct Clip: Decodable {
        let duration: Double
        let loops: Bool?
        let bones: [String: [String: [Key<Double>]]]?
        let shows: [String: [Key<String>]]?
        let marks: [Key<String>]?
    }
    let unitsPerTile: Double
    let bones: [Bone]
    let parts: [Part]
    let springs: [Spring]?
    let clips: [String: Clip]
}
