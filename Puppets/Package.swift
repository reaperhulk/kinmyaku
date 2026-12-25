// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Puppets",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "Puppets", targets: ["Puppets"])],
    dependencies: [.package(path: "../GameCore")],
    targets: [
        .target(name: "Puppets", dependencies: ["GameCore"]),
        .executableTarget(name: "PuppetPreview", dependencies: ["Puppets", "GameCore"]),
        .executableTarget(name: "CreaturePreview", dependencies: ["Puppets", "GameCore", .product(name: "Scenery", package: "GameCore")]),
        // Writes what the app would draw to a file, for the stills made by Art/preview.
        .executableTarget(name: "SceneDump", dependencies: ["Puppets", "GameCore", .product(name: "Scenery", package: "GameCore")]),
        .executableTarget(name: "VillagerPreview", dependencies: ["Puppets", "GameCore"]),
        .testTarget(name: "PuppetsTests", dependencies: ["Puppets", "GameCore"]),
    ]
)
