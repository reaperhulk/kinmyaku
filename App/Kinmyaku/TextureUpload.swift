import Metal

/// Pictures as the graphics chip likes them best, at half the memory where it can.
enum TextureUpload {
    /// Fills the largest size of every slice and makes the smaller ones from it.
    static func texture(_ descriptor: MTLTextureDescriptor, _ slices: [[UInt8]], bytesPerPixel: Int,
                        _ device: any MTLDevice, _ queue: any MTLCommandQueue) -> any MTLTexture {
        descriptor.storageMode = .private
        if bytesPerPixel == 4, device.supportsFamily(.apple8) { descriptor.compressionType = .lossy }
        let texture = device.makeTexture(descriptor: descriptor)!
        let row = descriptor.width * bytesPerPixel, size = MTLSize(width: descriptor.width, height: descriptor.height, depth: 1)
        // One at a time, so that the copies on the way never take much memory.
        for (index, slice) in slices.enumerated() {
            let source = slice.withUnsafeBytes { device.makeBuffer(bytes: $0.baseAddress!, length: $0.count, options: .storageModeShared)! }
            let buffer = queue.makeCommandBuffer()!, blit = buffer.makeBlitCommandEncoder()!
            blit.copy(from: source, sourceOffset: 0, sourceBytesPerRow: row, sourceBytesPerImage: slice.count, sourceSize: size,
                      to: texture, destinationSlice: index, destinationLevel: 0, destinationOrigin: MTLOrigin(x: 0, y: 0, z: 0))
            if index == slices.count - 1, descriptor.mipmapLevelCount > 1 { blit.generateMipmaps(for: texture) }
            blit.endEncoding()
            buffer.commit()
        }
        return texture
    }
}
