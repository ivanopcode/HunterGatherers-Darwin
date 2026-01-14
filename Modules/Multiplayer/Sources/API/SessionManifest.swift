import Foundation
import HunterGatherersCore

public struct TileDatabaseIdentity: Codable, Sendable, Equatable {
    public let resourceName: String
    public let sha256: String

    public init(resourceName: String, sha256: String) {
        self.resourceName = resourceName
        self.sha256 = sha256
    }
}

public struct PlayerAssignment: Codable, Sendable, Equatable {
    public let peerID: PeerID
    public let playerColor: PlayerColor
    public let displayName: String?

    public init(peerID: PeerID, playerColor: PlayerColor, displayName: String? = nil) {
        self.peerID = peerID
        self.playerColor = playerColor
        self.displayName = displayName
    }
}

public struct TileDeckSetDTO: Codable, Sendable, Equatable {
    public let startTileID: String
    public let regularDeck: [String]
    public let menhirDeck: [String]

    public init(startTileID: String, regularDeck: [String], menhirDeck: [String]) {
        self.startTileID = startTileID
        self.regularDeck = regularDeck
        self.menhirDeck = menhirDeck
    }
}

public struct SessionManifest: Codable, Sendable, Equatable {
    public let protocolVersion: Int
    public let sessionID: UUID
    public let createdAt: Date

    public let rulesVersion: String
    public let tileDatabase: TileDatabaseIdentity

    public let startCoordinate: Coordinate
    public let decks: TileDeckSetDTO

    public let players: [PlayerAssignment]

    public init(
        protocolVersion: Int = MultiplayerProtocolVersion.current,
        sessionID: UUID,
        createdAt: Date = Date(),
        rulesVersion: String,
        tileDatabase: TileDatabaseIdentity,
        startCoordinate: Coordinate,
        decks: TileDeckSetDTO,
        players: [PlayerAssignment]
    ) {
        self.protocolVersion = protocolVersion
        self.sessionID = sessionID
        self.createdAt = createdAt
        self.rulesVersion = rulesVersion
        self.tileDatabase = tileDatabase
        self.startCoordinate = startCoordinate
        self.decks = decks
        self.players = players
    }
}

