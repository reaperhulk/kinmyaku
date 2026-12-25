// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Story",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "Story", targets: ["Story"])],
    dependencies: [.package(path: "../GameCore"), .package(path: "../Puppets")],
    targets: [
        .target(name: "Story", dependencies: ["GameCore", "Puppets", .product(name: "Scenery", package: "GameCore")]),
        // Writes every frame of a scene to a file, for the films made by Art/story/film.py.
        .executableTarget(name: "StoryDump", dependencies: ["Story", "GameCore", "Puppets", .product(name: "Scenery", package: "GameCore")]),
        .testTarget(name: "StoryTests", dependencies: ["Story", "GameCore", "Puppets", .product(name: "Scenery", package: "GameCore")]),
    ]
)
