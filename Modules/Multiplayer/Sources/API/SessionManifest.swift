import Foundation
import HunterGatherersCore

/// Identifies the tile database used by a match.
///
/// The hash is used as a compatibility check to ensure all peers are using identical tile definitions.
public struct TileDatabaseIdentity: Codable, Sendable, Equatable {
    /// Resource name of the tile database (e.g. `tile_db.json`).
    public let resourceName: String
    /// SHA-256 hash of the raw database bytes, as a lowercase hex string.
    public let sha256: String

    /// Creates a tile database identity.
    public init(resourceName: String, sha256: String) {
        self.resourceName = resourceName
        self.sha256 = sha256
    }
}

/// Assigns a stable client identity to a game seat (`PlayerColor`).
///
/// Seat ownership is based on `ClientID` (stable) rather than `PeerID` (ephemeral).
public struct PlayerAssignment: Codable, Sendable, Equatable {
    /// The stable client identifier that owns the seat.
    public let clientID: ClientID
    /// The seat color owned by the client.
    public let playerColor: PlayerColor
    /// Optional display name to show in UI.
    public let displayName: String?

    /// Creates a player assignment.
    public init(clientID: ClientID, playerColor: PlayerColor, displayName: String? = nil) {
        self.clientID = clientID
        self.playerColor = playerColor
        self.displayName = displayName
    }
}

/// Deterministic deck ordering for a match.
///
/// v1 uses explicit deck lists (rather than "seed + shuffle") to keep replay deterministic across platforms.
public struct TileDeckSetDTO: Codable, Sendable, Equatable {
    /// Identifier of the start tile.
    public let startTileID: String
    /// Tile identifiers in the order they will be drawn for the regular deck.
    public let regularDeck: [String]
    /// Tile identifiers in the order they will be drawn for the menhir deck.
    public let menhirDeck: [String]

    /// Creates a deterministic deck set.
    public init(startTileID: String, regularDeck: [String], menhirDeck: [String]) {
        self.startTileID = startTileID
        self.regularDeck = regularDeck
        self.menhirDeck = menhirDeck
    }
}

/// Canonical configuration for a multiplayer match.
///
/// The match host generates the manifest and distributes it to all peers.
/// If all peers replay the same committed command log against the same manifest, they should converge.
public struct SessionManifest: Codable, Sendable, Equatable {
    /// Multiplayer protocol version used for this match.
    public let protocolVersion: Int
    /// Unique identifier for this match session.
    ///
    /// A new `sessionID` is generated for each match start. The lobby uses a separate sentinel session ID.
    public let sessionID: UUID
    /// Timestamp when the host created the manifest.
    public let createdAt: Date

    /// The stable client identifier of the match host (authority).
    public let hostClientID: ClientID

    /// String identifier for the ruleset (e.g. app build version / schema version).
    public let rulesVersion: String
    /// Identifies the tile database used for this match.
    public let tileDatabase: TileDatabaseIdentity

    /// Coordinate where the start tile is placed.
    public let startCoordinate: Coordinate
    /// Deterministic deck ordering for this match.
    public let decks: TileDeckSetDTO

    /// Seat assignments for all players in the match.
    public let players: [PlayerAssignment]

    /// Creates a match manifest.
    public init(
        protocolVersion: Int = MultiplayerProtocolVersion.current,
        sessionID: UUID,
        createdAt: Date = Date(),
        hostClientID: ClientID,
        rulesVersion: String,
        tileDatabase: TileDatabaseIdentity,
        startCoordinate: Coordinate,
        decks: TileDeckSetDTO,
        players: [PlayerAssignment]
    ) {
        self.protocolVersion = protocolVersion
        self.sessionID = sessionID
        self.createdAt = createdAt
        self.hostClientID = hostClientID
        self.rulesVersion = rulesVersion
        self.tileDatabase = tileDatabase
        self.startCoordinate = startCoordinate
        self.decks = decks
        self.players = players
    }
}
