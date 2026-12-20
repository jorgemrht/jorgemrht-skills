// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "Cart",
    platforms: [.iOS("27.0"), .macOS("27.0")],
    targets: [
        .target(
            name: "Cart",
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(
            name: "CartTests",
            dependencies: ["Cart"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
    ]
)
