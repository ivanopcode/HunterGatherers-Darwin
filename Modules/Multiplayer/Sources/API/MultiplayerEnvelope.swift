import Foundation
import HunterGatherersCore

public struct HelloPayload: Codable, Sendable, Equatable {
    public let protocolVersion: Int
    public let appVersion: String?
    public let clientID: ClientID
    public let displayName: String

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

public struct CommandProposedPayload: Codable, Sendable, Equatable {
    public let commandID: UUID
    public let baseSeq: Int
    public let command: GameCommand

    public init(commandID: UUID, baseSeq: Int, command: GameCommand) {
        self.commandID = commandID
        self.baseSeq = baseSeq
        self.command = command
    }
}

public struct CommandCommittedPayload: Codable, Sendable, Equatable {
    public let seq: Int
    public let commandID: UUID
    public let command: GameCommand

    public init(seq: Int, commandID: UUID, command: GameCommand) {
        self.seq = seq
        self.commandID = commandID
        self.command = command
    }
}

public struct RejectCommandPayload: Codable, Sendable, Equatable {
    public let commandID: UUID
    public let reason: String

    public init(commandID: UUID, reason: String) {
        self.commandID = commandID
        self.reason = reason
    }
}

public struct SyncRequestPayload: Codable, Sendable, Equatable {
    public let fromSeq: Int

    public init(fromSeq: Int) {
        self.fromSeq = fromSeq
    }
}

public struct CommittedCommand: Codable, Sendable, Equatable {
    public let seq: Int
    public let commandID: UUID
    public let command: GameCommand

    public init(seq: Int, commandID: UUID, command: GameCommand) {
        self.seq = seq
        self.commandID = commandID
        self.command = command
    }
}

public struct SyncResponsePayload: Codable, Sendable, Equatable {
    public let manifest: SessionManifest
    public let committed: [CommittedCommand]

    public init(manifest: SessionManifest, committed: [CommittedCommand]) {
        self.manifest = manifest
        self.committed = committed
    }
}

public struct PingPayload: Codable, Sendable, Equatable {
    public let nonce: UUID
    public let clientID: ClientID
    /// The currently active match session, if any.
    ///
    /// When the host is in the lobby (no match), this is `nil`.
    public let activeMatchSessionID: UUID?
    public let lastAppliedSeq: Int
    /// A digest of the committed command log up to `lastAppliedSeq` on the host.
    ///
    /// Used for desync detection and recovery. Optional to allow forward-compatible evolution.
    public let appliedCommandsHash: String?
    public let pausedClientID: ClientID?

    public init(
        nonce: UUID = UUID(),
        clientID: ClientID,
        activeMatchSessionID: UUID? = nil,
        lastAppliedSeq: Int,
        appliedCommandsHash: String? = nil,
        pausedClientID: ClientID? = nil
    ) {
        self.nonce = nonce
        self.clientID = clientID
        self.activeMatchSessionID = activeMatchSessionID
        self.lastAppliedSeq = lastAppliedSeq
        self.appliedCommandsHash = appliedCommandsHash
        self.pausedClientID = pausedClientID
    }
}

public struct PongPayload: Codable, Sendable, Equatable {
    public let nonce: UUID
    public let clientID: ClientID
    public let lastAppliedSeq: Int

    public init(nonce: UUID, clientID: ClientID, lastAppliedSeq: Int) {
        self.nonce = nonce
        self.clientID = clientID
        self.lastAppliedSeq = lastAppliedSeq
    }
}

public struct MatchEndedPayload: Codable, Sendable, Equatable {
    public let endedByClientID: ClientID
    public let message: String?

    public init(endedByClientID: ClientID, message: String? = nil) {
        self.endedByClientID = endedByClientID
        self.message = message
    }
}

public struct LobbyPlayerInfo: Codable, Sendable, Equatable, Identifiable {
    public let clientID: ClientID
    public var displayName: String
    public var preferredColor: PlayerColor?
    public var isReady: Bool
    public var isConnected: Bool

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

    public var id: ClientID { clientID }
}

public struct LobbyUpdatePayload: Codable, Sendable, Equatable {
    public let clientID: ClientID
    public let displayName: String
    public let preferredColor: PlayerColor?
    public let isReady: Bool

    public init(clientID: ClientID, displayName: String, preferredColor: PlayerColor?, isReady: Bool) {
        self.clientID = clientID
        self.displayName = displayName
        self.preferredColor = preferredColor
        self.isReady = isReady
    }
}

public struct LobbySnapshotPayload: Codable, Sendable, Equatable {
    public let hostClientID: ClientID
    public let players: [LobbyPlayerInfo]

    public init(hostClientID: ClientID, players: [LobbyPlayerInfo]) {
        self.hostClientID = hostClientID
        self.players = players
    }
}

public enum MultiplayerPayload: Codable, Sendable, Equatable {
    case hello(HelloPayload)
    case manifest(SessionManifest)
    case lobbyUpdate(LobbyUpdatePayload)
    case lobbySnapshot(LobbySnapshotPayload)
    case commandProposed(CommandProposedPayload)
    case commandCommitted(CommandCommittedPayload)
    case rejectCommand(RejectCommandPayload)
    case syncRequest(SyncRequestPayload)
    case syncResponse(SyncResponsePayload)
    case matchEnded(MatchEndedPayload)
    case ping(PingPayload)
    case pong(PongPayload)
}

public struct MultiplayerEnvelope: Codable, Sendable, Equatable {
    public let protocolVersion: Int
    public let sessionID: UUID
    public let sender: PeerID
    public let messageID: UUID
    public let sentAt: Date
    public let payload: MultiplayerPayload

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
