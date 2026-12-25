// swift-tools-version: 6.2
import PackageDescription

let strict: [SwiftSetting] = [.treatAllWarnings(as: .error)]

let package = Package(
    name: "mac-kit",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "MacKit", targets: ["MacKit"]),
        .library(name: "MacKitUpdates", targets: ["MacKitUpdates"]),
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.1"),
    ],
    targets: [
        .target(name: "MacKit", swiftSettings: strict),
        .target(name: "MacKitUpdates", dependencies: ["MacKit", .product(name: "Sparkle", package: "Sparkle")], swiftSettings: strict),
        .testTarget(name: "MacKitTests", dependencies: ["MacKit"], swiftSettings: strict),
        .testTarget(name: "MacKitUpdatesTests", dependencies: ["MacKitUpdates"], swiftSettings: strict),
    ]
)
