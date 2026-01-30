import Foundation
import HunterGatherersCore

public struct MoveDescription: Identifiable, Equatable, Sendable, Codable {
    public enum TileDescriptor: String, Sendable, Codable {
        case forest
        case grassland
        case river
        case menhir
        case logboat
        case huntingTrap
        case shaman
        case wildfire
        case pitTrap
        case raft
        case mushrooms
        case unknown
    }

    public enum MeepleAction: String, Sendable, Codable {
        case none
        case pass
        case placedMeeple
        case placedHut
    }

    public let id: UUID
    public let timestamp: Date
    public let player: PlayerColor
    public let tile: TileDescriptor
    public let coordinate: Coordinate
    public let meepleAction: MeepleAction
    public let scoreDelta: Int

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        player: PlayerColor,
        tile: TileDescriptor,
        coordinate: Coordinate,
        meepleAction: MeepleAction = .none,
        scoreDelta: Int = 0
    ) {
        self.id = id
        self.timestamp = timestamp
        self.player = player
        self.tile = tile
        self.coordinate = coordinate
        self.meepleAction = meepleAction
        self.scoreDelta = scoreDelta
    }
}
