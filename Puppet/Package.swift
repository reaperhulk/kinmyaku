// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Puppet",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "Puppet", targets: ["Puppet"])],
    targets: [
        .target(name: "Puppet"),
        .testTarget(name: "PuppetTests", dependencies: ["Puppet"]),
    ])
