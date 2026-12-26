import CoreGraphics
import Foundation
import Metal
import Scenery
import simd

/// Must match `MaterialInks` in Print.h.
struct MaterialInks: BitwiseCopyable {
    typealias Four = (SIMD4<Float>, SIMD4<Float>, SIMD4<Float>, SIMD4<Float>)
    var first: Four
    var second: Four
    /// The distance behind an opening in this wall, at the top and the bottom of the screen.
    var far: (SIMD4<Float>, SIMD4<Float>)
    var hasSecond: Float
    var glows: Float
    var tiles: Float
    /// Which slice of the texture holds its picture.
    var slot: Float = 0
}

/// The printed ground: the inks of every material in Assets/World/Ground, and the pictures of those near the player.
/// One place needs fewer than half of them.
@MainActor
final class Grounds {
    /// No place shows more than 21, which GroundTests checks. A few more let the next ones in early.
    static let slots = 24
    private nonisolated static let side = 1024

    let texture: any MTLTexture
    /// One for each number in the ground map. A frame keeps its own copy, because the slots may change while it is being drawn.
    private(set) var inks: [MaterialInks]

    private let device: any MTLDevice
    private let queue: any MTLCommandQueue
    private let files: [URL]
    /// The material in each slot, and when it was last needed.
    private var held: [(material: Int, need: Int)?] = Array(repeating: nil, count: slots)
    private var loading: Set<Int> = []
    /// Read, and waiting for their turn. Each frame puts only one in its place, so that they do not hold it up together.
    private var arrived: [(material: Int, source: Source)] = []
    private var wanted = GroundSet(), shown = GroundSet()
    private var clock = 0

    private struct Entry: Decodable {
        let inks: [String]
        let second: [String]?
        /// Only walls have it.
        let far: [String]?
        let glow: Bool
        let tiles: Float
    }

    init(device: any MTLDevice, queue: any MTLCommandQueue) {
        (self.device, self.queue) = (device, queue)
        let ground = Bundle.main.url(forResource: "Assets", withExtension: nil)!.appending(path: "World/Ground")
        let entries: [String: Entry]
        do {
            entries = try JSONDecoder().decode([String: Entry].self, from: Data(contentsOf: ground.appending(path: "materials.json")))
        } catch {
            fatalError("Ground materials are missing: \(error)")
        }
        inks = GroundMaterial.names.map { name in
            let entry = entries[name]!
            return MaterialInks(first: Self.four(entry.inks), second: Self.four(entry.second ?? entry.inks),
                                far: (SIMD4(hex: entry.far?[0] ?? entry.inks[2]), SIMD4(hex: entry.far?[1] ?? entry.inks[2])),
                                hasSecond: entry.second == nil ? 0 : 1, glows: entry.glow ? 1 : 0, tiles: entry.tiles)
        }
        files = GroundMaterial.names.map { ground.appending(path: "\($0).png") }
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: Self.side, height: Self.side, mipmapped: true)
        descriptor.textureType = .type2DArray
        descriptor.arrayLength = Self.slots
        texture = TextureUpload.empty(descriptor, bytesPerPixel: 4, device)
    }

    private static func four(_ hex: [String]) -> MaterialInks.Four {
        let c = hex.map(SIMD4<Float>.init(hex:))
        return (c[0], c[1], c[2], c[3])
    }

    /// Loads what is near in the background, unless it `waits`.
    func prepare(_ near: GroundSet, waits: Bool) {
        placeNext()
        guard near != wanted else { return }
        let waits = waits || wanted == GroundSet()
        wanted = near
        if waits {
            // The place that was on the screen is gone, so its pictures may go too.
            shown = near
            return load(near.numbers.filter { !holds($0) })
        }
        for material in near.numbers where !holds(material) && !loading.contains(material) {
            loading.insert(material)
            let (file, device) = (files[material], device)
            Task {
                let source = await Task.detached(priority: .userInitiated) { Self.read(file, device) }.value
                arrived.append((material, source))
            }
        }
    }

    private func placeNext() {
        while !arrived.isEmpty {
            let (material, source) = arrived.removeFirst()
            loading.remove(material)
            // It may have been needed at once in the meantime, or she is somewhere else by now.
            guard wanted.contains(material), !holds(material) else { continue }
            return place(material, source.buffer)
        }
    }

    /// Makes sure that everything in the next picture is there. Nothing wrong may show for even one frame, so this waits for
    /// what is missing. That happens at the start and when she is suddenly somewhere else.
    func require(_ grounds: GroundSet) {
        clock += 1
        shown = grounds
        for index in held.indices { if let material = held[index]?.material, grounds.contains(material) { held[index]!.need = clock } }
        let missing = grounds.numbers.filter { !holds($0) }
        precondition(grounds.count <= Self.slots, "One place shows \(grounds.count) grounds")
        if !missing.isEmpty { load(missing) }
    }

    private func load(_ missing: [Int]) {
        nonisolated(unsafe) var sources: [Source?] = Array(repeating: nil, count: missing.count)
        let (files, device, lock) = (files, device, NSLock())
        DispatchQueue.concurrentPerform(iterations: missing.count) { index in
            let source = Self.read(files[missing[index]], device)
            lock.withLock { sources[index] = source }
        }
        for (material, source) in zip(missing, sources) { place(material, source!.buffer) }
        sources = []
    }

    func isReady(_ grounds: GroundSet) -> Bool { grounds.numbers.allSatisfy(holds) }
    /// Nothing is on its way any more. If two places need too many together, some of the next one are still missing.
    var isSettled: Bool { loading.isEmpty }

    private func holds(_ material: Int) -> Bool { held.contains { $0?.material == material } }

    private struct Source: @unchecked Sendable { let buffer: any MTLBuffer }

    private nonisolated static func read(_ file: URL, _ device: any MTLDevice) -> Source {
        TextureUpload.free.wait()
        defer { TextureUpload.free.signal() }
        return autoreleasepool {
            let length = side * side * 4, buffer = device.makeBuffer(length: length, options: .storageModeShared)!
            Pixels.read(file, side: side, into: UnsafeMutableRawBufferPointer(start: buffer.contents(), count: length))
            return Source(buffer: buffer)
        }
    }

    /// Puts a picture in the slot that has not been needed for longest. Frames already on their way are drawn before it is
    /// copied, and later ones know its new place.
    private func place(_ material: Int, _ source: any MTLBuffer) {
        func rank(_ slot: Int) -> (Int, Int) {
            guard let old = held[slot] else { return (0, 0) }
            return (shown.contains(old.material) ? 3 : wanted.contains(old.material) ? 2 : 1, old.need)
        }
        let slot = held.indices.min { rank($0) < rank($1) }!
        // Better to load it later than to lose something that is on the screen.
        guard rank(slot).0 < 3 else { return }
        guard let buffer = queue.makeCommandBuffer(), let blit = buffer.makeBlitCommandEncoder(),
              let slice = texture.makeTextureView(pixelFormat: texture.pixelFormat, textureType: .type2D,
                                                  levels: 0..<texture.mipmapLevelCount, slices: slot..<(slot + 1)) else { return }
        blit.copy(from: source, sourceOffset: 0, sourceBytesPerRow: Self.side * 4, sourceBytesPerImage: source.length,
                  sourceSize: MTLSize(width: Self.side, height: Self.side, depth: 1), to: slice, destinationSlice: 0, destinationLevel: 0,
                  destinationOrigin: MTLOrigin(x: 0, y: 0, z: 0))
        blit.generateMipmaps(for: slice)
        blit.endEncoding()
        buffer.commit()
        #if DEBUG || MEASURE
        Meters.happened("placed ground \(material)")
        #endif
        held[slot] = (material, shown.contains(material) ? clock : 0)
        inks[material].slot = Float(slot)
    }
}
