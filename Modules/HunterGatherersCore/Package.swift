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
        ),
        .library(
            name: "HunterGatherersGameLoop",
            targets: ["HunterGatherersGameLoop"]
        )
    ],
    dependencies: [
        .package(name: "darwin-relux", path: "../../.packages/darwin-relux")
    ],
    targets: [
        .target(
            name: "HunterGatherersCore",
            dependencies: [],
            path: "Sources"
        ),
        .target(
            name: "HunterGatherersGameLoop",
            dependencies: [
                "HunterGatherersCore",
                .product(name: "Relux", package: "darwin-relux")
            ],
            path: "GameLoopSources"
        ),
        .testTarget(
            name: "HunterGatherersCoreTests",
            dependencies: ["HunterGatherersCore"],
            path: "Tests"
        ),
        .testTarget(
            name: "HunterGatherersGameLoopTests",
            dependencies: [
                "HunterGatherersGameLoop",
                .product(name: "Relux", package: "darwin-relux")
            ],
            path: "GameLoopTests"
        )
    ]
)
