// swift-tools-version: 6.0
import PackageDescription

// The Tundra Clans relay server: a game-agnostic WebSocket relay. Depends only on RelayProtocol
// (the sibling root package) plus Hummingbird — never on the game types. Kept in its own package so
// its server-side dependencies stay out of the iOS app graph.
let package = Package(
    name: "tundra-relay-server",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(name: "tundra-relay", path: ".."),
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.0.0"),
        .package(url: "https://github.com/hummingbird-project/hummingbird-websocket.git", from: "2.0.0")
    ],
    targets: [
        .executableTarget(
            name: "tundra-relay-server",
            dependencies: [
                .product(name: "RelayProtocol", package: "tundra-relay"),
                .product(name: "Hummingbird", package: "hummingbird"),
                .product(name: "HummingbirdWebSocket", package: "hummingbird-websocket")
            ],
            path: "Sources/tundra-relay-server"
        )
    ]
)
