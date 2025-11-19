// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "HunterGatherersCore",
    platforms: [
        .iOS(.v15),
        .macOS(.v12)
    ],
    products: [
        .library(
            name: "HunterGatherersCore",
            targets: ["HunterGatherersCore"]
        )
    ],
    dependencies: [],
    targets: [
        .target(
            name: "HunterGatherersCore",
            dependencies: [],
            path: "Sources"
        ),
        .testTarget(
            name: "HunterGatherersCoreTests",
            dependencies: ["HunterGatherersCore"],
            path: "Tests"
        )
    ]
)
