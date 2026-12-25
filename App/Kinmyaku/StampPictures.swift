import Scenery
import UIKit

/// Small pictures of the travel stamps, cut from their packed pages the first time the book is opened.
@MainActor
final class StampPictures {
    static let shared = StampPictures()
    private static let side: CGFloat = 220

    private var pictures: [String: UIImage]?

    subscript(name: String) -> UIImage? {
        if pictures == nil { pictures = Self.load() }
        return pictures?[name]
    }

    private static func load() -> [String: UIImage] {
        guard let folder = Bundle.main.url(forResource: "Assets/World/Parts/Stamps", withExtension: nil),
              let sheet = try? PartSheet(contentsOf: folder.appending(path: "parts.json")) else { return [:] }
        var pictures: [String: UIImage] = [:]
        for page in 0..<sheet.pages {
            guard let image = UIImage(contentsOfFile: folder.appending(path: "page_\(page).png").path)?.cgImage else { continue }
            for (name, part) in sheet.parts where part.page == page {
                let rect = CGRect(x: CGFloat(part.rect[0]), y: CGFloat(part.rect[1]), width: CGFloat(part.rect[2]), height: CGFloat(part.rect[3]))
                guard let cut = image.cropping(to: rect) else { continue }
                // Drawn again at a small size, so that the large page can be let go.
                let scale = side / max(rect.width, rect.height)
                let size = CGSize(width: rect.width * scale, height: rect.height * scale)
                let format = UIGraphicsImageRendererFormat()
                format.scale = 1
                pictures[name] = UIGraphicsImageRenderer(size: size, format: format).image { _ in
                    UIImage(cgImage: cut).draw(in: CGRect(origin: .zero, size: size))
                }
            }
        }
        return pictures
    }
}
