// swift-tools-version: 6.2
import PackageDescription

let strict: [SwiftSetting] = [.treatAllWarnings(as: .error)]

let package = Package(
    name: "Sprue",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "Sprue", targets: ["Sprue"]),
        .library(name: "SprueUpdates", targets: ["SprueUpdates"]),
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.1"),
    ],
    targets: [
        .target(name: "Sprue", swiftSettings: strict),
        .target(name: "SprueUpdates", dependencies: ["Sprue", .product(name: "Sparkle", package: "Sparkle")], swiftSettings: strict),
        .testTarget(name: "SprueTests", dependencies: ["Sprue"], swiftSettings: strict),
        .testTarget(name: "SprueUpdatesTests", dependencies: ["SprueUpdates"], swiftSettings: strict),
    ]
)
