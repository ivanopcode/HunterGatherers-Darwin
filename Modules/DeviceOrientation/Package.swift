// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DeviceOrientation",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        // API module - protocols, snapshots, actions (stable, rarely changes)
        .library(
            name: "DeviceOrientationAPI",
            targets: ["DeviceOrientationAPI"]
        ),
        // Impl module - concrete implementations (changes frequently)
        .library(
            name: "DeviceOrientation",
            targets: ["DeviceOrientation"]
        )
    ],
    dependencies: [
        .package(name: "darwin-relux", path: "../../.packages/darwin-relux"),
        .package(name: "swiftui-relux", path: "../../.packages/swiftui-relux")
    ],
    targets: [
        // API target - minimal dependencies, exposes contracts only
        .target(
            name: "DeviceOrientationAPI",
            dependencies: [
                .product(name: "Relux", package: "darwin-relux"),
                .product(name: "SwiftUIRelux", package: "swiftui-relux")
            ],
            path: "Sources/API"
        ),
        // Implementation target - depends on API, contains concrete types
        .target(
            name: "DeviceOrientation",
            dependencies: [
                "DeviceOrientationAPI",
                .product(name: "Relux", package: "darwin-relux")
            ],
            path: "Sources/Impl"
        ),
        // Tests target - tests the implementation
        .testTarget(
            name: "DeviceOrientationTests",
            dependencies: ["DeviceOrientation"],
            path: "Tests/DeviceOrientationTests"
        )
    ]
)
