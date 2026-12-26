import GameCore
import SwiftUI

/// What the map shows: the ground that has been opened, and nothing that is still buried.
struct MapState: Equatable, Sendable {
    struct Marker: Equatable, Sendable, Identifiable {
        enum Kind: Equatable, Sendable { case lift(LiftStop, isOpen: Bool), stamp, cat, tool, treasure, letter, jar }
        var kind: Kind
        var cell: Cell
        var id: Cell { cell }
    }

    var width = 40
    var height = 0
    /// One flag for each tile, row by row.
    var open: [Bool] = []
    var markers: [Marker] = []
    var player = Cell(20, 0)

    func isOpen(_ x: Int, _ y: Int) -> Bool {
        x >= 0 && x < width && y >= 0 && y < height && open[y * width + x]
    }
}

extension MapState {
    /// Walks out from the surface, the player and the lift landings, so a cave stays off the map until it is broken into.
    init(world: World, progress: GameCore.Progress, player position: Vec2) {
        width = world.width
        height = min(world.height, World.mountainHeight)
        open = Array(repeating: false, count: width * height)
        // The feet rest on the line below the tile the player is in.
        // In a place beside the mountain, the map shows her at its doorway in the street.
        let position = SidePlace.at(row: Int(position.y)).map { Vec2($0.door, 0) } ?? position
        player = Cell(min(max(Int(position.x), 0), width - 1), min(max(Int((position.y - 0.5).rounded(.down)), 0), height - 1))

        var next = [player] + (0..<width).map { Cell($0, 0) }
        for stop in LiftStop.allCases where stop != .village && world.hasLanding(stop) {
            let cell = Cell(2, min(stop.row + 1, height - 1)), isOpen = progress.reached.contains(stop)
            if isOpen { next.append(cell) }
            markers.append(Marker(kind: .lift(stop, isOpen: isOpen), cell: cell))
        }
        while let cell = next.popLast() {
            guard cell.x >= 0, cell.x < width, cell.y >= 0, cell.y < height, !open[cell.y * width + cell.x],
                  !world.isSolid(cell.x, cell.y) else { continue }
            open[cell.y * width + cell.x] = true
            next += [Cell(cell.x - 1, cell.y), Cell(cell.x + 1, cell.y), Cell(cell.x, cell.y - 1), Cell(cell.x, cell.y + 1)]
        }

        let showsHidden = progress.showsHidden
        for hidden in world.hidden where showsHidden || isOpen(hidden.cell.x, hidden.cell.y) {
            let kind: Marker.Kind = switch hidden.find {
            case .stamp: .stamp
            case .ability: .tool
            case .treasure: .treasure
            case .letter: .letter
            case .elara, .finn, .keepsake, .pebble: .cat
            }
            markers.append(Marker(kind: kind, cell: hidden.cell))
        }
        // They are there only once Finn is.
        for stash in world.stashes where stash.isFinns && (showsHidden || isOpen(stash.cell.x, stash.cell.y)) {
            markers.append(Marker(kind: .jar, cell: stash.cell))
        }
    }
}

struct MapScreen: View {
    let state: MapState
    let close: () -> Void

    var body: some View {
        MenuFrame(title: "Map", most: CGSize(width: 1040, height: CGFloat.infinity), close: close) { size in
            // Clear of the border. On a wide sheet the rock runs on past both sides of the mountain.
            let overview: CGFloat = size.width < 600 ? 92 : 148
            let width = size.width - 22 - overview
            let tile = min(width, max(560, size.height * 0.75)) / CGFloat(state.width)
            ScrollViewReader { reader in
              HStack(spacing: 0) {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(MapBand.all(height: state.height)) { band in
                            VStack(spacing: 0) {
                                if band.id == 0 { MapVillage() }
                                MapBandView(state: state, band: band, width: width, tile: tile)
                            }
                            .id(band.id)
                        }
                    }
                }
                .scrollIndicators(.hidden)
                // Once more when its size is settled, or it stays at the top.
                .onAppear { show(reader, tile: tile, window: size.height - 22) }
                .task(id: size) { show(reader, tile: tile, window: size.height - 22) }
                MountainOverview(state: state) { band in withAnimation { reader.scrollTo(band, anchor: .top) } }
                    .frame(width: overview)
              }
            }
            .clipShape(.rect(cornerRadius: 9))
            .padding(11)
        }
    }
}

private extension MapScreen {
    /// Scrolls until she is in the middle, with the end of the layer above her in view when she has just left it.
    func show(_ reader: ScrollViewProxy, tile: CGFloat, window: CGFloat) {
        let band = min(max(state.player.y, 0) / Layer.rows, MapBand.names.count - 1)
        let rows = MapBand.rows(of: band, height: state.height)
        let sky = band == 0 ? MapVillage.height : 0, height = sky + CGFloat(rows.count) * tile
        let place = sky + (CGFloat(state.player.y - rows.lowerBound) + 0.5) * tile
        // An anchor lays the same share of the layer and of the window on each other.
        reader.scrollTo(band, anchor: UnitPoint(x: 0.5, y: height > window + 1 ? (place - window / 2) / (height - window) : 0.5))
    }
}

/// The village over the first layer. Its air leaves room for the pin of a player at the surface.
private struct MapVillage: View {
    static let height: CGFloat = 92

    var body: some View {
        ZStack(alignment: .bottom) {
            MapBand.sky
            Drawing("Title/title_fuji", 340, 89).opacity(0.55).offset(x: 96)
            Drawing("Title/title_village", 240, 67)
            ScreenArt.ink.frame(height: 3)
        }
        .frame(height: Self.height)
        .clipped()
        .accessibilityElement()
        .accessibilityLabel("The village")
    }
}

/// The whole mountain at a glance: every place by its name, reached or not, how deep it starts, and where she is.
private struct MountainOverview: View {
    let state: MapState
    let show: (Int) -> Void

    var body: some View {
        GeometryReader { space in
            let bands = MapBand.all(height: state.height), tall = space.size.height / CGFloat(max(bands.count, 1))
            let here = bands.last { $0.rows.lowerBound <= state.player.y } ?? bands[0]
            ZStack(alignment: .topLeading) {
                VStack(spacing: 0) {
                    ForEach(bands) { band in
                        Button { show(band.id) } label: {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(MapBand.names[band.id]).font(.carved(space.size.width < 120 || tall < 64 ? 12 : 15, .caption)).fixedSize(horizontal: false, vertical: true)
                                Text("\(band.rows.lowerBound) m").font(.printed(12, .caption)).opacity(0.9)
                            }
                            .multilineTextAlignment(.leading)
                            .foregroundStyle(ScreenArt.paper)
                            .shadow(color: ScreenArt.deepInk, radius: 1.5)
                            .padding(.leading, 26)
                            .padding(.trailing, 4)
                            .padding(.top, 6)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .background { ScreenArt.texture(band.print) }
                            .clipped()
                            .overlay(alignment: .top) { if band.id > 0 { ScreenArt.ink.frame(height: 2) } }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .focusTarget { show(band.id) }
                        .accessibilityLabel("\(MapBand.names[band.id]), from \(band.rows.lowerBound) metres\(band == here ? ". You are here" : "")")
                    }
                }
                Sign("here", size: 26)
                    .foregroundStyle(ScreenArt.gold)
                    .shadow(color: ScreenArt.deepInk, radius: 1)
                    .position(x: 13, y: max(13, tall * (CGFloat(here.id) + CGFloat(max(state.player.y, 0) - here.rows.lowerBound) / CGFloat(max(here.rows.count, 1)))))
            }
        }
        .overlay(alignment: .leading) { ScreenArt.ink.frame(width: 2) }
        .dynamicTypeSize(...DynamicTypeSize.large)
    }
}

/// One layer of the mountain.
struct MapBand: Identifiable, Equatable {
    let id: Int
    let rows: Range<Int>

    static let names = ["Cedar Roots", "Fire and Ice", "Rose City", "Red Earth", "Edge of the Sea", "The Seam"]
    static let sky = Color(hex: 0xd9c79a)
    private static let prints = ["map_cedarRoots", "map_fireAndIce", "map_roseCity", "map_redEarth", "map_edgeOfTheSea", "map_theSeam"]
    /// The rock of this layer, printed quietly.
    var print: String { Self.prints[id] }

    static func rows(of band: Int, height: Int) -> Range<Int> {
        let start = min(band * Layer.rows, height)
        return start..<(band == names.count - 1 ? height : min(start + Layer.rows, height))
    }

    static func all(height: Int) -> [MapBand] {
        names.indices.map { MapBand(id: $0, rows: rows(of: $0, height: height)) }.filter { !$0.rows.isEmpty }
    }
}

private extension Color {
    init(hex: Int) {
        self.init(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

private struct MapBandView: View {
    let state: MapState
    let band: MapBand
    let width: CGFloat
    let tile: CGFloat
    var isSmall = false

    var body: some View {
        let left = (width - tile * CGFloat(state.width)) / 2
        ZStack(alignment: .topLeading) {
            ScreenArt.texture(band.print).frame(width: width, height: CGFloat(band.rows.count) * tile).clipped()
            Canvas { context, size in
                drawShade(context, size, left)
                drawDepths(context, size)
                drawSeam(context, size)
                drawLift(context, left)
                drawGround(context, left)
            }
            Text(isSmall ? MapBand.names[band.id] : "\(MapBand.names[band.id]) · \(band.rows.lowerBound) m")
                .font(.carved(isSmall ? 14 : 16, .subheadline))
                .foregroundStyle(ScreenArt.paper)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .plaque()
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .topTrailing)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
            ForEach(state.markers.filter { band.rows.contains($0.cell.y) }) { marker in
                mark(marker.kind).scaleEffect(isSmall ? 0.67 : 1)
                    .overlay(alignment: .leading) { if !isSmall { depth(of: marker.kind) } }
                    .position(point(marker.cell, left))
            }
            if band.rows.contains(state.player.y) {
                Sign("here", size: isSmall ? 30 : 40)
                    .foregroundStyle(ScreenArt.seal)
                    .shadow(color: ScreenArt.paper, radius: 1)
                    // The point of the pin, not its middle, stands on the spot.
                    .position(point(state.player, left))
                    .offset(y: isSmall ? -13 : -18)
                    .accessibilityElement()
                    .accessibilityLabel("You are here, \(state.player.y) metres down")
            }
        }
        // Not clipped: a pin or a sign near the edge stands over the layer above.
        .frame(width: width, height: CGFloat(band.rows.count) * tile)
    }

    private func point(_ cell: Cell, _ left: CGFloat) -> CGPoint {
        CGPoint(x: left + (CGFloat(cell.x) + 0.5) * tile, y: (CGFloat(cell.y - band.rows.lowerBound) + 0.5) * tile)
    }

    /// Beside each stop of the lift, whether it is open yet or not.
    @ViewBuilder private func depth(of kind: MapState.Marker.Kind) -> some View {
        if case .lift(let stop, _) = kind, stop.isHalfway {
            Text("Halfway · \(stop.row) m").font(.carved(13, .caption)).foregroundStyle(ScreenArt.paper).fixedSize()
                .padding(.horizontal, 9).padding(.vertical, 4).plaque().offset(x: 34)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .accessibilityHidden(true)
        }
    }

    private func mark(_ kind: MapState.Marker.Kind) -> some View {
        let (sign, color, name) = switch kind {
        case .lift(let stop, true): ("lift", "round_ink", "Lift, \(stop.row) metres")
        case .lift(let stop, false): ("lock", "round_ink", "Lift, \(stop.row) metres, not reached yet")
        case .stamp: ("stamp", "round_red", "Travel stamp")
        case .cat: ("paw", "round_paper", "Cat")
        case .tool: ("shop", "round_red", "Tool")
        case .treasure: ("mend", "round_red", "Treasure")
        case .letter: ("send", "round_red", "Letter")
        case .jar: ("help", "round_paper", "Something Finn wants open")
        }
        return Sign(sign, size: 16)
            .foregroundStyle([.cat, .jar].contains(kind) ? ScreenArt.ink : ScreenArt.paper)
            .frame(width: 30, height: 30)
            .background { Drawing(color, 30) }
            .accessibilityElement()
            .accessibilityLabel(name)
    }

    /// Where one layer meets the next, a crack mended with gold.
    private func drawSeam(_ context: GraphicsContext, _ size: CGSize) {
        guard band.id > 0 else { return }
        var crack = Path()
        crack.move(to: CGPoint(x: 0, y: 3))
        // The same uneven steps every time it is drawn.
        var x: CGFloat = 0, step = band.id * 7
        while x < size.width {
            x += CGFloat(9 + step * 5 % 13)
            step += 1
            crack.addLine(to: CGPoint(x: x, y: CGFloat(1 + step * step % 6)))
        }
        context.stroke(crack, with: .color(ScreenArt.ink), style: StrokeStyle(lineWidth: isSmall ? 3 : 5, lineJoin: .round))
        context.stroke(crack, with: .color(ScreenArt.gold), style: StrokeStyle(lineWidth: isSmall ? 1.2 : 2, lineJoin: .round))
    }

    private func top(of row: Int) -> CGFloat { CGFloat(row - band.rows.lowerBound) * tile }

    /// A faint line every 20 metres, with its depth at the right.
    private func drawDepths(_ context: GraphicsContext, _ size: CGSize) {
        guard !isSmall else { return }
        for row in stride(from: band.rows.lowerBound + 20, to: band.rows.upperBound, by: 20) {
            let y = top(of: row)
            context.fill(Path(CGRect(x: 0, y: y, width: size.width - 58, height: 1)), with: .color(ScreenArt.paper.opacity(0.3)))
            context.draw(Text("\(row) m").font(.printed(13, .caption)).foregroundStyle(ScreenArt.paper.opacity(0.85)),
                         at: CGPoint(x: size.width - 10, y: y), anchor: .trailing)
        }
    }

    /// The rock darkens in steps, like a print, the further it is from what she has seen.
    private func drawShade(_ context: GraphicsContext, _ size: CGSize, _ left: CGFloat) {
        let reach = 7
        var seen = openRuns(in: (band.rows.lowerBound - reach)...(band.rows.upperBound + reach), left)
        // The street is always known.
        if band.rows.lowerBound < reach { seen.append(CGRect(x: 0, y: top(of: -1), width: size.width, height: tile)) }
        context.drawLayer { layer in
            layer.fill(Path(CGRect(origin: .zero, size: size)), with: .color(ScreenArt.deepInk.opacity(0.5)))
            layer.blendMode = .destinationOut
            for (grow, share) in [(CGFloat(reach), 0.35), (4.5, 0.5), (2.2, 1)] {
                layer.fill(joined(seen, grow: grow * tile), with: .color(.black.opacity(share)))
            }
        }
    }

    /// The way of the lift, from the village down through all its stops. It is dashed below the deepest one she has reached.
    private func drawLift(_ context: GraphicsContext, _ left: CGFloat) {
        var open = 0, last = 0, column = 0
        for marker in state.markers {
            guard case .lift(_, let isOpen) = marker.kind else { continue }
            column = marker.cell.x
            last = max(last, marker.cell.y)
            if isOpen { open = max(open, marker.cell.y) }
        }
        func line(_ rows: Range<Int>) -> Path? {
            let part = rows.clamped(to: band.rows)
            guard !part.isEmpty else { return nil }
            let x = left + (CGFloat(column) + 0.5) * tile
            var path = Path()
            path.move(to: CGPoint(x: x, y: top(of: part.lowerBound)))
            path.addLine(to: CGPoint(x: x, y: top(of: part.upperBound)))
            return path
        }
        if let known = line(0..<open) {
            context.stroke(known, with: .color(ScreenArt.ink), lineWidth: isSmall ? 4 : 6)
            context.stroke(known, with: .color(ScreenArt.paper), lineWidth: isSmall ? 1.5 : 2.5)
        }
        if let ahead = line(open..<last) {
            context.stroke(ahead, with: .color(ScreenArt.paper.opacity(0.55)), style: StrokeStyle(lineWidth: isSmall ? 1.2 : 2, dash: [5, 6]))
        }
    }

    /// Opened ground is bare paper with an ink line round it.
    private func drawGround(_ context: GraphicsContext, _ left: CGFloat) {
        // One row more on each side carries the outline over to the next layer.
        let runs = openRuns(in: (band.rows.lowerBound - 1)...band.rows.upperBound, left)
        for (grow, color) in [(2.6, ScreenArt.ink), (0.5, ScreenArt.paper)] {
            context.fill(joined(runs, grow: grow), with: .color(color))
        }
    }

    private func joined(_ runs: [CGRect], grow: CGFloat) -> Path {
        var path = Path()
        for run in runs {
            path.addRoundedRect(in: run.insetBy(dx: -grow, dy: -grow), cornerSize: CGSize(width: grow, height: grow))
        }
        return path
    }

    /// The opened ground of these rows. Tiles side by side are one piece, so no seams show.
    private func openRuns(in rows: ClosedRange<Int>, _ left: CGFloat) -> [CGRect] {
        var runs: [CGRect] = []
        for y in rows {
            var x = 0
            while x < state.width {
                guard state.isOpen(x, y) else { x += 1; continue }
                let start = x
                while state.isOpen(x, y) { x += 1 }
                runs.append(CGRect(x: left + CGFloat(start) * tile, y: top(of: y),
                                   width: CGFloat(x - start) * tile, height: tile))
            }
        }
        return runs
    }
}

/// A window on the map around the player, and what is in the pack. It fills the control half of a half-open Duo.
struct PocketMap: View {
    let state: MapState
    let pack: [Ore: Int]
    let depth: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { space in
                let tile = space.size.width / CGFloat(state.width)
                ZStack(alignment: .topLeading) {
                    MapBand.sky
                    VStack(spacing: 0) {
                        ForEach(MapBand.all(height: state.height)) {
                            MapBandView(state: state, band: $0, width: space.size.width, tile: tile, isSmall: true)
                        }
                    }
                    .fixedSize()
                    .offset(y: top(tile, space.size.height))
                    .animation(.easeOut(duration: 0.3), value: state.player)
                }
                .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
                .clipped()
            }
            .clipShape(.rect(cornerRadius: 9))
            HStack {
                Text("\(depth) m down").font(.carved(15, .callout))
                Spacer(minLength: 8)
                OreCounts(pack: pack)
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 4)
        }
        .padding(11)
        .paperSheet()
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .allowsHitTesting(false)
    }

    /// Keeps the player two fifths of the way down, without running past the foot of the mountain or
    /// showing more air above it than the pin needs.
    private func top(_ tile: CGFloat, _ height: CGFloat) -> CGFloat {
        let end = CGFloat(state.height) * tile - height
        return -min(max(CGFloat(state.player.y) * tile - height * 0.4, -34), max(end, -34))
    }
}
