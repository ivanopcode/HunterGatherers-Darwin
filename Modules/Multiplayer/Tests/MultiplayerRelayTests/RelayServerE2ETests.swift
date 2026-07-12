import Testing
import Foundation
import MultiplayerAPI
@testable import MultiplayerRelay

/// End-to-end test against a REAL running relay server over a real WebSocket. Skipped unless
/// `RELAY_E2E_URL` is set (e.g. `ws://127.0.0.1:8099/ws`) — see the orchestration in
/// `.temp/EPIC-07`. Proves that RelayTransport + the Hummingbird server relay an envelope
/// end-to-end, not just the in-memory hub.
@Suite("RelayTransport against a live server")
struct RelayServerE2ETests {
    private func url(_ base: URL, client: String) -> URL {
        var components = URLComponents(url: base, resolvingAgainstBaseURL: false)!
        var items = components.queryItems ?? []
        items.append(URLQueryItem(name: "room", value: "e2e"))
        items.append(URLQueryItem(name: "client", value: client))
        components.queryItems = items
        return components.url!
    }

    private func firstEnvelope(_ transport: RelayTransport) async -> MultiplayerEnvelope? {
        await withTaskGroup(of: MultiplayerEnvelope?.self) { group in
            group.addTask { for await e in transport.incomingEnvelopes { return e }; return nil }
            group.addTask { try? await Task.sleep(nanoseconds: 4_000_000_000); return nil }
            let result = await group.next() ?? nil
            group.cancelAll()
            return result
        }
    }

    private func awaitConnected(_ transport: RelayTransport) async {
        _ = await withTaskGroup(of: Bool.self) { group in
            group.addTask {
                for await e in transport.events { if case .connected = e { return true } }
                return false
            }
            group.addTask { try? await Task.sleep(nanoseconds: 4_000_000_000); return false }
            let r = await group.next() ?? false
            group.cancelAll()
            return r
        }
    }

    @Test func liveServerRelaysEnvelopeEndToEnd() async throws {
        guard let raw = ProcessInfo.processInfo.environment["RELAY_E2E_URL"],
              let base = URL(string: raw) else {
            return // skipped: no live server configured
        }

        let alice = RelayTransport(socket: URLSessionWebSocketClient(url: url(base, client: "alice")))
        let bob = RelayTransport(socket: URLSessionWebSocketClient(url: url(base, client: "bob")))
        try await alice.connect()
        try await bob.connect()
        await awaitConnected(alice)
        await awaitConnected(bob)

        let envelope = MultiplayerEnvelope(
            sessionID: UUID(),
            sender: PeerID("alice"),
            payload: .syncRequest(SyncRequestPayload(fromSeq: 42))
        )
        try await alice.broadcast(envelope)

        let received = await firstEnvelope(bob)
        #expect(received == envelope)

        await alice.disconnect()
        await bob.disconnect()
    }
}
