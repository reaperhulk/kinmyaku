// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "GameCore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "GameCore", targets: ["GameCore"]),
        .library(name: "Scenery", targets: ["Scenery"]),
    ],
    targets: [
        .target(name: "GameCore"),
        .target(name: "Scenery", dependencies: ["GameCore"]),
        // Writes what the app would draw to a file, for the stills made by Art/preview.
        .executableTarget(name: "SceneDump", dependencies: ["GameCore", "Scenery"]),
        .testTarget(name: "GameCoreTests", dependencies: ["GameCore"], resources: [.copy("Saves")]),
        .testTarget(name: "SceneryTests", dependencies: ["GameCore", "Scenery"], resources: [.copy("motion.json")]),
    ]
)
