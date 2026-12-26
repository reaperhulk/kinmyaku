import SwiftUI

@main
struct KinmyakuApp: App {
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var session = GameSession.standard()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            GameWindow(session: session)
                .id(ObjectIdentifier(session))
                .onAppear { listen(to: session) }
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
                .defersSystemGestures(on: [])
                .preferredColorScheme(.dark)
                .task { await ScreenArt.prepareForPlay() }
                #if DEBUG || MEASURE
                .task { await Measurement.runIfAsked() }
                #endif
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                session.becameActive()
                session.settings.turn.apply()
            case .background: session.save()
            // The list of apps, a call or the lock button. The game may be thrown out from here without another word.
            case .inactive: session.keep()
            default: break
            }
        }
    }
}

private extension KinmyakuApp {
    func listen(to session: GameSession) {
        session.changeSession = { new in
            listen(to: new)
            self.session = new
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
            .overlay(alignment: .topLeading) {
                #if DEBUG || MEASURE
                if !Soak.isBare { Overlay(session: session) }
                #else
                Overlay(session: session)
                #endif
            }
            .ignoresSafeArea()
    }
}

private struct GameScreen: UIViewRepresentable {
    let session: GameSession
    func makeUIView(context: Context) -> GameView { GameView(session: session) }
    func updateUIView(_ view: GameView, context: Context) {}
}
