import Foundation
import MultiplayerAPI

public struct MultiplayerLobbySnapshot: Sendable, Equatable {
    public let hostPeerID: PeerID
    public let players: [LobbyPlayerInfo]

    public init(hostPeerID: PeerID, players: [LobbyPlayerInfo]) {
        self.hostPeerID = hostPeerID
        self.players = players
    }
}

public enum MultiplayerConnectionState: Sendable, Equatable {
    case idle
    case connecting
    case connected(localPeer: PeerID, peers: Set<PeerID>)
    case disconnected(reason: DisconnectReason?)
}

public enum MultiplayerSyncState: Sendable, Equatable {
    case awaitingManifest
    case synced
}

public struct MultiplayerSnapshot: Sendable, Equatable {
    public let role: MultiplayerRole
    public let connection: MultiplayerConnectionState
    public let sync: MultiplayerSyncState

    public let manifest: SessionManifest?
    public let lobby: MultiplayerLobbySnapshot?
    public let peers: Set<PeerID>
    public let localPeerID: PeerID?
    public let hostPeerID: PeerID?

    public let lastCommittedSeq: Int
    public let lastAppliedSeq: Int

    public init(
        role: MultiplayerRole,
        connection: MultiplayerConnectionState,
        sync: MultiplayerSyncState,
        manifest: SessionManifest?,
        lobby: MultiplayerLobbySnapshot?,
        peers: Set<PeerID>,
        localPeerID: PeerID?,
        hostPeerID: PeerID?,
        lastCommittedSeq: Int,
        lastAppliedSeq: Int
    ) {
        self.role = role
        self.connection = connection
        self.sync = sync
        self.manifest = manifest
        self.lobby = lobby
        self.peers = peers
        self.localPeerID = localPeerID
        self.hostPeerID = hostPeerID
        self.lastCommittedSeq = lastCommittedSeq
        self.lastAppliedSeq = lastAppliedSeq
    }
}
