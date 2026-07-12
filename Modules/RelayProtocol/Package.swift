// swift-tools-version: 6.0
import PackageDescription

// RelayProtocol: the wire contract between the Tundra Clans app (RelayTransport) and the relay
// server. Deliberately has ZERO dependencies and no Apple-only frameworks (only Foundation, which
// is available on Linux/Windows Swift) so the exact same types compile in the app, the server, and
// a future Windows client. It carries OPAQUE payloads (encoded MultiplayerEnvelope) + membership,
// so the server never needs the game types.
let package = Package(
    name: "RelayProtocol",
    products: [
        .library(name: "RelayProtocol", targets: ["RelayProtocol"])
    ],
    targets: [
        .target(name: "RelayProtocol"),
        .testTarget(name: "RelayProtocolTests", dependencies: ["RelayProtocol"])
    ]
)
