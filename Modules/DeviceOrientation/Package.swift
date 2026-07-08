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
        .package(url: "https://github.com/relux-works/swift-relux.git", .upToNextMajor(from: "9.2.0")),
        .package(url: "https://github.com/relux-works/swiftui-relux.git", .upToNextMajor(from: "8.0.6"))
    ],
    targets: [
        // API target - minimal dependencies, exposes contracts only
        .target(
            name: "DeviceOrientationAPI",
            dependencies: [
                .product(name: "Relux", package: "swift-relux"),
                .product(name: "SwiftUIRelux", package: "swiftui-relux")
            ],
            path: "Sources/API"
        ),
        // Implementation target - depends on API, contains concrete types
        .target(
            name: "DeviceOrientation",
            dependencies: [
                "DeviceOrientationAPI",
                .product(name: "Relux", package: "swift-relux")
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
