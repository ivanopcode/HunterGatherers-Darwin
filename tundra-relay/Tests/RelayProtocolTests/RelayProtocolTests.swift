import Testing
import Foundation
@testable import RelayProtocol

@Suite("RelayProtocol wire format")
struct RelayProtocolTests {
    @Test func roundTripsUpstreamTargetedFrame() throws {
        let msg = RelayUpstream.data(RelayFrame(
            targets: [RelayPeerID("a"), RelayPeerID("b")],
            payload: Data([1, 2, 3, 4])
        ))
        let decoded = try RelayCoding.decode(RelayUpstream.self, from: RelayCoding.encode(msg))
        #expect(decoded == msg)
    }

    @Test func roundTripsUpstreamBroadcastFrame() throws {
        let msg = RelayUpstream.data(RelayFrame(targets: nil, payload: Data("hello".utf8)))
        let decoded = try RelayCoding.decode(RelayUpstream.self, from: RelayCoding.encode(msg))
        #expect(decoded == msg)
        if case let .data(frame) = decoded { #expect(frame.targets == nil) }
    }

    @Test func roundTripsAllDownstreamVariants() throws {
        let cases: [RelayDownstream] = [
            .welcome(localPeer: RelayPeerID("me"), peers: [RelayPeerID("x"), RelayPeerID("y")]),
            .peerJoined(RelayPeerID("x")),
            .peerLeft(RelayPeerID("y")),
            .data(from: RelayPeerID("x"), payload: Data([9, 9, 9]))
        ]
        for message in cases {
            let decoded = try RelayCoding.decode(RelayDownstream.self, from: RelayCoding.encode(message))
            #expect(decoded == message)
        }
    }

    @Test func peerAndClientIdsAreStringBacked() {
        #expect(RelayPeerID("p1").value == "p1")
        #expect(RelayClientID("c1").description == "c1")
    }
}
