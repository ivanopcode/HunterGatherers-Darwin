import Foundation
import MultiplayerAPI
import HunterGatherersCore

/// Host-authoritative view of lobby state suitable for UI.
public struct MultiplayerLobbySnapshot: Sendable, Equatable {
    /// Stable identity of the elected lobby host.
    public let hostClientID: ClientID
    /// Current lobby players and their status.
    public let players: [LobbyPlayerInfo]

    /// Creates a lobby snapshot.
    public init(hostClientID: ClientID, players: [LobbyPlayerInfo]) {
        self.hostClientID = hostClientID
        self.players = players
    }
}

/// Transport connectivity state as observed by `MultiplayerEngine`.
public enum MultiplayerConnectionState: Sendable, Equatable {
    /// No active connection attempt.
    case idle
    /// Connecting and/or discovering a session.
    case connecting
    /// Connected with a known local peer and set of other peers.
    case connected(localPeer: PeerID, peers: Set<PeerID>)
    /// Disconnected from the transport.
    case disconnected(reason: DisconnectReason?)
}

/// High-level sync state between local engine and the match host.
public enum MultiplayerSyncState: Sendable, Equatable {
    /// Waiting for the match manifest.
    case awaitingManifest
    /// Manifest received and command log is up to date.
    case synced
}

/// High-level match state for UI.
public enum MultiplayerMatchState: Sendable, Equatable {
    /// In lobby mode (no active manifest).
    case lobby
    /// Match is active and accepting inputs.
    case inMatchRunning
    /// Match is paused (inputs disabled) due to connectivity or resync.
    case paused(reason: MultiplayerPauseReason)
}

/// Reason why a match is paused.
public enum MultiplayerPauseReason: Sendable, Equatable {
    /// The match host is disconnected or heartbeats are stale.
    case hostDisconnected
    /// A seated player is disconnected.
    case playerDisconnected(PlayerColor)
    /// A seated player reported that their network connection is unstable.
    case playerNetworkUnstable(PlayerColor)
    /// The client is resynchronizing from the host.
    case resyncing
}

/// A UI-friendly snapshot of multiplayer state emitted by `MultiplayerEngine`.
///
/// This is intentionally decoupled from transport or game state internals; it is suitable for storage in a
/// Relux `HybridState` and for driving SwiftUI views.
public struct MultiplayerSnapshot: Sendable, Equatable {
    /// Current role (host vs client).
    public let role: MultiplayerRole
    /// Transport connectivity state.
    public let connection: MultiplayerConnectionState
    /// Host/client sync state.
    public let sync: MultiplayerSyncState
    /// High-level match state.
    public let matchState: MultiplayerMatchState

    /// Current manifest, if a match is active.
    public let manifest: SessionManifest?
    /// Current lobby snapshot, if in lobby mode.
    public let lobby: MultiplayerLobbySnapshot?
    /// Current set of transport peers (excluding local peer).
    public let peers: Set<PeerID>
    /// The local transport peer identity, if connected.
    public let localPeerID: PeerID?
    /// The stable local client identity.
    public let localClientID: ClientID
    /// The stable host client identity, if known.
    public let hostClientID: ClientID?

    /// Highest committed sequence number known to this peer.
    public let lastCommittedSeq: Int
    /// Highest committed sequence number that has been applied to the local game loop.
    public let lastAppliedSeq: Int

    /// Creates a multiplayer snapshot.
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
