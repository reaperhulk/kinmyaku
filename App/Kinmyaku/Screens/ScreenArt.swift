import CoreText
import SwiftUI

/// The pictures, colours and letters that every screen shares. The pictures are drawn by Art/screens.
@MainActor
enum ScreenArt {
    static let ink = Color(red: 0.078, green: 0.157, blue: 0.290)
    static let deepInk = Color(red: 0.043, green: 0.094, blue: 0.188)
    static let paper = Color(red: 0.937, green: 0.878, blue: 0.722)
    static let seal = Color(red: 0.541, green: 0.204, blue: 0.157)
    static let gold = Color(red: 0.914, green: 0.694, blue: 0.267)
    static let oldGold = Color(red: 0.478, green: 0.329, blue: 0.078)
    static let indigo = Color(red: 0.184, green: 0.353, blue: 0.525)

    private static let folder = Bundle.main.url(forResource: "Assets/Screens", withExtension: nil)
    private static var pictures: [String: UIImage] = [:]

    /// A picture at its size in points. An empty one stands in for a missing file, so a screen never fails to open.
    static func picture(_ name: String) -> UIImage {
        if let known = pictures[name] { return known }
        let file = folder?.appending(path: name.contains(".") ? name : name + ".png")
        let picture = file.flatMap { try? Data(contentsOf: $0) }.flatMap { UIImage(data: $0, scale: 3) } ?? UIImage()
        assert(picture.size != .zero, "No picture called \(name)")
        pictures[name] = picture
        return picture
    }

    /// Reads what play needs while the title is on the screen, away from the main thread, or the first find would hold up a frame.
    static func prepareForPlay() async {
        guard let folder else { return }
        let icons = ["coin", "gold", "heart", "heart_empty", "lamp", "pack"] + ["copper", "silver", "amethyst", "opal", "pearl", "gold"].map { "ore_" + $0 }
        for name in ["plaque", "button_red", "button_gold", "button_paper", "button_blue", "burst", "round_ink", "panel_frame"] + icons.map({ "Icons/" + $0 }) where pictures[name] == nil {
            let file = folder.appending(path: name + ".png")
            let ready = await Task.detached(priority: .utility) { (try? Data(contentsOf: file)).flatMap { UIImage(data: $0, scale: 3) }?.preparingForDisplay() }.value
            if pictures[name] == nil, let ready { pictures[name] = ready }
        }
    }

    static func image(_ name: String) -> Image { Image(uiImage: picture(name)) }

    /// A picture whose edges keep their shape while its middle stretches.
    /// `scale` draws the edges larger or smaller than they are on file.
    static func stretching(_ name: String, _ top: CGFloat, _ leading: CGFloat, _ bottom: CGFloat, _ trailing: CGFloat, scale: CGFloat = 1) -> Image {
        var picture = picture(name)
        if scale != 1, let pixels = picture.cgImage { picture = UIImage(cgImage: pixels, scale: picture.scale / scale, orientation: .up) }
        return Image(uiImage: picture)
            .resizable(capInsets: EdgeInsets(top: top * scale, leading: leading * scale, bottom: bottom * scale, trailing: trailing * scale))
    }

    /// Paper, cloth and the rock of the map, which repeat every 256 points.
    static func texture(_ name: String) -> some View {
        let picture = picture(name + ".jpg")
        return Image(uiImage: UIImage(cgImage: picture.cgImage ?? UIImage().blank, scale: 2, orientation: .up)).resizable(resizingMode: .tile)
    }

    static func data(_ name: String) -> Data? { folder.flatMap { try? Data(contentsOf: $0.appending(path: name)) } }

    /// Makes the two typefaces known to the system. Reading it once is enough.
    static let hasLetters: Bool = {
        for name in ["ReggaeOne-Regular", "ZenOldMincho-Black"] {
            guard let url = folder?.appending(path: "Fonts/\(name).ttf") else { return false }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        return true
    }()
}

private extension UIImage {
    var blank: CGImage {
        UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).image { _ in }.cgImage!
    }
}

extension Font {
    /// Carved letters, for titles and buttons. They grow with the reader's text size.
    @MainActor static func carved(_ size: CGFloat, _ style: TextStyle = .headline) -> Font {
        _ = ScreenArt.hasLetters
        return .custom("ReggaeOne-Regular", size: size, relativeTo: style)
    }

    /// Carved letters that are part of a picture and keep its size.
    @MainActor static func carvedAlways(_ size: CGFloat) -> Font {
        _ = ScreenArt.hasLetters
        return .custom("ReggaeOne-Regular", fixedSize: size)
    }

    /// Printed letters, for sentences and numbers.
    @MainActor static func printed(_ size: CGFloat, _ style: TextStyle = .body) -> Font {
        _ = ScreenArt.hasLetters
        return .custom("ZenOldMincho-Black", size: size, relativeTo: style).monospacedDigit()
    }
}

/// A sign in one ink, tinted by the foreground style.
struct Sign: View {
    let name: String
    var size: CGFloat = 24

    init(_ name: String, size: CGFloat = 24) {
        self.name = name
        self.size = size
    }

    var body: some View {
        ScreenArt.image("Glyphs/\(name)").renderingMode(.template).resizable().scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// A drawn picture that carries no meaning of its own for VoiceOver.
struct Drawing: View {
    let name: String
    let width: CGFloat
    let height: CGFloat

    init(_ name: String, _ width: CGFloat, _ height: CGFloat? = nil) {
        self.name = name
        self.width = width
        self.height = height ?? width
    }

    var body: some View {
        ScreenArt.image(name).resizable().scaledToFit()
            .frame(width: width, height: height)
            .accessibilityHidden(true)
    }
}
