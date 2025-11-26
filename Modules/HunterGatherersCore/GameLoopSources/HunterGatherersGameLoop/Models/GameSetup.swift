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

extension GameSetup: CustomStringConvertible, CustomDebugStringConvertible {
    public var description: String {
        let totals = tileTotals()
        return "GameSetup(total:\(totals.total) reg:\(totals.regular) menhir:\(totals.menhir) start:\(totals.start) startTile:\(decks.startTileID) decks(reg:\(decks.regularDeck.count) menhir:\(decks.menhirDeck.count))"
    }

    public var debugDescription: String {
        let totals = tileTotals()
        let regularList = summarize(decks.regularDeck)
        let menhirList = summarize(decks.menhirDeck)
        let playerList = players.map(\.id.rawValue).joined(separator: ", ")
        return """
        GameSetup:
          tiles: total \(totals.total) (regular \(totals.regular), menhir \(totals.menhir), start \(totals.start))
          start: \(decks.startTileID) @ \(startCoordinate)
          decks:
            regular (\(decks.regularDeck.count)): \(regularList)
            menhir  (\(decks.menhirDeck.count)): \(menhirList)
          players: [\(playerList)]
        """
    }

    private func tileTotals() -> (total: Int, regular: Int, menhir: Int, start: Int) {
        let regular = tileDefinitions.filter { $0.deck == .regular }.count
        let menhir = tileDefinitions.filter { $0.deck == .menhir }.count
        let start = tileDefinitions.filter { $0.deck == .start }.count
        return (tileDefinitions.count, regular, menhir, start)
    }

    private func summarize(_ ids: [TileDefinition.ID], limit: Int = 6) -> String {
        guard ids.count > limit else { return ids.joined(separator: ", ") }
        let shown = ids.prefix(limit).joined(separator: ", ")
        return "\(shown), …(+\(ids.count - limit))"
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
    public var regularTotalCount: Int
    public var menhirTotalCount: Int
    public var isBonusTurn: Bool

    public init(
        regularDeckCount: Int = 0,
        menhirDeckCount: Int = 0,
        regularTotalCount: Int = 0,
        menhirTotalCount: Int = 0,
        isBonusTurn: Bool = false
    ) {
        self.regularDeckCount = regularDeckCount
        self.menhirDeckCount = menhirDeckCount
        self.regularTotalCount = regularTotalCount
        self.menhirTotalCount = menhirTotalCount
        self.isBonusTurn = isBonusTurn
    }
}
