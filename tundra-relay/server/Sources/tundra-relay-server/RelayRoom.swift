import Foundation
import RelayProtocol

/// One relay room: tracks connected peers and forwards opaque frames between them.
///
/// This is the entire "game logic" of the server: there is none. The room only knows peers and
/// moves opaque payloads, mirroring the client-side in-memory relay hub used in the transport tests.
actor RelayRoom {
    private struct Connection {
        let send: @Sendable (RelayDownstream) async -> Void
    }

    private var connections: [RelayPeerID: Connection] = [:]

    /// Adds a peer: sends it a welcome with the current roster, and notifies the others.
    func join(peer: RelayPeerID, send: @escaping @Sendable (RelayDownstream) async -> Void) async {
        let existing = Array(connections.keys)
        connections[peer] = Connection(send: send)
        await send(.welcome(localPeer: peer, peers: existing))
        for (id, connection) in connections where id != peer {
            await connection.send(.peerJoined(peer))
        }
    }

    /// Removes a peer and notifies the others.
    func leave(peer: RelayPeerID) async {
        guard connections.removeValue(forKey: peer) != nil else { return }
        for (_, connection) in connections {
            await connection.send(.peerLeft(peer))
        }
    }

    /// Forwards an opaque frame to its targets (or to all other peers when `targets == nil`).
    func route(from sender: RelayPeerID, frame: RelayFrame) async {
        let targets = frame.targets ?? connections.keys.filter { $0 != sender }
        let message = RelayDownstream.data(from: sender, payload: frame.payload)
        for id in targets where id != sender {
            await connections[id]?.send(message)
        }
    }

    var isEmpty: Bool { connections.isEmpty }
}

/// Registry of rooms keyed by join code. Rooms are created on demand and dropped when empty.
actor RoomRegistry {
    private var rooms: [String: RelayRoom] = [:]

    func room(for code: String) -> RelayRoom {
        if let room = rooms[code] { return room }
        let room = RelayRoom()
        rooms[code] = room
        return room
    }

    func dropIfEmpty(_ code: String) async {
        if let room = rooms[code], await room.isEmpty {
            rooms[code] = nil
        }
    }
}
