import SwiftUI

@main
struct KinmyakuApp: App {
    @State private var session = GameSession.standard()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            GameWindow(session: session)
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
                .defersSystemGestures(on: [])
                .preferredColorScheme(.dark)
                #if DEBUG || MEASURE
                .task { await Measurement.runIfAsked() }
                #endif
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: session.becameActive()
            case .background: session.save()
            default: break
            }
        }
    }
}

/// The world with the display over it.
struct GameWindow: View {
    let session: GameSession

    var body: some View {
        // The display has the size the world was last given. It must not take part in the layout,
        // or it would hold the world at the old size when the phone is turned or opened.
        GameScreen(session: session)
            .overlay(alignment: .topLeading) { Overlay(session: session) }
            .ignoresSafeArea()
    }
}

private struct GameScreen: UIViewRepresentable {
    let session: GameSession
    func makeUIView(context: Context) -> GameView { GameView(session: session) }
    func updateUIView(_ view: GameView, context: Context) {}
}
