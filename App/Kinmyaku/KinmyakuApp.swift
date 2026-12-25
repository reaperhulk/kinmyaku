import SwiftUI

@main
struct KinmyakuApp: App {
    @State private var session = GameSession.standard()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ZStack {
                GameScreen(session: session)
                Overlay(session: session)
            }
            .ignoresSafeArea()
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

private struct GameScreen: UIViewRepresentable {
    let session: GameSession
    func makeUIView(context: Context) -> GameView { GameView(session: session) }
    func updateUIView(_ view: GameView, context: Context) {}
}
