import Metal
import QuartzCore
import simd

/// Must match `FrameUniforms` in Shaders.metal.
struct FrameUniforms {
    var play: SIMD4<Float>
    /// Base x, y then knob x, y.
    var stick: SIMD4<Float>
    /// Centre x, y, radius, then 1 while held.
    var jump: SIMD4<Float>
    var darkness = SIMD4(Palette.darkness, 1)
    var lampLight = SIMD4(Palette.lampLight, 1)
    var panel = SIMD4(Palette.panel, 1)
    var size: SIMD2<Float>
    var camera: SIMD2<Float>
    var lamp: SIMD2<Float>
    var player: SIMD2<Float>
    var playerVelocity: SIMD2<Float>
    /// Seconds on screen. Keeps running in menus, so the world never stands still.
    var time: Float
    var lampRadius: Float
    var scale: Float
    var tile: Float
    var stickVisible: Float
}

/// Two passes: the world writes colour, surface direction, depth and a material number,
/// then the final step turns those into the picture.
@MainActor
final class Renderer {
    private struct Targets {
        let colour, direction, surface, depth: any MTLTexture
    }

    private static let framesInFlight = 3

    private let device: any MTLDevice
    private let queue: any MTLCommandQueue
    private let worldPipeline, finalPipeline, controlsPipeline: any MTLRenderPipelineState
    private let depthState: any MTLDepthStencilState
    private let inFlight = DispatchSemaphore(value: Renderer.framesInFlight)
    private var shapeBuffers: [(any MTLBuffer)?] = Array(repeating: nil, count: Renderer.framesInFlight)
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

        func pipeline(_ vertex: String, _ fragment: String,
                      _ configure: (MTLRenderPipelineDescriptor) -> Void) -> any MTLRenderPipelineState {
            let descriptor = MTLRenderPipelineDescriptor()
            descriptor.label = fragment
            descriptor.vertexFunction = library.makeFunction(name: vertex)
            descriptor.fragmentFunction = library.makeFunction(name: fragment)
            configure(descriptor)
            do {
                return try device.makeRenderPipelineState(descriptor: descriptor)
            } catch {
                fatalError("Pipeline \(fragment) failed: \(error)")
            }
        }
        worldPipeline = pipeline("worldVertex", "worldFragment") {
            $0.colorAttachments[0].pixelFormat = .bgra8Unorm
            $0.colorAttachments[1].pixelFormat = .rgba8Snorm
            $0.colorAttachments[2].pixelFormat = .r8Uint
            $0.depthAttachmentPixelFormat = .depth32Float
        }
        finalPipeline = pipeline("fullScreenVertex", "finalFragment") {
            $0.colorAttachments[0].pixelFormat = .bgra8Unorm
        }
        controlsPipeline = pipeline("fullScreenVertex", "controlsFragment") {
            let target = $0.colorAttachments[0]!
            target.pixelFormat = .bgra8Unorm
            target.isBlendingEnabled = true
            target.sourceRGBBlendFactor = .one
            target.sourceAlphaBlendFactor = .one
            target.destinationRGBBlendFactor = .oneMinusSourceAlpha
            target.destinationAlphaBlendFactor = .oneMinusSourceAlpha
        }
        let depth = MTLDepthStencilDescriptor()
        depth.depthCompareFunction = .lessEqual
        depth.isDepthWriteEnabled = true
        depthState = device.makeDepthStencilState(descriptor: depth)!
    }

    func draw(_ shapes: [Shape], _ uniforms: FrameUniforms, to layer: CAMetalLayer) {
        guard let drawable = layer.nextDrawable(), let buffer = queue.makeCommandBuffer() else { return }
        let targets = targets(width: drawable.texture.width, height: drawable.texture.height)
        inFlight.wait()
        buffer.addCompletedHandler { [inFlight] _ in inFlight.signal() }

        var uniforms = uniforms
        let length = MemoryLayout<FrameUniforms>.stride
        frameIndex = (frameIndex + 1) % Self.framesInFlight
        drawWorld(shapes, &uniforms, length, targets, buffer)

        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = drawable.texture
        pass.colorAttachments[0].loadAction = .dontCare
        pass.colorAttachments[0].storeAction = .store
        if let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) {
            encoder.setFragmentBytes(&uniforms, length: length, index: 0)
            encoder.setRenderPipelineState(finalPipeline)
            encoder.setFragmentTexture(targets.colour, index: 0)
            encoder.setFragmentTexture(targets.direction, index: 1)
            encoder.setFragmentTexture(targets.surface, index: 2)
            encoder.setFragmentTexture(targets.depth, index: 3)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            encoder.setRenderPipelineState(controlsPipeline)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            encoder.endEncoding()
        }
        buffer.present(drawable)
        buffer.commit()
    }

    private func drawWorld(_ shapes: [Shape], _ uniforms: inout FrameUniforms, _ length: Int,
                           _ targets: Targets, _ buffer: any MTLCommandBuffer) {
        let pass = MTLRenderPassDescriptor()
        for (index, texture) in [targets.colour, targets.direction, targets.surface].enumerated() {
            pass.colorAttachments[index].texture = texture
            pass.colorAttachments[index].loadAction = .clear
            pass.colorAttachments[index].storeAction = .store
        }
        let sky = SIMD3<Double>(Palette.sky)
        pass.colorAttachments[0].clearColor = MTLClearColor(red: sky.x, green: sky.y, blue: sky.z, alpha: 1)
        pass.colorAttachments[1].clearColor = MTLClearColor(red: 0, green: 0, blue: 1, alpha: 0)
        pass.colorAttachments[2].clearColor = MTLClearColor(red: Double(Surface.sky.rawValue), green: 0, blue: 0, alpha: 0)
        pass.depthAttachment.texture = targets.depth
        pass.depthAttachment.loadAction = .clear
        pass.depthAttachment.storeAction = .store
        pass.depthAttachment.clearDepth = 1
        guard let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { return }
        if let data = upload(shapes) {
            encoder.setRenderPipelineState(worldPipeline)
            encoder.setDepthStencilState(depthState)
            encoder.setVertexBuffer(data, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: length, index: 1)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4,
                                   instanceCount: shapes.count)
        }
        encoder.endEncoding()
    }

    private func upload(_ shapes: [Shape]) -> (any MTLBuffer)? {
        guard !shapes.isEmpty else { return nil }
        let length = shapes.count * MemoryLayout<Shape>.stride
        if (shapeBuffers[frameIndex]?.length ?? 0) < length {
            shapeBuffers[frameIndex] = device.makeBuffer(length: length * 3 / 2, options: .storageModeShared)
        }
        guard let buffer = shapeBuffers[frameIndex] else { return nil }
        shapes.withUnsafeBytes { buffer.contents().copyMemory(from: $0.baseAddress!, byteCount: length) }
        return buffer
    }

    private func targets(width: Int, height: Int) -> Targets {
        if let targets, targets.colour.width == width, targets.colour.height == height { return targets }
        func texture(_ format: MTLPixelFormat) -> any MTLTexture {
            let descriptor = MTLTextureDescriptor.texture2DDescriptor(
                pixelFormat: format, width: width, height: height, mipmapped: false)
            descriptor.usage = [.renderTarget, .shaderRead]
            descriptor.storageMode = .private
            guard let texture = device.makeTexture(descriptor: descriptor) else {
                fatalError("Out of graphics memory")
            }
            return texture
        }
        let new = Targets(colour: texture(.bgra8Unorm), direction: texture(.rgba8Snorm),
                          surface: texture(.r8Uint), depth: texture(.depth32Float))
        targets = new
        return new
    }
}
