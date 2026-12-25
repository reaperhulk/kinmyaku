import Dispatch
import Metal

/// Pictures as the graphics chip likes them best, at half the memory where it can.
enum TextureUpload {
    /// Pictures on their way at any moment, in the whole game. Each needs a few times its own size until it has arrived.
    private static let lanes = 4
    static let free = DispatchSemaphore(value: lanes)

    /// A part of one slice that comes from one file.
    struct Piece {
        var slice = 0, left = 0, top = 0
        let width: Int, rows: Int
    }

    static func empty(_ descriptor: MTLTextureDescriptor, bytesPerPixel: Int, _ device: any MTLDevice) -> any MTLTexture {
        descriptor.storageMode = .private
        if bytesPerPixel == 4, device.supportsFamily(.apple8) { descriptor.compressionType = .lossy }
        return device.makeTexture(descriptor: descriptor)!
    }

    /// Fills the largest size piece by piece and makes the smaller ones from it. `fill` writes one piece into memory that
    /// starts out with anything in it, and is called from several threads at once. Waits until everything has arrived.
    static func texture(_ descriptor: MTLTextureDescriptor, pieces: [Piece], bytesPerPixel: Int, _ device: any MTLDevice, _ queue: any MTLCommandQueue,
                        fill: @Sendable (Int, UnsafeMutableRawBufferPointer) -> Void) -> any MTLTexture {
        let texture = empty(descriptor, bytesPerPixel: bytesPerPixel, device)
        nonisolated(unsafe) let target = texture

        DispatchQueue.concurrentPerform(iterations: pieces.count) { index in
            let piece = pieces[index], row = piece.width * bytesPerPixel, length = row * piece.rows
            free.wait()
            defer { free.signal() }
            // Everything on the way goes at once. At launch the main thread would keep it all until the first frame.
            autoreleasepool {
                let source = device.makeBuffer(length: length, options: .storageModeShared)!
                fill(index, UnsafeMutableRawBufferPointer(start: source.contents(), count: length))
                let buffer = queue.makeCommandBuffer()!, blit = buffer.makeBlitCommandEncoder()!
                blit.copy(from: source, sourceOffset: 0, sourceBytesPerRow: row, sourceBytesPerImage: length,
                          sourceSize: MTLSize(width: piece.width, height: piece.rows, depth: 1),
                          to: target, destinationSlice: piece.slice, destinationLevel: 0, destinationOrigin: MTLOrigin(x: piece.left, y: piece.top, z: 0))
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
