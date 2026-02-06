import Foundation

/// The optional follower action coupled to a tile placement commit.
public enum TurnPieceAction: Codable, Sendable, Equatable {
    case pass
    case placeMeeple(featureID: FeatureID, pose: MeeplePose, connectionID: Int)
    case placeHut(featureID: FeatureID, connectionID: Int)
}

/// Atomic turn intent containing final tile placement plus optional follower action.
///
/// This intent is transport-safe (`Codable`) and can be used by local game loop,
/// hot-seat replay, and multiplayer replication.
public struct TurnCommitRequest: Codable, Sendable, Equatable {
    public let coordinate: Coordinate
    public let rotation: Rotation
    public let pieceAction: TurnPieceAction

    public init(
        coordinate: Coordinate,
        rotation: Rotation,
        pieceAction: TurnPieceAction
    ) {
        self.coordinate = coordinate
        self.rotation = rotation
        self.pieceAction = pieceAction
    }
}
