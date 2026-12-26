import Metal
import Puppets
import QuartzCore
import Scenery
import simd

/// Must match `FrameUniforms` in Shaders.metal.
struct FrameUniforms {
    var play: SIMD4<Float>
    var panel = SIMD4(Palette.panel, 1)
    var size: SIMD2<Float>
    var camera: SIMD2<Float>
    var scale: Float
    var tile: Float
    var spare = SIMD2<Float>.zero
}

/// Must match `PrintUniforms` in Print.h.
struct PrintUniforms {
    var origin: SIMD2<Float>
    var camera: SIMD2<Float>
    var mapSize: SIMD2<Float>
    var pixel: Float
    var point: Float
    var time: Float
    var skyHeight: Float = 9
    var lampCount: Int32
    var spare: Int32 = 0

    init(_ frame: FrameUniforms, map: GroundMap, lamps: Int, time: Double) {
        point = 1 / frame.tile
        pixel = point / frame.scale
        camera = frame.camera
        origin = frame.camera - (SIMD2(frame.play.x, frame.play.y) + SIMD2(frame.play.z, frame.play.w) / 2) * point
        mapSize = SIMD2(Float(map.width), Float(map.height))
        self.time = Float(time.truncatingRemainder(dividingBy: 3600))
        lampCount = Int32(lamps)
    }
}

/// Everything needed to draw one frame.
struct Frame {
    var uniforms: FrameUniforms
    var map: GroundMap
    var lamps: [Lamp]
    /// Scenery, some of it in front of the player.
    var scenery: Scenery.Picture
    /// People and cats between the scenery behind and in front, farthest first.
    var figures: [Cast.Figure]
    var time: Double
}

/// Three passes: lamplight at a quarter of the size, the printed picture, then wear.
@MainActor
final class Renderer {
    private struct Targets {
        let light, samples, picture, sheet: any MTLTexture
    }

    private static let framesInFlight = 3
    private static let samples = 4
    /// Must match `partVertices` in Parts.h.
    private static let partVertices = 22

    private let device: any MTLDevice
    private let queue: any MTLCommandQueue
    private let grounds: Grounds
    private let noise: any MTLTexture
    private let parts: PartLibrary
    private let lightPipeline, mountainPipeline, partPipeline, figurePipeline, fadingFigurePipeline, waterPipeline: any MTLRenderPipelineState
    /// The play area that the sheet of paper was drawn for.
    private var sheetPlay: SIMD4<Float>?
    private let sheetPipeline, wearPipeline: any MTLRenderPipelineState
    private let inFlight = DispatchSemaphore(value: Renderer.framesInFlight)
    private var partBuffers: [(any MTLBuffer)?] = Array(repeating: nil, count: Renderer.framesInFlight)
    private var inkBuffers: [(any MTLBuffer)?] = Array(repeating: nil, count: Renderer.framesInFlight)
    private var cornerBuffers: [(any MTLBuffer)?] = Array(repeating: nil, count: Renderer.framesInFlight)
    private var orderBuffers: [(any MTLBuffer)?] = Array(repeating: nil, count: Renderer.framesInFlight)
    private let figureInks: any MTLBuffer
    private var maps: [(any MTLTexture)?] = Array(repeating: nil, count: Renderer.framesInFlight)
    /// What each of them holds.
    private var sentMaps: [[SIMD4<UInt8>]] = Array(repeating: [], count: Renderer.framesInFlight)
    private var frameIndex = 0
    private var targets: Targets?

    init(layer: CAMetalLayer) {
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue(),
              let library = device.makeDefaultLibrary()
        else { fatalError("Metal is not available") }
        layer.device = device
        layer.pixelFormat = .bgra8Unorm
        layer.framebufferOnly = true
        self.device = device
        self.queue = queue
        grounds = Grounds(device: device, queue: queue)
        noise = Noise.texture(device: device, queue: queue)
        parts = PartLibrary(device: device, queue: queue)

        // Looked up by the number of the ink.
        var inks = [SIMD4<Float>](repeating: .zero, count: Int(Ink.allCases.map(\.rawValue).max() ?? 0) + 1)
        for ink in Ink.allCases {
            let hex = ink.hex
            inks[Int(ink.rawValue)] = SIMD4(Float(hex >> 16 & 255), Float(hex >> 8 & 255), Float(hex & 255), 255) / 255
        }
        guard let figureInks = device.makeBuffer(bytes: inks, length: inks.count * MemoryLayout<SIMD4<Float>>.stride) else {
            fatalError("Out of graphics memory")
        }
        self.figureInks = figureInks

        func pipeline(_ vertex: String, _ fragment: String, format: MTLPixelFormat = .bgra8Unorm,
                      samples: Int = 1, blends: Bool = false, keepsWear: Bool = false, fades: Bool = false) -> any MTLRenderPipelineState {
            let descriptor = MTLRenderPipelineDescriptor()
            descriptor.label = fragment
            descriptor.vertexFunction = library.makeFunction(name: vertex)
            descriptor.fragmentFunction = library.makeFunction(name: fragment)
            descriptor.rasterSampleCount = samples
            let target = descriptor.colorAttachments[0]!
            target.pixelFormat = format
            if blends {
                target.isBlendingEnabled = true
                target.sourceRGBBlendFactor = .one
                target.sourceAlphaBlendFactor = .one
                target.destinationRGBBlendFactor = .oneMinusSourceAlpha
                target.destinationAlphaBlendFactor = .oneMinusSourceAlpha
            }
            // The whole figure fades by one amount, which each draw sets. Its alpha is wear.
            if fades {
                target.isBlendingEnabled = true
                target.sourceRGBBlendFactor = .blendAlpha
                target.sourceAlphaBlendFactor = .blendAlpha
                target.destinationRGBBlendFactor = .oneMinusBlendAlpha
                target.destinationAlphaBlendFactor = .oneMinusBlendAlpha
            }
            // The picture's alpha says how worn it is, and scenery is as worn as the rock behind it.
            if keepsWear { target.writeMask = [.red, .green, .blue] }
            do {
                return try device.makeRenderPipelineState(descriptor: descriptor)
            } catch {
                fatalError("Pipeline \(fragment) failed: \(error)")
            }
        }
        lightPipeline = pipeline("fullScreenVertex", "lightFragment", format: .rgba16Float)
        mountainPipeline = pipeline("fullScreenVertex", "mountainFragment", samples: Self.samples)
        partPipeline = pipeline("partVertex", "partFragment", samples: Self.samples, blends: true, keepsWear: true)
        figurePipeline = pipeline("figureVertex", "figureFragment", samples: Self.samples)
        fadingFigurePipeline = pipeline("figureVertex", "figureFragment", samples: Self.samples, fades: true)
        waterPipeline = pipeline("fullScreenVertex", "waterFragment", samples: Self.samples, blends: true, keepsWear: true)
        sheetPipeline = pipeline("fullScreenVertex", "sheetFragment", format: .rgba8Unorm)
        wearPipeline = pipeline("fullScreenVertex", "wearFragment")
    }

    /// Has the pictures for these places ready before they are needed, and lets go of the others.
    /// Loads in the background, but waits for the sets that are needed `now`, and for the ground if `groundsWait`.
    func prepare(_ sets: Set<SceneName>, _ near: GroundSet, now: Set<SceneName>, groundsWait: Bool) {
        parts.keep(sets, now: now)
        grounds.prepare(near, waits: groundsWait)
    }
    var areGroundsSettled: Bool { grounds.isSettled }
    func isReady(_ sets: Set<SceneName>) -> Bool { sets.allSatisfy { parts.pages($0) != nil } }

    /// How long the last frame waited for a picture to draw into.
    private(set) var pictureWait = 0.0

    func draw(_ frame: Frame, to layer: CAMetalLayer) {
        let asked = CACurrentMediaTime()
        #if DEBUG || MEASURE
        let next = Meters.waiting { layer.nextDrawable() }
        #else
        let next = layer.nextDrawable()
        #endif
        pictureWait = CACurrentMediaTime() - asked
        guard let drawable = next, let buffer = queue.makeCommandBuffer() else { return }
        #if DEBUG || MEASURE
        if Soak.current != nil {
            buffer.addCompletedHandler { Meters.note($0) }
            Meters.watch(drawable)
        }
        #endif
        encode(frame, into: drawable.texture, buffer)
        buffer.present(drawable)
        buffer.commit()
    }

    #if DEBUG || MEASURE
    /// The graphics memory of all pictures, in megabytes. The simulator reports none, so there it is what they would take without
    /// compression. A phone with an A15 or later keeps the coloured ones in half of that.
    var partNames: [String] { parts.names }
    var pictureMemory: (parts: Double, all: Double) {
        func size(_ textures: [any MTLTexture]) -> Double {
            textures.reduce(0) { sum, texture in
                if texture.allocatedSize > 0 { return sum + Double(texture.allocatedSize) }
                let bytes = switch texture.pixelFormat { case .r8Unorm: 1.0; case .rgba16Float: 8.0; default: 4.0 }
                let levels = (0..<texture.mipmapLevelCount).reduce(0) { $0 + pow(0.25, Double($1)) }
                return sum + Double(texture.width * texture.height * texture.arrayLength) * bytes * levels
            } / 1_048_576
        }
        let parts = size(parts.textures)
        return (parts, parts + size([grounds.texture, noise] + (targets.map { [$0.light, $0.picture, $0.sheet] } ?? []) + maps.compactMap { $0 }))
    }

    /// Draws into a texture and waits for it. Returns the seconds spent on writing the commands, and those the graphics chip was busy.
    func measure(_ frame: Frame, into texture: any MTLTexture) -> (encoding: Double, graphics: Double) {
        let start = CACurrentMediaTime()
        guard let buffer = queue.makeCommandBuffer() else { return (.nan, .nan) }
        encode(frame, into: texture, buffer)
        buffer.commit()
        let encoding = CACurrentMediaTime() - start
        buffer.waitUntilCompleted()
        return (encoding, buffer.status == .completed ? buffer.gpuEndTime - buffer.gpuStartTime : .nan)
    }
    #endif

    #if DEBUG || MEASURE
    /// What the lab leaves out.
    struct Layers: OptionSet {
        let rawValue: Int
        static let light = Layers(rawValue: 1), mountain = Layers(rawValue: 2), parts = Layers(rawValue: 4)
        static let figures = Layers(rawValue: 8), water = Layers(rawValue: 16), wear = Layers(rawValue: 32)
    }
    var off: Layers = []
    private var samples: (any MTLCounterSampleBuffer)?, sampled = 0

    /// Seconds a frame when each follows the last one at once.
    func repeated(_ frame: Frame, into texture: any MTLTexture, count: Int, last sampling: (any MTLCounterSampleBuffer)? = nil) -> Double {
        var last: (any MTLCommandBuffer)?
        let start = CACurrentMediaTime()
        for index in 0..<count {
            autoreleasepool {
                if index == count - 1 { (samples, sampled) = (sampling, 0) }
                let buffer = queue.makeCommandBuffer()!
                encode(frame, into: texture, buffer)
                buffer.commit()
                last = buffer
            }
        }
        last?.waitUntilCompleted()
        samples = nil
        return (CACurrentMediaTime() - start) / Double(count)
    }

    /// How long the graphics chip was at work on corners and on pixels in each pass, where it can tell.
    func passTimes(_ frame: Frame, into texture: any MTLTexture, after count: Int) -> String {
        guard device.supportsCounterSampling(.atStageBoundary), let set = device.counterSets?.first(where: { $0.name == MTLCommonCounterSet.timestamp.rawValue }) else { return "" }
        let descriptor = MTLCounterSampleBufferDescriptor()
        (descriptor.counterSet, descriptor.sampleCount, descriptor.storageMode) = (set, 12, .shared)
        guard let buffer = try? device.makeCounterSampleBuffer(descriptor: descriptor) else { return "" }
        var sums = [Double](repeating: 0, count: 6)
        for _ in 0..<5 {
            _ = repeated(frame, into: texture, count: count / 2 + 1, last: buffer)
            guard let data = try? buffer.resolveCounterRange(0..<12) else { return "" }
            data.withUnsafeBytes {
                let times = $0.bindMemory(to: MTLCounterResultTimestamp.self)
                for index in 0..<6 where times[index * 2 + 1].timestamp > times[index * 2].timestamp { sums[index] += Double(times[index * 2 + 1].timestamp - times[index * 2].timestamp) / 1e6 / 5 }
            }
        }
        return zip(["lamplight", "picture", "wear"], stride(from: 0, to: 6, by: 2)).map { String(format: "\($0) %.2f + %.2f", sums[$1], sums[$1 + 1]) }.joined(separator: ", ")
    }

    func copy(_ frame: Frame, _ texture: any MTLTexture, to memory: any MTLBuffer) {
        let buffer = queue.makeCommandBuffer()!
        encode(frame, into: texture, buffer)
        let blit = buffer.makeBlitCommandEncoder()!
        blit.copy(from: texture, sourceSlice: 0, sourceLevel: 0, sourceOrigin: MTLOrigin(x: 0, y: 0, z: 0),
                  sourceSize: MTLSize(width: texture.width, height: texture.height, depth: 1), to: memory, destinationOffset: 0,
                  destinationBytesPerRow: texture.width * 4, destinationBytesPerImage: texture.width * texture.height * 4)
        blit.endEncoding()
        buffer.commit()
        buffer.waitUntilCompleted()
    }

    private func isOn(_ layer: Layers) -> Bool { !off.contains(layer) }

    private func sample(_ descriptor: MTLRenderPassDescriptor) {
        guard let samples, sampled < 12 else { return }
        let attachment = descriptor.sampleBufferAttachments[0]!
        attachment.sampleBuffer = samples
        (attachment.startOfVertexSampleIndex, attachment.endOfVertexSampleIndex) = (sampled, sampled + 1)
        (attachment.startOfFragmentSampleIndex, attachment.endOfFragmentSampleIndex) = (sampled + 2, sampled + 3)
        sampled += 4
    }
    #else
    private struct Layers { static let light = Layers(), mountain = light, parts = light, figures = light, water = light, wear = light }
    private func isOn(_ layer: Layers) -> Bool { true }
    #endif

    private func encode(_ frame: Frame, into screen: any MTLTexture, _ buffer: any MTLCommandBuffer) {
        let targets = targets(width: screen.width, height: screen.height)
        grounds.require(frame.map.grounds)
        #if DEBUG || MEASURE
        Meters.waiting { inFlight.wait() }
        #else
        inFlight.wait()
        #endif
        buffer.addCompletedHandler { [inFlight] _ in inFlight.signal() }
        frameIndex = (frameIndex + 1) % Self.framesInFlight

        var uniforms = frame.uniforms
        var print = PrintUniforms(uniforms, map: frame.map, lamps: frame.lamps.count, time: frame.time)
        let map = upload(frame.map)

        func pass(_ target: any MTLTexture, resolve: (any MTLTexture)? = nil,
                  _ body: (any MTLRenderCommandEncoder) -> Void) {
            let descriptor = MTLRenderPassDescriptor()
            let attachment = descriptor.colorAttachments[0]!
            attachment.texture = target
            attachment.resolveTexture = resolve
            // Every pass covers the whole picture, so nothing needs clearing.
            attachment.loadAction = .dontCare
            attachment.storeAction = resolve == nil ? .store : .multisampleResolve
            #if DEBUG || MEASURE
            sample(descriptor)
            #endif
            guard let encoder = buffer.makeRenderCommandEncoder(descriptor: descriptor) else { return }
            encoder.setFragmentBytes(&print, length: MemoryLayout<PrintUniforms>.stride, index: 0)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<FrameUniforms>.stride, index: 2)
            frame.scenery.sky.values.withUnsafeBytes { encoder.setFragmentBytes($0.baseAddress!, length: $0.count, index: 4) }
            body(encoder)
            encoder.endEncoding()
        }

        if sheetPlay != uniforms.play {
            sheetPlay = uniforms.play
            pass(targets.sheet) { encoder in
                encoder.setRenderPipelineState(sheetPipeline)
                encoder.setFragmentTexture(noise, index: 2)
                encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            }
        }
        if isOn(.light) { pass(targets.light) { encoder in
            encoder.setRenderPipelineState(lightPipeline)
            frame.lamps.withUnsafeBytes { encoder.setFragmentBytes($0.baseAddress!, length: $0.count, index: 1) }
            encoder.setFragmentTexture(map, index: 0)
            encoder.setFragmentTexture(noise, index: 2)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        } }
        let inks = upload([grounds.inks], &inkBuffers)
        let instances = upload([frame.scenery.instances], &partBuffers)
        let corners = upload(frame.figures.map(\.mesh.vertices), &cornerBuffers)
        let order = upload(frame.figures.map(\.mesh.indices), &orderBuffers)
        pass(targets.samples, resolve: targets.picture) { encoder in
            encoder.setRenderPipelineState(mountainPipeline)
            encoder.setFragmentBuffer(inks, offset: 0, index: 1)
            encoder.setFragmentTexture(map, index: 0)
            encoder.setFragmentTexture(grounds.texture, index: 1)
            encoder.setFragmentTexture(noise, index: 2)
            encoder.setFragmentTexture(targets.light, index: 3)
            if isOn(.mountain) { encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3) }
            // Everything but the mountain stays inside the play area.
            let play = uniforms.play * uniforms.scale
            let low = SIMD2(play.x, play.y), high = simd_min(low + SIMD2(play.z, play.w), SIMD2(Float(screen.width), Float(screen.height)))
            let first = SIMD2<Int>(simd_max((low - 0.5).rounded(.up), .zero)), end = SIMD2<Int>((high - 0.5).rounded(.up))
            guard end.x > first.x, end.y > first.y else { return }
            encoder.setScissorRect(MTLScissorRect(x: first.x, y: first.y, width: end.x - first.x, height: end.y - first.y))
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<FrameUniforms>.stride, index: 1)
            if isOn(.parts) { drawParts(of: frame.scenery, inFront: false, instances, encoder) }
            if let corners, let order, isOn(.figures) {
                encoder.setVertexBuffer(corners, offset: 0, index: 0)
                encoder.setFragmentBuffer(figureInks, offset: 0, index: 1)
                var firstCorner = 0, firstIndex = 0
                for figure in frame.figures {
                    // Without fading, what is hidden behind a figure need not be printed.
                    encoder.setRenderPipelineState(figure.opacity < 1 ? fadingFigurePipeline : figurePipeline)
                    encoder.setBlendColor(red: 0, green: 0, blue: 0, alpha: figure.opacity)
                    for var isRim in [true, false] {
                        encoder.setVertexBytes(&isRim, length: 1, index: 2)
                        encoder.setFragmentBytes(&isRim, length: 1, index: 3)
                        encoder.drawIndexedPrimitives(
                            type: .triangle, indexCount: figure.mesh.indices.count, indexType: .uint16, indexBuffer: order,
                            indexBufferOffset: firstIndex * MemoryLayout<UInt16>.stride, instanceCount: 1,
                            baseVertex: firstCorner, baseInstance: 0)
                    }
                    firstCorner += figure.mesh.vertices.count
                    firstIndex += figure.mesh.indices.count
                }
            }
            if isOn(.parts) { drawParts(of: frame.scenery, inFront: true, instances, encoder) }
            if frame.map.hasWater, isOn(.water) {
                encoder.setRenderPipelineState(waterPipeline)
                encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            }
        }
        if isOn(.wear) { pass(screen) { encoder in
            encoder.setRenderPipelineState(wearPipeline)
            encoder.setFragmentTexture(targets.picture, index: 0)
            encoder.setFragmentTexture(targets.sheet, index: 1)
            encoder.setFragmentTexture(noise, index: 2)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        } }
    }

    private func drawParts(of scenery: Scenery.Picture, inFront: Bool, _ instances: (any MTLBuffer)?,
                           _ encoder: any MTLRenderCommandEncoder) {
        guard let instances else { return }
        encoder.setRenderPipelineState(partPipeline)
        encoder.setVertexBuffer(instances, offset: 0, index: 0)
        encoder.setFragmentBuffer(instances, offset: 0, index: 1)
        for batch in scenery.batches where batch.inFront == inFront {
            guard let pages = parts.pages(batch.set) else { continue }
            encoder.setVertexBuffer(pages.pieces, offset: 0, index: 2)
            encoder.setFragmentBuffer(pages.flowInks, offset: 0, index: 3)
            encoder.setFragmentTexture(pages.pages, index: 4)
            encoder.setFragmentTexture(pages.glows, index: 5)
            encoder.setFragmentTexture(pages.flow, index: 6)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: Self.partVertices,
                                   instanceCount: batch.range.count, baseInstance: batch.range.lowerBound)
        }
    }

    // MARK: Uploads. One copy for each frame in flight.

    /// The map with a border, so that the shaders never have to ask whether a tile is on it: open air above, and rock at each side.
    private func upload(_ map: GroundMap) -> any MTLTexture {
        let width = map.width + 2, height = map.height + 1
        if maps[frameIndex]?.width != width || maps[frameIndex]?.height != height {
            let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Uint, width: width, height: height, mipmapped: false)
            descriptor.storageMode = .shared
            maps[frameIndex] = device.makeTexture(descriptor: descriptor)
            sentMaps[frameIndex] = []
            let air = [SIMD4<UInt8>](repeating: .zero, count: width), rock = [SIMD4<UInt8>](repeating: SIMD4(255, 0, 0, 0), count: map.height)
            maps[frameIndex]?.replace(region: MTLRegionMake2D(0, 0, width, 1), mipmapLevel: 0, withBytes: air, bytesPerRow: width * 4)
            for x in [0, width - 1] { maps[frameIndex]?.replace(region: MTLRegionMake2D(x, 1, 1, map.height), mipmapLevel: 0, withBytes: rock, bytesPerRow: 4) }
        }
        guard let texture = maps[frameIndex] else { fatalError("Out of graphics memory") }
        // Mostly it is the same as before, and to compare it is far quicker than to copy it into a texture.
        let isSent = sentMaps[frameIndex].count == map.texels.count && map.texels.withUnsafeBytes { new in
            sentMaps[frameIndex].withUnsafeBytes { memcmp(new.baseAddress!, $0.baseAddress!, new.count) == 0 }
        }
        guard !isSent else { return texture }
        map.texels.withUnsafeBytes {
            texture.replace(region: MTLRegionMake2D(1, 1, map.width, map.height), mipmapLevel: 0,
                            withBytes: $0.baseAddress!, bytesPerRow: map.width * 4)
        }
        sentMaps[frameIndex] = map.texels
        return texture
    }

    /// Copies the lists one after another.
    private func upload<Item: BitwiseCopyable>(_ lists: [[Item]], _ buffers: inout [(any MTLBuffer)?]) -> (any MTLBuffer)? {
        let length = lists.reduce(0) { $0 + $1.count } * MemoryLayout<Item>.stride
        guard length > 0 else { return nil }
        if (buffers[frameIndex]?.length ?? 0) < length {
            buffers[frameIndex] = device.makeBuffer(length: length * 3 / 2, options: .storageModeShared)
        }
        guard let buffer = buffers[frameIndex] else { return nil }
        var place = buffer.contents()
        for list in lists where !list.isEmpty {
            list.withUnsafeBytes {
                place.copyMemory(from: $0.baseAddress!, byteCount: $0.count)
                place += $0.count
            }
        }
        return buffer
    }

    private func targets(width: Int, height: Int) -> Targets {
        if let targets, targets.picture.width == width, targets.picture.height == height { return targets }
        func texture(_ format: MTLPixelFormat, _ width: Int, _ height: Int, samples: Int = 1) -> any MTLTexture {
            let descriptor = MTLTextureDescriptor.texture2DDescriptor(
                pixelFormat: format, width: width, height: height, mipmapped: false)
            descriptor.usage = samples > 1 ? .renderTarget : [.renderTarget, .shaderRead]
            // The separate samples only ever live inside the graphics chip.
            descriptor.storageMode = samples > 1 ? .memoryless : .private
            descriptor.textureType = samples > 1 ? .type2DMultisample : .type2D
            descriptor.sampleCount = samples
            guard let texture = device.makeTexture(descriptor: descriptor) else {
                fatalError("Out of graphics memory")
            }
            return texture
        }
        let new = Targets(light: texture(.rgba16Float, (width + 3) / 4, (height + 3) / 4),
                          samples: texture(.bgra8Unorm, width, height, samples: Self.samples),
                          picture: texture(.bgra8Unorm, width, height), sheet: texture(.rgba8Unorm, width, height))
        (targets, sheetPlay) = (new, nil)
        return new
    }
}
