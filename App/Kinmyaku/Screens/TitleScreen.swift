import SwiftUI

/// The sea above, the mountain cut open below, and the name in gold along the crack between them.
///
/// Every layer comes from Assets/Screens/Title, placed by title.json on a sheet 960 points wide with the
/// waterline at 480. `Miner` is the figure in the lit cave. It is given a frame 62 points high at a scale of 1,
/// standing on the bottom edge.
struct TitleScreen<Miner: View>: View {
    let layout: ScreenLayout
    let hasGame: Bool
    let start: () -> Void
    let openSettings: () -> Void
    @ViewBuilder let miner: Miner
    @Environment(\.accessibilityReduceMotion) private var isStill

    var body: some View {
        let place = TitlePlace(layout)
        ZStack(alignment: .topLeading) {
            if layout.arrangement != .full { ScreenArt.texture("waves") }
            TimelineView(.animation(minimumInterval: 1 / 60, paused: isStill)) { time in
                picture(place, isStill ? 0 : time.date.timeIntervalSinceReferenceDate)
            }
            .frame(width: layout.playArea.width, height: layout.playArea.height, alignment: .topLeading)
            .clipped()
            .allowsHitTesting(false)
            buttons(place)
        }
        .frame(width: layout.size.width, height: layout.size.height, alignment: .topLeading)
        .ignoresSafeArea()
    }

    private static var rockInk: Color { Color(red: 0.094, green: 0.188, blue: 0.36) }

    private func picture(_ place: TitlePlace, _ now: Double) -> some View {
        ZStack(alignment: .topLeading) {
            // Below the drawn rock, on a very tall screen, the ink simply goes on.
            Color(red: 0.075, green: 0.145, blue: 0.282)
            ForEach(place.isSplit ? TitleSheet.shared.caveLast : TitleSheet.shared.layers) { layer in
                if layer.name != "title_cave" || place.showsCave { drawn(layer, place, now) }
            }
            .accessibilityHidden(true)
            if place.showsCave {
                let height = 62 * place.scale
                miner.frame(height: height)
                    .frame(width: 120 * place.scale, height: height, alignment: .bottom)
                    .position(place.cavePoint(486, 907 - 31))
                    .accessibilityHidden(true)
            }
            Text("Kinmyaku")
                .font(.carved(place.isLow ? 22 : 30 * min(place.scale, 1.15), .title))
                .tracking(4)
                .foregroundStyle(ScreenArt.paper)
                .shadow(color: ScreenArt.ink, radius: 3)
                .shadow(color: ScreenArt.ink, radius: 7)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .position(place.wordPoint(480, place.isLow ? 736 : 742))
                .accessibilityAddTraits(.isHeader)
        }
    }

    @ViewBuilder private func drawn(_ layer: TitleSheet.Layer, _ place: TitlePlace, _ now: Double) -> some View {
        let scale = place.scale
        let frame = place.frame(layer)
        let bob = layer.bob.map { CGSize(width: $0[0] * wave(now, $0[2]) * scale, height: $0[1] * wave(now, $0[2]) * scale) } ?? .zero
        let image = ScreenArt.image("Title/\(layer.file)").resizable()
        switch layer.name {
        case "title_sky":
            image.scaledToFill()
                .frame(width: place.size.width, height: frame.maxY, alignment: .bottom)
                .clipped()
        case "title_swell_far", "title_swell_near":
            // One wave, repeated. It moves on by less than its own width and then starts again unseen.
            let drift = ((layer.drift?[0] ?? 0) * now * scale + frame.minX).truncatingRemainder(dividingBy: frame.width)
            let start = drift > 0 ? drift - frame.width : drift
            ForEach(0..<Int((place.size.width / frame.width).rounded(.up)) + 2, id: \.self) { index in
                image.frame(width: frame.width + 0.5, height: frame.height)
                    .offset(x: start + CGFloat(index) * frame.width, y: frame.minY + bob.height)
            }
        case "title_rock":
            // A wide, low screen shows more than the sheet holds. Mirrored copies meet it without a seam.
            ForEach(-1..<2, id: \.self) { index in
                image.frame(width: frame.width + 0.5, height: frame.height)
                    .scaleEffect(x: index == 0 ? 1 : -1)
                    // The top of the rock is higher than the near waves that cover it. It starts behind them, as plain ink.
                    .overlay(alignment: .top) {
                        LinearGradient(stops: [.init(color: Self.rockInk, location: 0.72), .init(color: Self.rockInk.opacity(0), location: 1)],
                                       startPoint: .top, endPoint: .bottom)
                            .frame(height: 72 * scale)
                    }
                    .mask { Rectangle().padding(.top, 30 * scale) }
                    .offset(x: frame.minX + CGFloat(index) * frame.width, y: frame.minY)
            }
        case "title_vein":
            // The branches thin out instead of stopping at the edge of the sheet.
            image.frame(width: frame.width, height: frame.height)
                .mask {
                    LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.12),
                                           .init(color: .black, location: 0.88), .init(color: .clear, location: 1)],
                                   startPoint: .leading, endPoint: .trailing)
                }
                .offset(x: frame.minX, y: frame.minY)
        case "title_word":
            image.frame(width: frame.width, height: frame.height)
                .overlay { gleam(now, layer.gleam ?? [1.4, 7]).mask { image } }
                .offset(x: frame.minX, y: frame.minY)
        case "title_glow":
            let pulse = layer.pulse ?? [0.5, 0.5, 1]
            image.frame(width: frame.width, height: frame.height)
                .opacity(pulse[0] + (pulse[1] - pulse[0]) * (0.5 + 0.5 * wave(now, pulse[2])))
                .blendMode(.plusLighter)
                .offset(x: frame.minX, y: frame.minY)
        default:
            let anchor = layer.anchor.map {
                UnitPoint(x: ($0[0] - layer.frame[0]) / layer.frame[2], y: ($0[1] - layer.frame[1]) / layer.frame[3])
            } ?? .center
            let sway = layer.sway.map { $0[0] * wave(now, $0[1]) } ?? 0
            image.frame(width: frame.width, height: frame.height)
                .rotationEffect(.degrees(sway), anchor: anchor)
                .offset(x: frame.minX + bob.width, y: frame.minY + bob.height)
        }
    }

    /// A light that crosses the gold once every few seconds.
    private func gleam(_ now: Double, _ timing: [Double]) -> some View {
        GeometryReader { space in
            let share = now.truncatingRemainder(dividingBy: timing[1]) / timing[0]
            LinearGradient(colors: [.white.opacity(0), .white.opacity(0.75), .white.opacity(0)], startPoint: .leading, endPoint: .trailing)
                .frame(width: space.size.width * 0.28)
                .rotationEffect(.degrees(18))
                .scaleEffect(y: 1.6)
                .offset(x: space.size.width * (min(share, 1) * 1.7 - 0.5))
                .opacity(share < 1 && now > 0 ? 1 : 0)
        }
        .accessibilityHidden(true)
    }

    private func wave(_ now: Double, _ seconds: Double) -> Double { sin(now * 2 * .pi / seconds) }

    private func buttons(_ place: TitlePlace) -> some View {
        let area = layout.controlArea
        let isHalf = layout.arrangement != .full
        return HStack(spacing: 12) {
            Button(hasGame ? "Continue" : "Begin", action: start)
                .buttonStyle(InkButtonStyle(kind: .red, size: 21, height: 56, fills: true))
                .frame(width: 190)
            Button(action: openSettings) { Sign("settings", size: 24) }
                .buttonStyle(InkButtonStyle(kind: .blue, height: 56, fills: true))
                .frame(width: 56)
                .accessibilityLabel("Settings")
        }
        .padding(.bottom, isHalf ? 0 : place.isLow ? 6 : 14)
        .padding(.trailing, !isHalf && place.isLow ? 10 : 0)
        // On a low screen the name needs the middle, so the buttons go to the corner, under the thumb.
        .frame(width: area.width, height: area.height, alignment: isHalf ? .center : place.isLow ? .bottomTrailing : .bottom)
        .offset(x: area.minX, y: area.minY)
    }
}

/// Turns points on the title's sheet into points on the screen.
private struct TitlePlace {
    let size: CGSize
    let scale: CGFloat
    let isLow: Bool
    let showsCave: Bool
    /// On its side there is no room for the cave under the name, so the two stand next to each other.
    let isSplit: Bool
    private let centre: CGFloat
    private let line: CGFloat

    init(_ layout: ScreenLayout) {
        size = layout.playArea.size
        let isTurned = size.width > size.height
        isLow = size.height < 500
        line = size.height * (isLow ? 0.34 : 0.36)
        centre = layout.arrangement == .full ? layout.controlArea.midX : size.width / 2
        let bottom = layout.arrangement == .full ? layout.controlArea.maxY - 80 : size.height
        let wanted = min(max(size.width / 440, 1), isTurned ? 1 : 1.25, isLow ? 0.74 : .infinity, size.height / 600 + 0.2)
        // Rather a little smaller than without the cave and the miner in it, as on an open Duo.
        let fitting = (bottom - line) / (928 - 480)
        scale = fitting >= 0.9 ? min(wanted, fitting) : wanted
        let fitsBelow = line + (905 - 480) * scale <= bottom
        isSplit = !fitsBelow && isTurned && size.width >= 2 * (Self.aside + 180) * scale
        showsCave = fitsBelow || isSplit
    }

    /// How far the name and the cave each move from the middle when they stand next to each other, on the sheet.
    private static let aside: CGFloat = 188
    /// How far up the cave moves then, to stand level with the name.
    private static let caveLift: CGFloat = 200

    func wordPoint(_ x: CGFloat, _ y: CGFloat) -> CGPoint { point(isSplit ? x - Self.aside : x, y) }

    func cavePoint(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        isSplit ? point(x + Self.aside, y - Self.caveLift) : point(x, y)
    }

    func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        CGPoint(x: centre + (x - 480) * scale, y: line + (y - 480) * scale)
    }

    func frame(_ layer: TitleSheet.Layer) -> CGRect {
        var origin = switch layer.name {
        case "title_word", "title_glow", "title_vein": wordPoint(layer.frame[0], layer.frame[1])
        case "title_cave": cavePoint(layer.frame[0], layer.frame[1])
        default: point(layer.frame[0], layer.frame[1])
        }
        if layer.name == "title_moon" {
            // A low sky would hide the moon above the screen. Held down in view, it moves clear of Fuji's peak.
            let width = layer.frame[2] * scale
            if origin.y < 26 { origin.x = max(origin.x, min(point(790, 0).x, size.width - width - 18)) }
            origin.y = max(origin.y, 26)
        }
        return CGRect(origin: origin, size: CGSize(width: layer.frame[2] * scale, height: layer.frame[3] * scale))
    }
}

/// Assets/Screens/Title/title.json, back to front.
@MainActor
private struct TitleSheet {
    struct Layer: Decodable, Identifiable {
        var name = ""
        let file: String
        let frame: [Double]
        let bob: [Double]?
        let drift: [Double]?
        let sway: [Double]?
        let anchor: [Double]?
        let pulse: [Double]?
        let gleam: [Double]?
        var id: String { name }

        private enum CodingKeys: String, CodingKey { case file, frame, bob, drift, sway, anchor, pulse, gleam }
    }

    private struct File: Decodable {
        let order: [String]
        let layers: [String: Layer]
    }

    static let shared = TitleSheet()
    let layers: [Layer]
    /// The same, with the cave in front of the gold veins that run past it.
    let caveLast: [Layer]

    private init() {
        guard let data = ScreenArt.data("Title/title.json"), let file = try? JSONDecoder().decode(File.self, from: data) else {
            assertionFailure("No title.json")
            layers = []
            caveLast = []
            return
        }
        layers = file.order.compactMap { name in
            var layer = file.layers[name]
            layer?.name = name
            return layer
        }
        caveLast = layers.filter { $0.name != "title_cave" } + layers.filter { $0.name == "title_cave" }
    }
}
