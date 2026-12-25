import GameCore
import struct Scenery.PartSheet // Not the whole module: its `View` would hide the one in SwiftUI.
import SwiftUI

/// HUD and menus. Everything stays inside the control area, clear of the fold.
struct Overlay: View {
    let session: GameSession

    var body: some View {
        let area = session.layout.controlArea
        ZStack(alignment: .top) {
            HUD(session: session).opacity(session.screen == .play ? 1 : 0)
            switch session.screen {
            case .play: EmptyView()
            case .village: Card(title: "Village", close: session.close) { VillageScreen(session: session) }
            case .lift: Card(title: "Lift", close: session.close) { LiftScreen(session: session) }
            case .riding: EmptyView()
            case .ending(let messageShown): if messageShown {
                // Low, so that the mended bowl can be seen above it.
                Card(alignment: .bottom) { Message(session: session) }
            }
            }
        }
        .frame(width: area.width, height: area.height, alignment: .top)
        .position(x: area.midX, y: area.midY)
        .background {
            Color.black
                .opacity(session.screen == .riding ? 1 : 0)
                .animation(.easeInOut(duration: 0.4), value: session.screen)
                .allowsHitTesting(session.isPaused)
        }
        .foregroundStyle(.white)
    }
}

private struct HUD: View {
    let session: GameSession

    var body: some View {
        let status = session.status
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 14) {
                Label("\(status.health)/\(status.maxHealth)", systemImage: "heart.fill")
                    .accessibilityLabel("Health \(status.health) of \(status.maxHealth)")
                Label("\(status.lampPercent)%", systemImage: "lamp.table.fill")
                    .accessibilityLabel("Lamp \(status.lampPercent) percent")
                Label("\(status.packCount)/\(status.packCapacity)", systemImage: "bag.fill")
                    .accessibilityLabel("Pack \(status.packCount) of \(status.packCapacity)")
                Label("\(status.coins)", systemImage: "yensign.circle.fill")
                    .accessibilityLabel("\(status.coins) coins")
                Label("\(status.gold)", systemImage: "sparkles")
                    .accessibilityLabel("\(status.gold) gold")
            }
            .font(.footnote.weight(.semibold).monospacedDigit())
            .labelStyle(TightLabel())
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(.black.opacity(0.5), in: .capsule)
            .frame(maxWidth: .infinity)
            .allowsHitTesting(false)

            if session.layout.arrangement != .full {
                PackList(status: status).allowsHitTesting(false)
            }

            HStack {
                if status.isAtSurface { Button("Village", action: session.openVillage) }
                if !status.liftDestinations.isEmpty { Button("Lift", action: session.openLift) }
                if status.canSendPack { Button("Send pack home", action: session.sendPack) }
                if !status.isAtSurface { GoHome(session: session) }
            }
            .buttonStyle(.borderedProminent)
            .tint(.indigo)
            .frame(maxWidth: .infinity)

            // Below the buttons, so that they stay where they are when she dives.
            if let bubbles = status.bubbles {
                HStack(spacing: 5) {
                    ForEach(0..<Status.mostBubbles, id: \.self) { index in
                        Image(systemName: index < bubbles ? "circle.fill" : "circle")
                    }
                }
                .font(.caption)
                .foregroundStyle(bubbles <= 2 ? .orange : .white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.black.opacity(0.5), in: .capsule)
                .frame(maxWidth: .infinity)
                .accessibilityElement()
                .accessibilityLabel("Air \(bubbles) of \(Status.mostBubbles)")
                .allowsHitTesting(false)
            }

            if let toast = session.toast {
                Text(toast)
                    .font(.callout.weight(.medium))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.black.opacity(0.6), in: .capsule)
                    .frame(maxWidth: .infinity)
                    .allowsHitTesting(false)
            }
        }
        .padding(.top, 8)
        .disabled(session.screen != .play)
    }
}

private struct TightLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) { configuration.icon; configuration.title }
    }
}

/// On a half-open Duo there is room to show what is in the pack.
private struct PackList: View {
    let status: Status

    var body: some View {
        HStack(spacing: 16) {
            Text("Depth \(status.depth)")
            ForEach(Ore.allCases, id: \.self) { ore in
                Text("\("\(ore)".capitalized) \(status.pack[ore, default: 0])")
            }
        }
        .font(.caption.monospacedDigit())
        .opacity(0.85)
        .frame(maxWidth: .infinity)
    }
}

private struct Card<Content: View>: View {
    var title: String?
    var alignment = Alignment.center
    var close: () -> Void = {}
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            // Outside the scrolling part, so Close is always in reach.
            if let title { Header(title: title, close: close).padding([.top, .horizontal], 20).padding(.bottom, 8) }
            // Fits its content, and scrolls only when there is too much for the screen.
            ViewThatFits(in: .vertical) {
                stack
                ScrollView { stack }
            }
        }
        .frame(maxWidth: 420)
        .background(Color(white: 0.12))
        .clipShape(.rect(cornerRadius: 20))
        .padding(12)
        .frame(maxHeight: .infinity, alignment: alignment)
    }

    private var stack: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct VillageScreen: View {
    let session: GameSession

    var body: some View {
        // Reading `status` keeps this screen in step with the rules.
        let status = session.status
        let progress = session.game.progress
        Text("\(status.coins) coins, \(status.gold) gold")
            .font(.subheadline.monospacedDigit())
            .opacity(0.8)
        Button(action: session.rest) {
            Text(progress.packCount > 0 ? "Sell the pack and rest" : "Rest").frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)

        Text("Tools").font(.headline)
        ForEach(Tool.allCases, id: \.self) { tool in
            Row(title: tool.rawValue.capitalized, detail: Self.detail(tool, progress),
                price: progress.price(tool).map { "\($0) coins" } ?? "Best",
                isEnabled: progress.canMake(tool) && progress.price(tool).map { $0 <= progress.coins } ?? false
            ) { session.buy(tool) }
        }

        let stamps = Place.allCases.filter { progress.finds.contains(.stamp($0)) }
        if !stamps.isEmpty {
            StampBook(found: Set(stamps))
            Text("Charms, \(status.charms.count) of \(progress.charmSlots) worn").font(.headline)
            ForEach(stamps, id: \.self) { place in
                Row(title: place.title, detail: place.charm, price: progress.wears(place) ? "Take off" : "Wear",
                    isEnabled: true) { session.toggle(place) }
            }
        }

        Text("Repairs").font(.headline)
        ForEach(Repair.allCases, id: \.self) { repair in
            let done = progress.repairs.contains(repair)
            if done || progress.isAvailable(repair) {
                Row(title: repair.title, detail: repair.use,
                    price: done ? "Done" : "\(repair.gold) gold",
                    isEnabled: !done && progress.gold >= repair.gold
                ) { session.make(repair) }
            }
        }
        if progress.isFinished {
            Button("Read the message again", action: session.readMessage)
        }
    }

    private static func detail(_ tool: Tool, _ progress: GameCore.Progress) -> String {
        let level = "Level \(progress.level(tool) + 1)"
        let isWaiting = progress.price(tool) != nil && !progress.canMake(tool)
        return isWaiting ? "\(level). Better ones need another repair" : level
    }
}

private struct Header: View {
    let title: String
    let close: () -> Void

    var body: some View {
        HStack {
            Text(title).font(.title2.bold())
            Spacer()
            Button("Close", action: close)
        }
    }
}

private struct Row: View {
    let title: String, detail: String, price: String
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(title)
                Text(detail).font(.caption).opacity(0.7)
            }
            Spacer()
            Button(price, action: action)
                .buttonStyle(.bordered)
                .disabled(!isEnabled)
                .accessibilityLabel("\(title), \(price)")
        }
    }
}

private struct LiftScreen: View {
    let session: GameSession

    var body: some View {
        ForEach(session.status.liftDestinations, id: \.self) { stop in
            Button { session.ride(to: stop) } label: {
                Text(stop.title).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
    }
}

private struct Message: View {
    let session: GameSession

    var body: some View {
        Text("The shrine is mended").font(.title2.bold())
        // Paul is writing the real message.
        Text("[Final message goes here]")
        Button("Continue", action: session.closeMessage).buttonStyle(.borderedProminent)
    }
}

/// Always offered below ground, so there is a way home from any spot.
private struct GoHome: View {
    @Bindable var session: GameSession

    var body: some View {
        Button("Go home", systemImage: "house.fill") { session.isAskingToGoHome = true }
            .labelStyle(.iconOnly)
            .confirmationDialog("Go straight home?", isPresented: $session.isAskingToGoHome, titleVisibility: .visible) {
                Button("Leave half the ore and go", role: .destructive, action: session.giveUp)
            } message: {
                Text("The ore you leave settles back into the rock. You keep all of your gold.")
            }
    }
}

/// The fifteen travel stamps, with empty places for those still hidden.
private struct StampBook: View {
    let found: Set<Place>

    var body: some View {
        Text("Travel stamps, \(found.count) of \(Place.allCases.count)").font(.headline)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
            ForEach(Place.allCases, id: \.self) { place in
                let isFound = found.contains(place)
                if let picture = StampPictures.shared[isFound ? "stamp_\(place.partName)" : "stamp_empty"] {
                    Image(uiImage: picture)
                        .resizable()
                        .scaledToFit()
                        .accessibilityLabel(isFound ? place.title : "Not found yet")
                }
            }
        }
        // The stamps are printed in dark inks, which need paper under them.
        .padding(10)
        .background(Color(red: 0.918, green: 0.851, blue: 0.690), in: .rect(cornerRadius: 10))
    }
}
