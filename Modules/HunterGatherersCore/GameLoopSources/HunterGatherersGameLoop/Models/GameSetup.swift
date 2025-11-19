import Foundation
import HunterGatherersCore

public struct GameSetup: Sendable {
    public let tileDefinitions: [TileDefinition]
    public let decks: TileDeckSet
    public let players: [Player]
    public let startCoordinate: Coordinate

    public init(
        tileDefinitions: [TileDefinition],
        decks: TileDeckSet,
        players: [Player],
        startCoordinate: Coordinate = .init(x: 0, y: 0)
    ) {
        self.tileDefinitions = tileDefinitions
        self.decks = decks
        self.players = players
        self.startCoordinate = startCoordinate
    }
}

public struct TilePlacementRequest: Sendable {
    public let coordinate: Coordinate
    public let rotation: Rotation

    public init(coordinate: Coordinate, rotation: Rotation) {
        self.coordinate = coordinate
        self.rotation = rotation
    }
}

public struct MeeplePlacementRequest: Sendable {
    public let featureID: FeatureID
    public let pose: MeeplePose
    public let coordinate: Coordinate
    public let connectionID: Int

    public init(featureID: FeatureID, pose: MeeplePose, coordinate: Coordinate, connectionID: Int) {
        self.featureID = featureID
        self.pose = pose
        self.coordinate = coordinate
        self.connectionID = connectionID
    }
}

public struct HutPlacementRequest: Sendable {
    public let featureID: FeatureID
    public let coordinate: Coordinate
    public let connectionID: Int

    public init(featureID: FeatureID, coordinate: Coordinate, connectionID: Int) {
        self.featureID = featureID
        self.coordinate = coordinate
        self.connectionID = connectionID
    }
}

public struct DeckState: Equatable, Sendable {
    public var regularDeckCount: Int
    public var menhirDeckCount: Int
    public var isBonusTurn: Bool

    public init(regularDeckCount: Int = 0, menhirDeckCount: Int = 0, isBonusTurn: Bool = false) {
        self.regularDeckCount = regularDeckCount
        self.menhirDeckCount = menhirDeckCount
        self.isBonusTurn = isBonusTurn
    }
}
