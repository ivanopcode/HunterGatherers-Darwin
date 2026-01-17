import Foundation
import HunterGatherersCore

/// A handshake payload used to map an ephemeral `PeerID` to a stable `ClientID`.
///
/// This message is processed out-of-band (even when session IDs differ) to support reconnects and
/// missed lifecycle events.
public struct HelloPayload: Codable, Sendable, Equatable {
    /// Protocol version understood by the sender.
    public let protocolVersion: Int
    /// Optional app version for diagnostics.
    public let appVersion: String?
    /// Stable client identity (persisted by the app, e.g. Keychain).
    public let clientID: ClientID
    /// Human-friendly name shown in lobby UI.
    public let displayName: String

    /// Creates a handshake payload.
    public init(
        protocolVersion: Int = MultiplayerProtocolVersion.current,
        appVersion: String? = nil,
        clientID: ClientID,
        displayName: String
    ) {
        self.protocolVersion = protocolVersion
        self.appVersion = appVersion
        self.clientID = clientID
        self.displayName = displayName
    }
}

/// A proposed command submitted by a non-authoritative peer.
///
/// The host validates the proposal and broadcasts a committed command with a canonical sequence number.
public struct CommandProposedPayload: Codable, Sendable, Equatable {
    /// Unique identifier for correlating proposal/commit.
    public let commandID: UUID
    /// The proposer's last applied committed sequence number.
    ///
    /// Used to reject commands from clients that are behind the host ("never play in the void").
    public let baseSeq: Int
    /// The proposed command (player intent).
    public let command: GameCommand

    /// Creates a command proposal payload.
    public init(commandID: UUID, baseSeq: Int, command: GameCommand) {
        self.commandID = commandID
        self.baseSeq = baseSeq
        self.command = command
    }
}

/// A command committed by the host (authority).
///
/// All peers apply committed commands in strictly increasing `seq` order.
public struct CommandCommittedPayload: Codable, Sendable, Equatable {
    /// Canonical sequence number assigned by the host.
    public let seq: Int
    /// Correlates back to the original proposer command ID.
    public let commandID: UUID
    /// The committed command.
    public let command: GameCommand

    /// Creates a committed command payload.
    public init(seq: Int, commandID: UUID, command: GameCommand) {
        self.seq = seq
        self.commandID = commandID
        self.command = command
    }
}

/// A rejection payload for a proposed command.
public struct RejectCommandPayload: Codable, Sendable, Equatable {
    /// The rejected command identifier.
    public let commandID: UUID
    /// Human-readable reason for the rejection.
    public let reason: String

    /// Creates a command rejection payload.
    public init(commandID: UUID, reason: String) {
        self.commandID = commandID
        self.reason = reason
    }
}

/// Requests a sync of committed commands from a specific sequence number.
public struct SyncRequestPayload: Codable, Sendable, Equatable {
    /// The first sequence number requested.
    public let fromSeq: Int

    /// Creates a sync request.
    public init(fromSeq: Int) {
        self.fromSeq = fromSeq
    }
}

/// A committed command entry used in sync responses.
public struct CommittedCommand: Codable, Sendable, Equatable {
    /// Canonical sequence number assigned by the host.
    public let seq: Int
    /// Correlates back to the original proposer command ID.
    public let commandID: UUID
    /// The committed command.
    public let command: GameCommand

    /// Creates a committed command entry.
    public init(seq: Int, commandID: UUID, command: GameCommand) {
        self.seq = seq
        self.commandID = commandID
        self.command = command
    }
}

/// Contains the full match manifest and a list of committed commands.
///
/// Used for late joins, reconnects, and recovery resync.
public struct SyncResponsePayload: Codable, Sendable, Equatable {
    /// Canonical match configuration.
    public let manifest: SessionManifest
    /// Committed command log entries.
    public let committed: [CommittedCommand]

    /// Creates a sync response payload.
    public init(manifest: SessionManifest, committed: [CommittedCommand]) {
        self.manifest = manifest
        self.committed = committed
    }
}

/// Heartbeat message used to detect connectivity issues and desync.
///
/// The host periodically sends `ping` messages. Clients respond with `pong`.
public struct PingPayload: Codable, Sendable, Equatable {
    /// Nonce used to correlate pings and pongs.
    public let nonce: UUID
    /// Stable identity of the sender.
    public let clientID: ClientID
    /// The currently active match session, if any.
    ///
    /// When the host is in the lobby (no match), this is `nil`.
    public let activeMatchSessionID: UUID?
    /// Last committed sequence number applied by the host.
    public let lastAppliedSeq: Int
    /// A digest of the committed command log up to `lastAppliedSeq` on the host.
    ///
    /// Used for desync detection and recovery. Optional to allow forward-compatible evolution.
    public let appliedCommandsHash: String?
    /// If non-`nil`, identifies the seated player whose disconnect caused the match to pause.
    public let pausedClientID: ClientID?
    /// If non-`nil`, identifies the seated player whose network instability caused the match to pause.
    public let pausedForNetworkUnstableClientID: ClientID?

    /// Creates a ping heartbeat payload.
    public init(
        nonce: UUID = UUID(),
        clientID: ClientID,
        activeMatchSessionID: UUID? = nil,
        lastAppliedSeq: Int,
        appliedCommandsHash: String? = nil,
        pausedClientID: ClientID? = nil,
        pausedForNetworkUnstableClientID: ClientID? = nil
    ) {
        self.nonce = nonce
        self.clientID = clientID
        self.activeMatchSessionID = activeMatchSessionID
        self.lastAppliedSeq = lastAppliedSeq
        self.appliedCommandsHash = appliedCommandsHash
        self.pausedClientID = pausedClientID
        self.pausedForNetworkUnstableClientID = pausedForNetworkUnstableClientID
    }
}

/// Response to a `ping` heartbeat.
public struct PongPayload: Codable, Sendable, Equatable {
    /// Nonce copied from the original ping.
    public let nonce: UUID
    /// Stable identity of the responder.
    public let clientID: ClientID
    /// Last committed sequence number applied by the responder.
    public let lastAppliedSeq: Int

    /// Creates a pong heartbeat payload.
    public init(nonce: UUID, clientID: ClientID, lastAppliedSeq: Int) {
        self.nonce = nonce
        self.clientID = clientID
        self.lastAppliedSeq = lastAppliedSeq
    }
}

/// Indicates whether a client considers its network connection stable enough to play.
///
/// This is an out-of-band signal (like `hello` / `ping` / `pong`) intended to proactively pause the match
/// during transient network changes (Wi‑Fi ↔ cellular, brief disconnects, etc.) to avoid "moves in the void".
public struct ClientStatusPayload: Codable, Sendable, Equatable {
    /// Stable identity of the reporting client.
    public let clientID: ClientID
    /// Monotonically increasing sequence number for this client status stream.
    ///
    /// Used to ignore out-of-order or duplicated delivery.
    public let seq: Int
    /// Whether the client considers the connection stable.
    public let isStable: Bool
    /// Optional human-readable diagnostics (not intended for gameplay logic).
    public let reason: String?
    /// The currently active match session, if any.
    ///
    /// When the client is in the lobby (no match), this is `nil`.
    public let activeMatchSessionID: UUID?

    /// Creates a client status payload.
    public init(
        clientID: ClientID,
        seq: Int,
        isStable: Bool,
        reason: String? = nil,
        activeMatchSessionID: UUID? = nil
    ) {
        self.clientID = clientID
        self.seq = seq
        self.isStable = isStable
        self.reason = reason
        self.activeMatchSessionID = activeMatchSessionID
    }
}

/// Indicates that a match ended and peers should return to lobby mode.
public struct MatchEndedPayload: Codable, Sendable, Equatable {
    /// Stable identity of the client that ended the match.
    public let endedByClientID: ClientID
    /// Optional message to display to peers.
    public let message: String?

    /// Creates a match-ended payload.
    public init(endedByClientID: ClientID, message: String? = nil) {
        self.endedByClientID = endedByClientID
        self.message = message
    }
}

/// Canonical lobby representation for a connected participant.
///
/// The lobby is host-authoritative: peers send `LobbyUpdatePayload` and the host broadcasts `LobbySnapshotPayload`.
public struct LobbyPlayerInfo: Codable, Sendable, Equatable, Identifiable {
    /// Stable identity for this player.
    public let clientID: ClientID
    /// Player-entered display name.
    public var displayName: String
    /// Optional preferred seat color.
    public var preferredColor: PlayerColor?
    /// Whether the player has marked themselves ready.
    public var isReady: Bool
    /// Whether the player is currently connected at the transport level.
    public var isConnected: Bool

    /// Creates a lobby player row.
    public init(
        clientID: ClientID,
        displayName: String,
        preferredColor: PlayerColor? = nil,
        isReady: Bool = false,
        isConnected: Bool = true
    ) {
        self.clientID = clientID
        self.displayName = displayName
        self.preferredColor = preferredColor
        self.isReady = isReady
        self.isConnected = isConnected
    }

    /// Identifiable conformance for SwiftUI lists.
    public var id: ClientID { clientID }
}

/// A player's lobby update submitted to the lobby host.
public struct LobbyUpdatePayload: Codable, Sendable, Equatable {
    /// Stable identity of the sender.
    public let clientID: ClientID
    /// Updated display name.
    public let displayName: String
    /// Updated preferred color.
    public let preferredColor: PlayerColor?
    /// Updated ready flag.
    public let isReady: Bool

    /// Creates a lobby update payload.
    public init(clientID: ClientID, displayName: String, preferredColor: PlayerColor?, isReady: Bool) {
        self.clientID = clientID
        self.displayName = displayName
        self.preferredColor = preferredColor
        self.isReady = isReady
    }
}

/// A host-authoritative snapshot of the lobby state.
public struct LobbySnapshotPayload: Codable, Sendable, Equatable {
    /// Stable identity of the elected lobby host.
    public let hostClientID: ClientID
    /// Current lobby players and their state.
    public let players: [LobbyPlayerInfo]

    /// Creates a lobby snapshot payload.
    public init(hostClientID: ClientID, players: [LobbyPlayerInfo]) {
        self.hostClientID = hostClientID
        self.players = players
    }
}

/// All multiplayer wire protocol message kinds.
///
/// These payloads are wrapped in a `MultiplayerEnvelope` for transport.
public enum MultiplayerPayload: Codable, Sendable, Equatable {
    /// Handshake mapping `PeerID` → `ClientID`.
    case hello(HelloPayload)
    /// Match manifest broadcast by the host.
    case manifest(SessionManifest)
    /// Lobby update sent by a player to the lobby host.
    case lobbyUpdate(LobbyUpdatePayload)
    /// Lobby snapshot broadcast by the lobby host.
    case lobbySnapshot(LobbySnapshotPayload)
    /// Proposed command sent to the host.
    case commandProposed(CommandProposedPayload)
    /// Committed command broadcast by the host.
    case commandCommitted(CommandCommittedPayload)
    /// Rejection of a proposed command.
    case rejectCommand(RejectCommandPayload)
    /// Sync request sent to the host.
    case syncRequest(SyncRequestPayload)
    /// Sync response sent by the host.
    case syncResponse(SyncResponsePayload)
    /// Indicates the match ended.
    case matchEnded(MatchEndedPayload)
    /// Host heartbeat.
    case ping(PingPayload)
    /// Client heartbeat response.
    case pong(PongPayload)
    /// Client connection status update ("I'm unstable / I'm stable again").
    case clientStatus(ClientStatusPayload)
}

/// A versioned envelope for all multiplayer messages.
///
/// The `sessionID` scopes lobby vs match messages:
/// - Lobby: a sentinel UUID (`00000000-0000-0000-0000-000000000000`)
/// - Match: `SessionManifest.sessionID` (new UUID per match)
public struct MultiplayerEnvelope: Codable, Sendable, Equatable {
    /// Multiplayer protocol version.
    public let protocolVersion: Int
    /// Session scope of the message (lobby vs match).
    public let sessionID: UUID
    /// Transport-scoped sender identifier.
    public let sender: PeerID
    /// Unique identifier for this envelope instance.
    public let messageID: UUID
    /// Timestamp when the sender created the envelope.
    public let sentAt: Date
    /// Typed payload.
    public let payload: MultiplayerPayload

    /// Creates a multiplayer envelope.
    public init(
        protocolVersion: Int = MultiplayerProtocolVersion.current,
        sessionID: UUID,
        sender: PeerID,
        messageID: UUID = UUID(),
        sentAt: Date = Date(),
        payload: MultiplayerPayload
    ) {
        self.protocolVersion = protocolVersion
        self.sessionID = sessionID
        self.sender = sender
        self.messageID = messageID
        self.sentAt = sentAt
        self.payload = payload
    }
}
