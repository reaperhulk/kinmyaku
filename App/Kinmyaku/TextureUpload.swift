import Dispatch
import Metal

/// Pictures as the graphics chip likes them best, at half the memory where it can.
enum TextureUpload {
    /// Pictures on their way at any moment, in the whole game. Each needs a few times its own size until it has arrived.
    private static let lanes = 4
    private static let free = DispatchSemaphore(value: lanes)

    /// Fills the largest size of every slice and makes the smaller ones from it. `fill` writes one slice into memory that
    /// starts out with anything in it, and is called from several threads at once. Waits until everything has arrived.
    static func texture(_ descriptor: MTLTextureDescriptor, slices: Int, bytesPerPixel: Int, _ device: any MTLDevice, _ queue: any MTLCommandQueue,
                        fill: @Sendable (Int, UnsafeMutableRawBufferPointer) -> Void) -> any MTLTexture {
        descriptor.storageMode = .private
        if bytesPerPixel == 4, device.supportsFamily(.apple8) { descriptor.compressionType = .lossy }
        let texture = device.makeTexture(descriptor: descriptor)!
        let row = descriptor.width * bytesPerPixel, length = row * descriptor.height
        let size = MTLSize(width: descriptor.width, height: descriptor.height, depth: 1)
        nonisolated(unsafe) let (target, device, queue) = (texture, device, queue)

        DispatchQueue.concurrentPerform(iterations: slices) { index in
            free.wait()
            defer { free.signal() }
            // Everything on the way goes at once. At launch the main thread would keep it all until the first frame.
            autoreleasepool {
                let source = device.makeBuffer(length: length, options: .storageModeShared)!
                fill(index, UnsafeMutableRawBufferPointer(start: source.contents(), count: length))
                let buffer = queue.makeCommandBuffer()!, blit = buffer.makeBlitCommandEncoder()!
                blit.copy(from: source, sourceOffset: 0, sourceBytesPerRow: row, sourceBytesPerImage: length, sourceSize: size,
                          to: target, destinationSlice: index, destinationLevel: 0, destinationOrigin: MTLOrigin(x: 0, y: 0, z: 0))
                blit.endEncoding()
                buffer.commit()
                buffer.waitUntilCompleted()
            }
        }
        if descriptor.mipmapLevelCount > 1 {
            autoreleasepool {
                let buffer = queue.makeCommandBuffer()!, blit = buffer.makeBlitCommandEncoder()!
                blit.generateMipmaps(for: texture)
                blit.endEncoding()
                buffer.commit()
            }
        }
        return texture
    }
}
