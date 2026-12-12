import Testing
import Foundation
import MultiplayerAPI
import MultiplayerCore
import HunterGatherersCore
@testable import MultiplayerRelay

/// Runs the real `MultiplayerEngine` over `RelayTransport` (backed by the in-memory relay hub) to
/// prove the engine behaves over the relay exactly as over any other transport — i.e. identical to
/// SharePlay, since all authority lives in the engine and the transport only moves envelopes +
/// membership. This is the engine-level counterpart to the transport-level tests.
@Suite("MultiplayerEngine over RelayTransport (in-memory relay)")
struct EngineOverRelayTests {
    private func makeManifest(sessionID: UUID, hostClient: ClientID, clientClient: ClientID) -> SessionManifest {
        SessionManifest(
            sessionID: sessionID,
            hostClientID: hostClient,
            rulesVersion: "TEST_RULES",
            tileDatabase: TileDatabaseIdentity(resourceName: "tile_db_new.json", sha256: "TEST_SHA"),
            startCoordinate: .init(x: 0, y: 0),
            decks: TileDeckSetDTO(startTileID: "START_01", regularDeck: ["T1"], menhirDeck: []),
            players: [
                PlayerAssignment(clientID: hostClient, playerColor: .yellow),
                PlayerAssignment(clientID: clientClient, playerColor: .red)
            ]
        )
    }

    private func waitUntil(_ condition: @escaping @Sendable () async -> Bool) async -> Bool {
        for _ in 0..<120 {
            if await condition() { return true }
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
        return await condition()
    }

    private func engine(_ clientID: ClientID, hub: InMemoryRelayHub) -> MultiplayerEngine {
        MultiplayerEngine(
            transport: RelayTransport(socket: InMemoryWebSocketClient(hub: hub, clientID: clientID.rawValue)),
            localClientID: clientID
        )
    }

    @Test func clientSyncsWithHostOverRelay() async throws {
        let hub = InMemoryRelayHub()
        let host = engine("hostClient", hub: hub)
        let client = engine("clientClient", hub: hub)
        let sessionID = UUID()

        try await host.startHosting(manifest: makeManifest(sessionID: sessionID, hostClient: "hostClient", clientClient: "clientClient"))
        try await client.startClient()

        let synced = await waitUntil {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }
        #expect(synced)

        await host.stop()
        await client.stop()
    }

    @Test func committedCommandPropagatesOverRelay() async throws {
        let hub = InMemoryRelayHub()
        let host = engine("hostClient", hub: hub)
        let client = engine("clientClient", hub: hub)
        let sessionID = UUID()

        try await host.startHosting(manifest: makeManifest(sessionID: sessionID, hostClient: "hostClient", clientClient: "clientClient"))
        try await client.startClient()

        _ = await waitUntil {
            await client.currentSnapshot().sync == .synced
        }

        try await client.submit(.passMeepleAction)

        let applied = await waitUntil {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.lastAppliedSeq >= 1 && clientSnapshot.lastAppliedSeq >= 1
        }
        #expect(applied)

        await host.stop()
        await client.stop()
    }

    /// Two real engines join a deployed relay over WebSockets, sync a manifest, and commit a command.
    /// This is a live engine/transport smoke test; it intentionally does not claim full app-match coverage.
    @Test(.enabled(
        if: ProcessInfo.processInfo.environment["RELAY_E2E_URL"] != nil,
        "Set RELAY_E2E_URL to run against a deployed relay."
    ))
    func committedCommandPropagatesOverLiveServer() async throws {
        let raw = try #require(ProcessInfo.processInfo.environment["RELAY_E2E_URL"])
        let base = try #require(URL(string: raw))
        func transport(_ clientID: String) -> RelayTransport {
            var components = URLComponents(url: base, resolvingAgainstBaseURL: false)!
            var items = components.queryItems ?? []
            items.append(URLQueryItem(name: "room", value: "engine-e2e"))
            items.append(URLQueryItem(name: "client", value: clientID))
            components.queryItems = items
            return RelayTransport(socket: URLSessionWebSocketClient(url: components.url!))
        }

        let host = MultiplayerEngine(transport: transport("hostClient"), localClientID: "hostClient")
        let client = MultiplayerEngine(transport: transport("clientClient"), localClientID: "clientClient")
        let sessionID = UUID()

        try await host.startHosting(manifest: makeManifest(sessionID: sessionID, hostClient: "hostClient", clientClient: "clientClient"))
        try await client.startClient()

        let synced = await waitUntil {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }
        #expect(synced)

        try await client.submit(.passMeepleAction)
        let applied = await waitUntil {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.lastAppliedSeq >= 1 && clientSnapshot.lastAppliedSeq >= 1
        }
        #expect(applied)

        await host.stop()
        await client.stop()
    }
}
