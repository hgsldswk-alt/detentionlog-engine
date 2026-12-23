// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DetentionEngine",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [.library(name: "DetentionEngine", targets: ["DetentionEngine"])],
    targets: [
        .target(name: "DetentionEngine"),
        .testTarget(name: "DetentionEngineTests", dependencies: ["DetentionEngine"]),
    ]
)
