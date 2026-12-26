import Foundation
import GameCore

/// The windy peak: mountains and clouds far below, five kites and their trees, the vanes, and wind that can be seen.
extension Scenery {
    /// From the back to the front: how high each strip of mountains stands in the view, from its middle to its edge, how much lower it lies
    /// once she is at the top, and how much of her way it goes along to the side.
    private static let ranges: [(part: String, height: Float, sinks: Float, slides: Float)] = [
        ("peak_far", 0.42, 0.22, 0.04), ("peak_ridges", 0.62, 0.32, 0.09), ("peak_hills", 0.82, 0.42, 0.16), ("peak_sea", 0.98, 0.10, 0.26),
    ]

    func addOpenSky(_ place: SidePlace, _ view: View, _ t: Float, to picture: inout Picture) {
        guard let sheet = sheets[.sideStories] else { return }
        let top = Float(place.top), climbed = 1 - min(max((view.camera.y - top) / Float(place.rows.count), 0), 1), size = 2 * max(1, view.reach.y / 5.5)
        picture.batch(.sideStories) { list in
            func add(_ name: String, _ at: SIMD2<Float>, scale: Float, opacity: Float = 1) {
                guard let part = sheet.parts[name] else { return }
                var instance = PartInstance(part, sheet, at: at, scale: scale)
                instance.flags |= PartInstance.beyond
                instance.waves = SIMD2(top - 16, top + 48)
                instance.opacity = opacity
                list.append(instance)
            }
            let sun = SIMD2<Float>(view.camera.x + view.reach.x * 0.46, view.camera.y - view.reach.y * (0.5 - 0.12 * climbed))
            add("peak_sun", sun, scale: 1)
            for (index, range) in Self.ranges.enumerated() {
                // Behind each range hangs a cloud or two.
                for step in 0..<2 {
                    let near = Float(index), wide: Float = view.reach.x * 2 + 8
                    let start: Float = (near * 2 + Float(step)) * 7.3, blown: Float = t * (0.05 + 0.03 * near)
                    var x: Float = (start - blown - view.camera.x * range.slides).truncatingRemainder(dividingBy: wide)
                    if x < 0 { x += wide }
                    let height: Float = 0.27 * near + 0.2 * Float(step) + 0.1 * climbed - 0.75
                    let at = SIMD2<Float>(view.camera.x + x - wide / 2, view.camera.y + view.reach.y * height)
                    add("peak_cloud", at, scale: 0.75 + 0.2 * near, opacity: 0.85)
                }
                guard let part = sheet.parts[range.part] else { continue }
                let wide = part.size.x * size, y = view.camera.y + view.reach.y * (range.height + range.sinks * climbed)
                var x = view.camera.x * (1 - range.slides)
                x -= ((x - view.camera.x + view.reach.x) / wide).rounded(.up) * wide
                while x < view.camera.x + view.reach.x {
                    add(range.part, SIMD2(x, y), scale: size)
                    x += wide
                }
            }
            let along = (t * 0.35).truncatingRemainder(dividingBy: view.reach.x * 2 + 30)
            let geese = SIMD2<Float>(view.camera.x + view.reach.x + 3 - along, view.camera.y - view.reach.y * 0.55 + 0.3 * sin(t * 0.3))
            add("peak_geese", geese, scale: 0.8)
        }
    }

    private func foot(_ cell: Cell) -> SIMD2<Float> { SIMD2(Float(cell.x) + 0.5, Float(cell.y + 1) + 0.03) }

    /// Trees that only stand there: column, the row that they stand on, and how large they are.
    private static let pines: [(x: Float, row: Float, scale: Float)] = [(1.6, 30, 1.15), (12.2, 30, 0.85), (24.4, 24, 0.7), (37.6, 30, 1), (2.2, 18, 0.9), (7.4, 23, 0.6), (33, 17, 0.8), (1.6, 10, 0.75)]

    func addPeak(_ place: SidePlace, _ game: Game, _ view: View, _ t: Float, to picture: inout Picture) {
        guard let sheet = sheets[.sideStories] else { return }
        let corner = SIMD2(Float(place.corner.x), Float(place.corner.y))
        picture.batch(.sideStories) { list in
            func add(_ name: String, _ at: SIMD2<Float>, scale: Float = 1, tall: Float? = nil, angle: Float = 0, opacity: Float = 1) {
                guard let part = sheet.parts[name], opacity > 0, view.shows(at, within: 6) else { return }
                var instance = PartInstance(part, sheet, at: at, scale: scale, angle: angle)
                if let tall { instance.axes = SIMD4(cos(angle), sin(angle), -sin(angle) * tall, cos(angle) * tall) }
                instance.opacity = opacity
                list.append(instance)
            }
            for pine in Self.pines { add("peak_pine", corner + SIMD2(pine.x, pine.row + 0.05), scale: pine.scale, angle: 0.012 * sin(t * 1.7 + pine.x)) }
            for (index, sign) in place.paintings.enumerated() { add("peak_board_\(index + 1)", foot(sign)) }
            for (index, kite) in game.lanterns(in: place).enumerated() {
                let tree = foot(kite.cell), branch = tree + SIMD2(-0.62, -1.42), name = "peak_kite_\(index + 1)"
                add("peak_snag", tree, angle: 0.01 * sin(t * 2.1 + tree.x))
                guard kite.isLit else {
                    // It tugs and cannot get away.
                    let tug: Float = 0.5 + 0.5 * sin(t * 0.9 + tree.x), shake: Float = sin(t * 5.3 + tree.x)
                    add(name, branch + SIMD2(0.1, -0.1), scale: 0.82, angle: 0.5 + 0.1 * shake * tug)
                    continue
                }
                let since = Float(game.sinceFreed(index)), risen: Float = 1 - exp(-since * 1.5), beat: Float = t * 0.7 + Float(index) * 1.9
                let away = SIMD2<Float>(0.55 * sin(beat) - 1.1, 0.3 * sin(beat * 1.7) - 2.5)
                let flies = branch + away * risen
                let string = flies - branch, length = max((string * string).sum().squareRoot(), 0.01)
                add("peak_string", branch, tall: length, angle: atan2(string.x, -string.y))
                add(name, flies, scale: 0.95, angle: 0.5 * (1 - risen) + 0.16 * sin(beat * 1.3 + 1))
            }
            for (index, vane) in place.vanes.enumerated() {
                add("peak_vane", foot(vane))
                // The arrow turns from straight up to the left.
                let lean = Float(game.lean(ofVane: index, in: place))
                let shiver: Float = 0.05 * sin(t * 6.1) * sin(t * 1.3), turned: Float = .pi / 4 * (1 - lean)
                add("peak_arrow", foot(vane) - SIMD2(0, 1.42), angle: shiver - .pi / 2 - turned)
            }
        }
        // Each wind is drawn exactly where it blows and only while it does.
        picture.batch(.sideStories, inFront: true) { list in
            guard let streak = sheet.parts["peak_streak"], let petal = sheet.parts["peak_petal"] else { return }
            for (index, wind) in place.winds.enumerated() {
                let strength = Float(game.strength(of: wind, in: place))
                guard strength > 0.02 else { continue }
                let low = corner + SIMD2(Float(wind.columns.lowerBound), Float(wind.rows.lowerBound)), size = SIMD2(Float(wind.columns.count), Float(wind.rows.count))
                let length = wind.isRising ? size.y : size.x, width = wind.isRising ? size.x : size.y
                for item in 0..<Int(length * width / 1.7) {
                    let roll = scatter(item, index, 91), lane = scatter(item, index, 92), isPetal = item % 3 == 0
                    let speed: Float = (isPetal ? 4.2 : 7.5) * (0.8 + 0.4 * lane)
                    let gone: Float = (roll + t * speed / length).truncatingRemainder(dividingBy: 1)
                    let across: Float = lane * width + 0.18 * sin(t * 2 + roll * 9)
                    let along: Float = length * (1 - gone), at = low + (wind.isRising ? SIMD2(across, along) : SIMD2(along, across))
                    guard view.shows(at, within: 1) else { continue }
                    let angle: Float = isPetal ? t * 3 + roll * 6 : wind.isRising ? -.pi / 2 : .pi
                    var instance = PartInstance(isPetal ? petal : streak, sheet, at: at, scale: isPetal ? 1.25 : 0.95 + 0.6 * roll, angle: angle)
                    // They come and go at both ends.
                    instance.opacity = strength * min(1, 5 * min(gone, 1 - gone)) * (isPetal ? 1 : 0.9)
                    list.append(instance)
                }
            }
        }
    }
}
