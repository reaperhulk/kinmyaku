import CoreGraphics
import Foundation
import ImageIO
import Metal
import OSLog
import Scenery
import simd

/// Must match `FlowInks` in Parts.h.
struct FlowInks {
    var gap, band, third: SIMD4<Float>
    /// Place on the flow picture, from 0 to 1.
    var place: SIMD4<Float>
    /// Bands, speed, wobble, waves, then run and rough.
    var shape: SIMD4<Float>, more: SIMD4<Float>

    init(_ part: Part, _ size: [Float]) {
        let flow = part.running!, rect = part.flow!
        let inks = (flow.colors ?? ["1d3f68", "44708f", "93b0b0"]).map(SIMD4<Float>.init(hex:))
        (gap, band, third) = (inks[0], inks[1], inks[2])
        place = SIMD4(rect[0] / size[0], rect[1] / size[1], rect[2] / size[0], rect[3] / size[1])
        shape = SIMD4(flow.bands, flow.speed, flow.wobble ?? 0.22, flow.waves ?? 1.3)
        more = SIMD4(flow.run ?? 0.09, flow.rough ?? 0, 0, 0)
    }
}

/// The pictures of one set of parts, ready to draw.
struct PartPages: @unchecked Sendable {
    let pages, glows, flow: any MTLTexture
    let flowInks, pieces: any MTLBuffer

    /// Slow, so it runs away from the main thread once the game is going.
    init(_ set: SceneName, device: any MTLDevice, queue: any MTLCommandQueue) {
        let folder = Self.folder(set)
        let sheet = Self.sheet(set)
        pages = Self.texture("page", folder, sheet, isGrey: false, device, queue)
        glows = Self.texture("glow", folder, sheet, isGrey: true, device, queue)

        let hasFlow = !sheet.flows.isEmpty
        let width = hasFlow ? Int(sheet.flowSize[0]) : 1, height = hasFlow ? Int(sheet.flowSize[1]) : 1
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rg16Unorm, width: width, height: height, mipmapped: false)
        let flow = device.makeTexture(descriptor: descriptor)!
        if hasFlow {
            let data = try! Data(contentsOf: folder.appending(path: "flow.raw"))
            precondition(data.count == width * height * 4)
            data.withUnsafeBytes {
                flow.replace(region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0,
                             withBytes: $0.baseAddress!, bytesPerRow: width * 4)
            }
        }
        self.flow = flow
        flowInks = Self.buffer(sheet.flows.map { FlowInks($0, sheet.flowSize) }, device)
        pieces = Self.buffer(sheet.pieces, device)
    }

    private static func buffer<Item>(_ items: [Item], _ device: any MTLDevice) -> any MTLBuffer {
        let buffer = device.makeBuffer(length: max(items.count, 1) * MemoryLayout<Item>.stride)!
        items.withUnsafeBytes { if let start = $0.baseAddress { buffer.contents().copyMemory(from: start, byteCount: $0.count) } }
        return buffer
    }

    private static func folder(_ set: SceneName) -> URL {
        Bundle.main.url(forResource: "Assets", withExtension: nil)!.appending(path: "World/Parts/\(set.rawValue)")
    }

    static func sheet(_ set: SceneName) -> PartSheet {
        do {
            return try PartSheet(contentsOf: folder(set).appending(path: "parts.json"))
        } catch {
            fatalError("Parts of \(set.rawValue) are missing: \(error)")
        }
    }

    /// What each kind of ground breaks into.
    static func digging() -> [String: Debris] {
        let url = Bundle.main.url(forResource: "Assets", withExtension: nil)!.appending(path: "World/digging.json")
        do {
            return try JSONDecoder().decode([String: Debris].self, from: Data(contentsOf: url))
        } catch {
            fatalError("The pieces of the ground are missing: \(error)")
        }
    }

    /// The skies over the village.
    static func skies() -> Skies {
        let url = Bundle.main.url(forResource: "Assets", withExtension: nil)!.appending(path: "World/skies.json")
        do {
            return try JSONDecoder().decode(Skies.self, from: Data(contentsOf: url))
        } catch {
            fatalError("The skies are missing: \(error)")
        }
    }

    /// The first rows of a picture. Colours come out multiplied by alpha, which is what the blending expects.
    private static func read(_ url: URL, _ side: Int, rows: Int, isGrey: Bool, into pixels: UnsafeMutableRawBufferPointer) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil), image.width == side, image.height == side
        else { fatalError("Cannot read \(url.lastPathComponent)") }
        let bytes = isGrey ? 1 : 4
        // The picture's own colour space, so that no colour is converted.
        let context = CGContext(data: pixels.baseAddress, width: side, height: rows, bitsPerComponent: 8, bytesPerRow: side * bytes,
                                space: image.colorSpace!,
                                bitmapInfo: isGrey ? CGImageAlphaInfo.none.rawValue : CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setBlendMode(.copy)
        // Heights count from the bottom here, and what does not fit falls off below.
        context.draw(image, in: CGRect(x: 0, y: rows - side, width: side, height: side))
    }

    private static func texture(_ name: String, _ folder: URL, _ sheet: PartSheet, isGrey: Bool,
                                _ device: any MTLDevice, _ queue: any MTLCommandQueue) -> any MTLTexture {
        // The glow is drawn at half the size.
        let part = isGrey ? 2 : 1, side = Int(sheet.side) / part
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: isGrey ? .r8Unorm : .rgba8Unorm, width: side, height: sheet.height / part, mipmapped: true)
        // Parts sit close together on a page, and smaller copies would run into each other.
        descriptor.mipmapLevelCount = 3
        let pieces = sheet.strips.map { TextureUpload.Piece(top: $0.top / part, width: side, rows: $0.rows / part) }
        return TextureUpload.texture(descriptor, pieces: pieces, bytesPerPixel: isGrey ? 1 : 4, device, queue) { index, bytes in
            read(folder.appending(path: "\(name)_\(index).png"), side, rows: pieces[index].rows, isGrey: isGrey, into: bytes)
        }
    }
}

/// Holds the pictures of the places near the player and loads the next ones in the background.
@MainActor
final class PartLibrary {
    private let device: any MTLDevice
    private let queue: any MTLCommandQueue
    private var ready: [SceneName: PartPages] = [:]
    private var loading: Set<SceneName> = []
    private var wanted: Set<SceneName> = []
    /// Sets that nobody needs any more, and since when. Where she digs along the edge of a place, its pictures would come and go
    /// all the time, so they stay a little longer.
    private var leaving: [SceneName: ContinuousClock.Instant] = [:]
    private let patience: Duration
    private let log = Logger(subsystem: "com.reaperhulk.kinmyaku", category: "parts")

    init(device: any MTLDevice, queue: any MTLCommandQueue, patience: Duration = .seconds(6)) {
        self.device = device
        self.queue = queue
        self.patience = patience
    }

    func pages(_ set: SceneName) -> PartPages? { ready[set] }
    var names: [String] { ready.keys.map(\.rawValue).sorted() }
    var textures: [any MTLTexture] { ready.values.flatMap { [$0.pages, $0.glows, $0.flow] } }

    /// Waits for the sets that are needed `now`, and loads the others in the background.
    func keep(_ sets: Set<SceneName>, now: Set<SceneName>) {
        if !leaving.isEmpty {
            let clock = ContinuousClock.now
            for (set, since) in leaving where clock - since > patience {
                // Giving back so much memory takes a few milliseconds, which the main thread cannot spare.
                let old = ready[set]
                Task.detached(priority: .utility) { _ = old }
                (ready[set], leaving[set]) = (nil, nil)
                #if DEBUG || MEASURE
                Meters.happened("let go \(set.rawValue)")
                #endif
            }
        }
        guard sets != wanted || !now.isEmpty else { return }
        // Nothing is on screen yet the first time, so wait rather than show a bare mountain.
        let now = wanted.isEmpty ? sets : now
        wanted = sets
        for set in sets { leaving[set] = nil }
        for set in ready.keys where !sets.contains(set) && leaving[set] == nil { leaving[set] = .now }
        for set in sets where ready[set] == nil && (now.contains(set) || !loading.contains(set)) {
            if now.contains(set) { ready[set] = PartPages(set, device: device, queue: queue) } else { load(set) }
        }
    }

    private func load(_ set: SceneName) {
        loading.insert(set)
        let (device, queue) = (device, queue)
        Task {
            let start = ContinuousClock.now
            let pages = await Task.detached(priority: .userInitiated) { PartPages(set, device: device, queue: queue) }.value
            loading.remove(set)
            if ready[set] == nil {
                ready[set] = pages
                if !wanted.contains(set) { leaving[set] = .now }
            }
            #if DEBUG || MEASURE
            Meters.happened("loaded \(set.rawValue)")
            #endif
            log.info("loaded \(set.rawValue) in \(ContinuousClock.now - start)")
        }
    }
}
