import SwiftUI

@main
struct KinmyakuApp: App {
    var body: some Scene {
        WindowGroup {
            GameScreen()
                .ignoresSafeArea()
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
        }
    }
}

private struct GameScreen: UIViewRepresentable {
    func makeUIView(context: Context) -> GameView { GameView() }
    func updateUIView(_ view: GameView, context: Context) {}
}
