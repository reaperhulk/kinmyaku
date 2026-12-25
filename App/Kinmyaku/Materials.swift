import Accelerate
import CoreGraphics
import Foundation
import GameCore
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
    /// File names. A material's place here is its number in the ground map.
    static let names = [
        "soil", "clay", "stone", "hard", "wall1", "wall2",
        "snow", "ice", "basalt", "ember", "icewall", "basaltwall",
        "sand", "rose", "zellige", "rosewall", "tombwall", "seamrock",
    ]
    static func number(_ name: String) -> UInt8 { UInt8(names.firstIndex(of: name)!) }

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
        let list = Self.names.map { name in
            let entry = entries[name]!
            return MaterialInks(
                first: Self.four(entry.inks), second: Self.four(entry.second ?? entry.inks),
                hasSecond: entry.second == nil ? 0 : 1, glows: entry.glow ? 1 : 0, tiles: entry.tiles)
        }
        inks = list.withUnsafeBytes { device.makeBuffer(bytes: $0.baseAddress!, length: $0.count)! }

        let images = Self.names.map { Pixels(ground.appending(path: "\($0).png")) }
        textures = Self.texture(images, device)
        // The grain is a file of its own because iOS multiplies colours by alpha when it opens a PNG.
        var smooth = Pixels(world.appending(path: "noise.png"))
        smooth.setAlpha(from: Pixels(world.appending(path: "grain.png")))
        noise = Self.texture([smooth], device)

        let buffer = queue.makeCommandBuffer()!
        let blit = buffer.makeBlitCommandEncoder()!
        blit.generateMipmaps(for: textures)
        blit.generateMipmaps(for: noise)
        blit.endEncoding()
        buffer.commit()
    }

    private static func four(_ hex: [String]) -> MaterialInks.Four {
        let c = hex.map { text in
            let value = UInt32(text, radix: 16)!
            return SIMD4(Float(value >> 16 & 255), Float(value >> 8 & 255), Float(value & 255), 255) / 255
        }
        return (c[0], c[1], c[2], c[3])
    }

    private static func texture(_ images: [Pixels], _ device: any MTLDevice) -> any MTLTexture {
        let first = images[0]
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm, width: first.width, height: first.height, mipmapped: true)
        if images.count > 1 {
            descriptor.textureType = .type2DArray
            descriptor.arrayLength = images.count
        }
        let texture = device.makeTexture(descriptor: descriptor)!
        for (slice, image) in images.enumerated() {
            precondition(image.width == first.width && image.height == first.height)
            texture.replace(region: MTLRegionMake2D(0, 0, image.width, image.height), mipmapLevel: 0, slice: slice,
                            withBytes: image.bytes, bytesPerRow: image.width * 4, bytesPerImage: image.bytes.count)
        }
        return texture
    }
}

/// The exact numbers in a PNG without alpha. Drawing it into a context would change them, and these are masks, not pictures.
private struct Pixels {
    let width, height: Int
    var bytes: [UInt8]

    init(_ url: URL) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              image.bitsPerComponent == 8, let data = image.dataProvider?.data as Data?
        else { fatalError("Cannot read \(url.lastPathComponent)") }
        // iOS pads the three colours to four bytes; macOS doesn't.
        let padded = image.bitsPerPixel == 32
        precondition(image.alphaInfo == (padded ? .noneSkipLast : .none), "\(url.lastPathComponent) has alpha")
        width = image.width
        height = image.height
        bytes = [UInt8](repeating: 255, count: width * height * 4)
        let (columns, rows, stride) = (width, height, image.bytesPerRow)
        // Calls for whole rows: a loop over the pixels takes many seconds in a debug build.
        data.withUnsafeBytes { from in
            bytes.withUnsafeMutableBytes { to in
                var source = vImage_Buffer(data: UnsafeMutableRawPointer(mutating: from.baseAddress!),
                                           height: vImagePixelCount(rows), width: vImagePixelCount(columns), rowBytes: stride)
                var target = vImage_Buffer(data: to.baseAddress!, height: vImagePixelCount(rows),
                                           width: vImagePixelCount(columns), rowBytes: columns * 4)
                let flags = vImage_Flags(kvImageNoFlags)
                let error = padded
                    ? vImageCopyBuffer(&source, &target, 4, flags)
                    : vImageConvert_RGB888toRGBA8888(&source, nil, 255, &target, false, flags)
                precondition(error == kvImageNoError)
            }
        }
    }

    /// Takes the alpha of every pixel from the red of a grey picture of the same size.
    mutating func setAlpha(from grey: Pixels) {
        precondition(grey.width == width && grey.height == height)
        bytes.withUnsafeMutableBufferPointer { to in
            grey.bytes.withUnsafeBufferPointer { from in
                var i = 0
                while i < to.count { to[i + 3] = from[i]; i += 4 }
            }
        }
    }
}
