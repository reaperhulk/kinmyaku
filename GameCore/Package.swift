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
        .target(name: "GameCore", resources: [.copy("Rooms"), .copy("Places")]),
        .target(name: "Scenery", dependencies: ["GameCore"]),
        .testTarget(name: "GameCoreTests", dependencies: ["GameCore"], resources: [.copy("Saves"), .copy("Proofs")]),
        .testTarget(name: "SceneryTests", dependencies: ["GameCore", "Scenery"], resources: [.copy("motion.json")]),
    ]
)
