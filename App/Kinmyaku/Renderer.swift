import Metal
import QuartzCore
import simd

/// Must match `Uniforms` in Shaders.metal.
struct Uniforms {
    var play: SIMD4<Float>
    var control: SIMD4<Float>
    /// Base x, y then knob x, y.
    var stick: SIMD4<Float>
    /// Centre x, y, radius, then 1 while held.
    var jump: SIMD4<Float>
    var camera: SIMD2<Float>
    var marker: SIMD2<Float>
    var scale: Float
    var tile: Float
    var stickVisible: Float
    var split: Float
}

@MainActor
final class Renderer {
    private let queue: any MTLCommandQueue
    private let pipeline: any MTLRenderPipelineState

    init(layer: CAMetalLayer) {
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue(),
              let library = device.makeDefaultLibrary()
        else { fatalError("Metal is not available") }
        layer.device = device
        layer.pixelFormat = .bgra8Unorm
        layer.framebufferOnly = true
        self.queue = queue

        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library.makeFunction(name: "fullScreenVertex")
        descriptor.fragmentFunction = library.makeFunction(name: "placeholderFragment")
        descriptor.colorAttachments[0].pixelFormat = layer.pixelFormat
        do {
            pipeline = try device.makeRenderPipelineState(descriptor: descriptor)
        } catch {
            fatalError("Shader pipeline failed: \(error)")
        }
    }

    func draw(_ uniforms: Uniforms, to layer: CAMetalLayer) {
        guard let drawable = layer.nextDrawable(), let buffer = queue.makeCommandBuffer() else { return }
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = drawable.texture
        pass.colorAttachments[0].loadAction = .dontCare
        pass.colorAttachments[0].storeAction = .store
        guard let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { return }
        var uniforms = uniforms
        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
        buffer.present(drawable)
        buffer.commit()
    }
}
