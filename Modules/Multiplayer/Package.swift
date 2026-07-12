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
        ),
        .library(
            name: "MultiplayerRelay",
            targets: ["MultiplayerRelay"]
        )
    ],
    dependencies: [
        .package(name: "HunterGatherersCore", path: "../HunterGatherersCore"),
        .package(url: "https://github.com/relux-works/tundra-relay.git", from: "0.1.0")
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
        .target(
            name: "MultiplayerRelay",
            dependencies: [
                "MultiplayerAPI",
                .product(name: "RelayProtocol", package: "tundra-relay")
            ],
            path: "Sources/Relay"
        ),
        .testTarget(
            name: "MultiplayerCoreTests",
            dependencies: [
                "MultiplayerCore",
                "MultiplayerRelay",
                .product(name: "RelayProtocol", package: "tundra-relay")
            ],
            path: "Tests/MultiplayerCoreTests"
        ),
        .testTarget(
            name: "MultiplayerRelayTests",
            dependencies: [
                "MultiplayerRelay",
                "MultiplayerAPI",
                "MultiplayerCore",
                .product(name: "RelayProtocol", package: "tundra-relay"),
                .product(name: "HunterGatherersCore", package: "HunterGatherersCore")
            ],
            path: "Tests/MultiplayerRelayTests"
        )
    ]
)
