import UIKit

/// Which way up the game is. Anything but automatic also turns the screen while the phone's own rotation is locked.
enum ScreenTurn: String, Codable, CaseIterable, Sendable {
    case automatic, upright, sideways

    var orientations: UIInterfaceOrientationMask {
        switch self {
        case .automatic: .all
        case .upright: [.portrait, .portraitUpsideDown]
        case .sideways: .landscape
        }
    }

    /// The system asks for this whenever it might turn the screen.
    @MainActor private(set) static var current = automatic

    @MainActor func apply() {
        Self.current = self
        #if !targetEnvironment(macCatalyst)
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            for window in scene.windows { window.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations() }
            // An open Duo may keep the way it is held, and then the game simply stays as it is.
            if self != .automatic { scene.requestGeometryUpdate(.iOS(interfaceOrientations: orientations)) }
        }
        #endif
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        ScreenTurn.current.orientations
    }
}
