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
        .package(url: "https://github.com/relux-works/swift-relux.git", .upToNextMajor(from: "9.2.0"))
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
                .product(name: "Relux", package: "swift-relux")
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
                .product(name: "Relux", package: "swift-relux")
            ],
            path: "GameLoopTests"
        )
    ]
)
