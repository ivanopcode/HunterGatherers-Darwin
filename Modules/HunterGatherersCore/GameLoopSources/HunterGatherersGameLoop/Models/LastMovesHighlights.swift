import Foundation
import HunterGatherersCore

public enum LastMoveHighlightKind: String, Codable, Sendable {
    case regular
    case menhir
}

public struct LastMoveTileHighlight: Identifiable, Codable, Sendable, Equatable {
    public typealias ID = Int

    public let player: PlayerColor
    public let coordinate: Coordinate
    public let kind: LastMoveHighlightKind
    public let moveGroupID: Int
    public let seq: Int

    public var id: ID { seq }

    public init(
        player: PlayerColor,
        coordinate: Coordinate,
        kind: LastMoveHighlightKind,
        moveGroupID: Int,
        seq: Int
    ) {
        self.player = player
        self.coordinate = coordinate
        self.kind = kind
        self.moveGroupID = moveGroupID
        self.seq = seq
    }
}

public struct LastMovesHighlights: Codable, Sendable, Equatable {
    public var latestMoveGroupID: Int
    public var byPlayer: [PlayerColor: [LastMoveTileHighlight]]

    public init(latestMoveGroupID: Int = 0, byPlayer: [PlayerColor: [LastMoveTileHighlight]] = [:]) {
        self.latestMoveGroupID = latestMoveGroupID
        self.byPlayer = byPlayer
    }

    public static var empty: LastMovesHighlights { .init() }
}
