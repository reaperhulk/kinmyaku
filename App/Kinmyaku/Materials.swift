import Accelerate
import CoreGraphics
import Foundation
import Scenery
import ImageIO
import Metal
import simd

/// Must match `MaterialInks` in Print.h.
struct MaterialInks {
    typealias Four = (SIMD4<Float>, SIMD4<Float>, SIMD4<Float>, SIMD4<Float>)
    var first: Four
    var second: Four
    var hasSecond: Float
    var glows: Float
    var tiles: Float
    var spare: Float = 0
}

/// The printed ground: one texture and a set of inks for each material in Assets/World/Ground.
struct Materials {
    private struct Entry: Decodable {
        let inks: [String]
        let second: [String]?
        let glow: Bool
        let tiles: Float
    }

    let inks: any MTLBuffer
    let textures: any MTLTexture
    let noise: any MTLTexture

    init(device: any MTLDevice, queue: any MTLCommandQueue) {
        let world = Bundle.main.url(forResource: "Assets", withExtension: nil)!.appending(path: "World")
        let ground = world.appending(path: "Ground")
        let entries: [String: Entry]
        do {
            entries = try JSONDecoder().decode([String: Entry].self,
                                               from: Data(contentsOf: ground.appending(path: "materials.json")))
        } catch {
            fatalError("Ground materials are missing: \(error)")
        }
        let list = GroundMaterial.names.map { name in
            let entry = entries[name]!
            return MaterialInks(
                first: Self.four(entry.inks), second: Self.four(entry.second ?? entry.inks),
                hasSecond: entry.second == nil ? 0 : 1, glows: entry.glow ? 1 : 0, tiles: entry.tiles)
        }
        inks = list.withUnsafeBytes { device.makeBuffer(bytes: $0.baseAddress!, length: $0.count)! }

        let files = GroundMaterial.names.map { ground.appending(path: "\($0).png") }
        textures = Self.texture(files.count, side: 1024, device, queue) { index, bytes in Pixels.read(files[index], side: 1024, into: bytes) }
        // The grain is a file of its own because iOS multiplies colours by alpha when it opens a PNG.
        noise = Self.texture(1, side: 512, device, queue) { _, bytes in
            Pixels.read(world.appending(path: "noise.png"), side: 512, into: bytes)
            Pixels.readAlpha(world.appending(path: "grain.png"), side: 512, into: bytes)
        }
    }

    private static func four(_ hex: [String]) -> MaterialInks.Four {
        let c = hex.map(SIMD4<Float>.init(hex:))
        return (c[0], c[1], c[2], c[3])
    }

    private static func texture(_ count: Int, side: Int, _ device: any MTLDevice, _ queue: any MTLCommandQueue,
                                fill: @Sendable (Int, UnsafeMutableRawBufferPointer) -> Void) -> any MTLTexture {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: side, height: side, mipmapped: true)
        if count > 1 {
            descriptor.textureType = .type2DArray
            descriptor.arrayLength = count
        }
        return TextureUpload.texture(descriptor, pieces: (0..<count).map { .init(slice: $0, width: side, rows: side) }, bytesPerPixel: 4, device, queue, fill: fill)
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
private enum Pixels {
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
