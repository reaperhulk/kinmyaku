import Accelerate
import CoreGraphics
import Foundation
import ImageIO
import Metal
import simd

/// The noise that everything printed is made uneven with, and the grain of the paper.
enum Noise {
    static func texture(device: any MTLDevice, queue: any MTLCommandQueue) -> any MTLTexture {
        let world = Bundle.main.url(forResource: "Assets", withExtension: nil)!.appending(path: "World"), side = 512
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: side, height: side, mipmapped: true)
        return TextureUpload.texture(descriptor, pieces: [.init(width: side, rows: side)], bytesPerPixel: 4, device, queue) { _, bytes in
            Pixels.read(world.appending(path: "noise.png"), side: side, into: bytes)
            // The grain is a file of its own because iOS multiplies colours by alpha when it opens a PNG.
            Pixels.readAlpha(world.appending(path: "grain.png"), side: side, into: bytes)
        }
    }
}

extension SIMD4<Float> {
    /// An ink written as six digits, such as "14284a".
    init(hex: String) {
        let value = UInt32(hex, radix: 16)!
        self = SIMD4(Float(value >> 16 & 255), Float(value >> 8 & 255), Float(value & 255), 255) / 255
    }
}

/// The exact numbers in a PNG without alpha. Drawing it into a context would change them, and these are masks, not pictures.
enum Pixels {
    /// Fills `bytes` with four bytes for each pixel, the last of them 255. The picture is a square.
    static func read(_ url: URL, side: Int, into bytes: UnsafeMutableRawBufferPointer) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              image.bitsPerComponent == 8, let data = image.dataProvider?.data as Data?
        else { fatalError("Cannot read \(url.lastPathComponent)") }
        // iOS pads the three colours to four bytes; macOS doesn't.
        let padded = image.bitsPerPixel == 32
        precondition(image.alphaInfo == (padded ? .noneSkipLast : .none), "\(url.lastPathComponent) has alpha")
        precondition(image.width == side && image.height == side && bytes.count == side * side * 4, "\(url.lastPathComponent) has another size")
        // Calls for whole rows: a loop over the pixels takes many seconds in a debug build.
        data.withUnsafeBytes { from in
            var source = vImage_Buffer(data: UnsafeMutableRawPointer(mutating: from.baseAddress!), height: vImagePixelCount(side),
                                       width: vImagePixelCount(side), rowBytes: image.bytesPerRow)
            var target = vImage_Buffer(data: bytes.baseAddress!, height: vImagePixelCount(side), width: vImagePixelCount(side), rowBytes: side * 4)
            let flags = vImage_Flags(kvImageNoFlags)
            let error = padded
                ? vImageCopyBuffer(&source, &target, 4, flags)
                : vImageConvert_RGB888toRGBA8888(&source, nil, 255, &target, false, flags)
            precondition(error == kvImageNoError)
        }
    }

    /// Takes the alpha of every pixel from the red of a grey picture of the same size.
    static func readAlpha(_ url: URL, side: Int, into bytes: UnsafeMutableRawBufferPointer) {
        withUnsafeTemporaryAllocation(byteCount: bytes.count, alignment: 16) { grey in
            read(url, side: side, into: grey)
            var i = 0
            while i < bytes.count { bytes[i + 3] = grey[i]; i += 4 }
        }
    }
}
