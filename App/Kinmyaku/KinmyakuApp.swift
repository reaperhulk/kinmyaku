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
                #if targetEnvironment(macCatalyst)
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.willTerminateNotification)) { _ in session.save() }
                #endif
                .task { await ScreenArt.prepareForPlay() }
                #if DEBUG || MEASURE
                .task { await Measurement.runIfAsked() }
                #endif
        }
        #if targetEnvironment(macCatalyst)
        // A second window would play the same game twice as fast.
        .commands { CommandGroup(replacing: .newItem) {} }
        #endif
        .onChange(of: scenePhase) { _, phase in
            #if MEASURE
            Leaving.current?.phase("\(phase)", session)
            defer { Leaving.current?.phase("done", session) }
            #endif
            switch phase {
            case .active:
                session.becameActive()
                session.settings.turn.apply()
            case .background:
                session.resignedActive()
                session.save()
            case .inactive: session.resignedActive()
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
