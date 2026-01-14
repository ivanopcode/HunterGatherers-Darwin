// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Multiplayer",
    platforms: [
        .iOS(.v15),
        .macOS(.v12)
    ],
    products: [
        .library(
            name: "MultiplayerAPI",
            targets: ["MultiplayerAPI"]
        ),
        .library(
            name: "MultiplayerCore",
            targets: ["MultiplayerCore"]
        ),
        .library(
            name: "MultiplayerSharePlay",
            targets: ["MultiplayerSharePlay"]
        )
    ],
    dependencies: [
        .package(name: "HunterGatherersCore", path: "../HunterGatherersCore")
    ],
    targets: [
        .target(
            name: "MultiplayerAPI",
            dependencies: [
                .product(name: "HunterGatherersCore", package: "HunterGatherersCore")
            ],
            path: "Sources/API"
        ),
        .target(
            name: "MultiplayerCore",
            dependencies: ["MultiplayerAPI"],
            path: "Sources/Core"
        ),
        .target(
            name: "MultiplayerSharePlay",
            dependencies: ["MultiplayerAPI"],
            path: "Sources/SharePlay"
        ),
        .testTarget(
            name: "MultiplayerCoreTests",
            dependencies: ["MultiplayerCore"],
            path: "Tests/MultiplayerCoreTests"
        )
    ]
)

