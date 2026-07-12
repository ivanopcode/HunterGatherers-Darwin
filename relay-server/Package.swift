// swift-tools-version: 6.0
import PackageDescription

// tundra-relay: the game-agnostic WebSocket relay server for Tundra Clans multiplayer.
// Depends only on RelayProtocol (opaque frames + membership) — never on the game types.
// Destined for the relux-works/tundra-relay repo; RelayProtocol is a path dep locally and will
// become a product of that same repo.
let package = Package(
    name: "tundra-relay-server",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(name: "RelayProtocol", path: "../Modules/RelayProtocol"),
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.0.0"),
        .package(url: "https://github.com/hummingbird-project/hummingbird-websocket.git", from: "2.0.0")
    ],
    targets: [
        .executableTarget(
            name: "tundra-relay-server",
            dependencies: [
                .product(name: "RelayProtocol", package: "RelayProtocol"),
                .product(name: "Hummingbird", package: "hummingbird"),
                .product(name: "HummingbirdWebSocket", package: "hummingbird-websocket")
            ],
            path: "Sources/tundra-relay-server"
        )
    ]
)
