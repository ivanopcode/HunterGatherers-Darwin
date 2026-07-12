// swift-tools-version: 6.0
import PackageDescription

// tundra-relay: the multiplayer relay for Tundra Clans.
//
// The ROOT package is the `RelayProtocol` wire library — zero dependencies, no Apple-only
// frameworks — consumed by both the app (via this repo's git URL) and the server. The Hummingbird
// relay server lives in ./server as a SEPARATE package so the iOS app never pulls server-side
// dependencies (SwiftNIO / Hummingbird) into its build graph.
let package = Package(
    name: "tundra-relay",
    platforms: [
        .iOS(.v15),
        .macOS(.v12)
    ],
    products: [
        .library(name: "RelayProtocol", targets: ["RelayProtocol"])
    ],
    targets: [
        .target(name: "RelayProtocol"),
        .testTarget(name: "RelayProtocolTests", dependencies: ["RelayProtocol"])
    ]
)
