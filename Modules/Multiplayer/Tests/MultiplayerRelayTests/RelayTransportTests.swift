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

    private func awaitEnvelope(
        _ transport: RelayTransport,
        timeout: Duration = .milliseconds(300)
    ) async -> MultiplayerEnvelope? {
        await withTaskGroup(of: MultiplayerEnvelope?.self) { group in
            group.addTask {
                for await envelope in transport.incomingEnvelopes { return envelope }
                return nil
            }
            group.addTask {
                try? await Task.sleep(for: timeout)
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
        #expect(localPeer.rawValue.hasPrefix("alice:"))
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
        #expect(peer.rawValue.hasPrefix("bob:"))
        await alice.disconnect()
        await bob.disconnect()
    }

    @Test func broadcastDeliversEnvelopeToOtherPeer() async throws {
        let hub = InMemoryRelayHub()
        let alice = RelayTransport(socket: InMemoryWebSocketClient(hub: hub, clientID: "alice"))
        let bob = RelayTransport(socket: InMemoryWebSocketClient(hub: hub, clientID: "bob"))
        try await alice.connect()
        let aliceConnected = await awaitEvent(alice) { if case .connected = $0 { return true }; return false }
        guard case let .connected(alicePeer, _)? = aliceConnected else {
            Issue.record("expected alice to connect")
            return
        }
        try await bob.connect()
        _ = await awaitEvent(bob) { if case .connected = $0 { return true }; return false }

        let envelope = MultiplayerEnvelope(
            sessionID: UUID(),
            sender: alicePeer,
            payload: .syncRequest(SyncRequestPayload(fromSeq: 7))
        )
        try await alice.broadcast(envelope)

        let received = await awaitEnvelope(bob, timeout: .seconds(2))
        #expect(received == envelope)
        await alice.disconnect()
        await bob.disconnect()
    }

    @Test func stampedDataInfersMembershipWhenPeerJoinedIsMissed() async throws {
        let hub = InMemoryRelayHub()
        await hub.suppressNextPeerJoined(for: RelayClientID("alice"))
        let alice = RelayTransport(socket: InMemoryWebSocketClient(hub: hub, clientID: "alice"))
        let bob = RelayTransport(socket: InMemoryWebSocketClient(hub: hub, clientID: "bob"))

        try await alice.connect()
        _ = await awaitEvent(alice) { if case .connected = $0 { return true }; return false }
        try await bob.connect()
        let bobConnected = await awaitEvent(bob) { if case .connected = $0 { return true }; return false }
        guard case let .connected(bobPeer, _)? = bobConnected else {
            Issue.record("expected bob to connect")
            return
        }

        let envelope = MultiplayerEnvelope(
            sessionID: UUID(),
            sender: bobPeer,
            payload: .hello(HelloPayload(clientID: "bob", displayName: "Bob"))
        )
        try await bob.broadcast(envelope)

        let inferredJoin = await awaitEvent(alice) {
            guard case let .peerJoined(peer) = $0 else { return false }
            return peer == bobPeer
        }
        #expect(inferredJoin == .peerJoined(bobPeer))
        #expect(await awaitEnvelope(alice, timeout: .seconds(2)) == envelope)

        await alice.disconnect()
        await bob.disconnect()
    }

    @Test func targetedSendRejectsUnknownPeer() async throws {
        let hub = InMemoryRelayHub()
        let alice = RelayTransport(socket: InMemoryWebSocketClient(hub: hub, clientID: "alice"))
        try await alice.connect()
        let connected = await awaitEvent(alice) { if case .connected = $0 { return true }; return false }
        guard case let .connected(alicePeer, _)? = connected else {
            Issue.record("expected alice to connect")
            return
        }

        let envelope = MultiplayerEnvelope(
            sessionID: UUID(),
            sender: alicePeer,
            payload: .syncRequest(SyncRequestPayload(fromSeq: 1))
        )

        do {
            try await alice.send(envelope, to: [PeerID("missing")])
            Issue.record("expected peerNotFound")
        } catch let error as MultiplayerTransportError {
            #expect(error == .peerNotFound(PeerID("missing")))
        }

        await alice.disconnect()
    }

    @Test func dropsPayloadWhoseEmbeddedSenderDoesNotMatchRelaySender() async throws {
        let hub = InMemoryRelayHub()
        let bob = RelayTransport(socket: InMemoryWebSocketClient(hub: hub, clientID: "bob"))
        try await bob.connect()
        let connected = await awaitEvent(bob) { if case .connected = $0 { return true }; return false }
        guard case let .connected(bobPeer, _)? = connected else {
            Issue.record("expected bob to connect")
            return
        }

        let attacker = InMemoryWebSocketClient(hub: hub, clientID: "mallory")
        try await attacker.connect()
        _ = await awaitEvent(bob) { if case .peerJoined = $0 { return true }; return false }

        let forgedEnvelope = MultiplayerEnvelope(
            sessionID: UUID(),
            sender: bobPeer,
            payload: .matchEnded(MatchEndedPayload(endedByClientID: ClientID("mallory")))
        )
        let frame = RelayFrame(
            targets: [RelayPeerID(bobPeer.rawValue)],
            payload: try RelayCoding.encode(forgedEnvelope)
        )
        try await attacker.send(try RelayCoding.encode(RelayUpstream.data(frame)))

        #expect(await awaitEnvelope(bob) == nil)

        await attacker.close()
        await bob.disconnect()
    }
}
