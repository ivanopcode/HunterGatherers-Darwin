import Foundation
import MultiplayerAPI
import HunterGatherersCore

public struct MultiplayerLobbySnapshot: Sendable, Equatable {
    public let hostClientID: ClientID
    public let players: [LobbyPlayerInfo]

    public init(hostClientID: ClientID, players: [LobbyPlayerInfo]) {
        self.hostClientID = hostClientID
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

public enum MultiplayerMatchState: Sendable, Equatable {
    case lobby
    case inMatchRunning
    case paused(reason: MultiplayerPauseReason)
}

public enum MultiplayerPauseReason: Sendable, Equatable {
    case hostDisconnected
    case playerDisconnected(PlayerColor)
    case resyncing
}

public struct MultiplayerSnapshot: Sendable, Equatable {
    public let role: MultiplayerRole
    public let connection: MultiplayerConnectionState
    public let sync: MultiplayerSyncState
    public let matchState: MultiplayerMatchState

    public let manifest: SessionManifest?
    public let lobby: MultiplayerLobbySnapshot?
    public let peers: Set<PeerID>
    public let localPeerID: PeerID?
    public let localClientID: ClientID
    public let hostClientID: ClientID?

    public let lastCommittedSeq: Int
    public let lastAppliedSeq: Int

    public init(
        role: MultiplayerRole,
        connection: MultiplayerConnectionState,
        sync: MultiplayerSyncState,
        matchState: MultiplayerMatchState,
        manifest: SessionManifest?,
        lobby: MultiplayerLobbySnapshot?,
        peers: Set<PeerID>,
        localPeerID: PeerID?,
        localClientID: ClientID,
        hostClientID: ClientID?,
        lastCommittedSeq: Int,
        lastAppliedSeq: Int
    ) {
        self.role = role
        self.connection = connection
        self.sync = sync
        self.matchState = matchState
        self.manifest = manifest
        self.lobby = lobby
        self.peers = peers
        self.localPeerID = localPeerID
        self.localClientID = localClientID
        self.hostClientID = hostClientID
        self.lastCommittedSeq = lastCommittedSeq
        self.lastAppliedSeq = lastAppliedSeq
    }
}
