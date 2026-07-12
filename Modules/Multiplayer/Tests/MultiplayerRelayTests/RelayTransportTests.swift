import Testing
import Foundation
import MultiplayerAPI
import RelayProtocol
@testable import MultiplayerRelay

@Suite("RelayTransport over an in-memory relay")
struct RelayTransportTests {
    /// Awaits the first transport event matching a predicate (with a small safety timeout).
    private func awaitEvent(
        _ transport: RelayTransport,
        where predicate: @escaping @Sendable (MultiplayerTransportEvent) -> Bool
    ) async -> MultiplayerTransportEvent? {
        await withTaskGroup(of: MultiplayerTransportEvent?.self) { group in
            group.addTask {
                for await event in transport.events where predicate(event) { return event }
                return nil
            }
            group.addTask {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                return nil
            }
            let result = await group.next() ?? nil
            group.cancelAll()
            return result
        }
    }

    @Test func connectEmitsConnectedWithLocalPeer() async throws {
        let hub = InMemoryRelayHub()
        let transport = RelayTransport(socket: InMemoryWebSocketClient(hub: hub, clientID: "alice"))
        try await transport.connect()

        let event = await awaitEvent(transport) { if case .connected = $0 { return true }; return false }
        guard case let .connected(localPeer, peers)? = event else {
            Issue.record("expected .connected event")
            return
        }
        #expect(localPeer == PeerID("alice"))
        #expect(peers.isEmpty)
        await transport.disconnect()
    }

    @Test func secondPeerJoinIsObserved() async throws {
        let hub = InMemoryRelayHub()
        let alice = RelayTransport(socket: InMemoryWebSocketClient(hub: hub, clientID: "alice"))
        try await alice.connect()
        _ = await awaitEvent(alice) { if case .connected = $0 { return true }; return false }

        let bob = RelayTransport(socket: InMemoryWebSocketClient(hub: hub, clientID: "bob"))
        try await bob.connect()

        let joined = await awaitEvent(alice) { if case .peerJoined = $0 { return true }; return false }
        guard case let .peerJoined(peer)? = joined else {
            Issue.record("expected alice to observe bob joining")
            return
        }
        #expect(peer == PeerID("bob"))
        await alice.disconnect()
        await bob.disconnect()
    }

    @Test func broadcastDeliversEnvelopeToOtherPeer() async throws {
        let hub = InMemoryRelayHub()
        let alice = RelayTransport(socket: InMemoryWebSocketClient(hub: hub, clientID: "alice"))
        let bob = RelayTransport(socket: InMemoryWebSocketClient(hub: hub, clientID: "bob"))
        try await alice.connect()
        try await bob.connect()
        _ = await awaitEvent(bob) { if case .connected = $0 { return true }; return false }

        let envelope = MultiplayerEnvelope(
            sessionID: UUID(),
            sender: PeerID("alice"),
            payload: .syncRequest(SyncRequestPayload(fromSeq: 7))
        )
        try await alice.broadcast(envelope)

        let received = await withTaskGroup(of: MultiplayerEnvelope?.self) { group in
            group.addTask {
                for await incoming in bob.incomingEnvelopes { return incoming }
                return nil
            }
            group.addTask {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                return nil
            }
            let result = await group.next() ?? nil
            group.cancelAll()
            return result
        }
        #expect(received == envelope)
        await alice.disconnect()
        await bob.disconnect()
    }
}
