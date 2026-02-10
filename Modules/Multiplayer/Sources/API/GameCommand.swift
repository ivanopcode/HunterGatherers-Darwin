import Foundation
import HunterGatherersCore

/// A stable, transport-agnostic representation of player intent.
///
/// `GameCommand` is the only gameplay message replicated between peers. It intentionally models *intent* rather
/// than internal Relux actions/effects, so it can remain stable as reducers and sagas evolve.
///
/// Design rules:
/// - Commands must be self-contained (e.g. `placeTile` includes the final rotation).
/// - Avoid encoding transient UI state (hover/preview interactions).
public enum GameCommand: Codable, Sendable, Equatable {
    /// Atomically commits tile placement and optional follower action.
    case commitTurn(TurnCommitRequest)
    /// Places the current tile at a coordinate with a specific rotation.
    case placeTile(coordinate: Coordinate, rotation: Rotation)
    /// Rotates the currently committed tile during the meeple action phase.
    case rotateCommittedTile(coordinate: Coordinate, rotation: Rotation)
    /// Undoes the currently committed tile placement during the meeple action phase.
    case undoCommittedTilePlacement(coordinate: Coordinate)
    /// Places a meeple on a specific feature connection.
    case placeMeeple(featureID: FeatureID, pose: MeeplePose, coordinate: Coordinate, connectionID: Int)
    /// Places a hut on a specific feature connection.
    case placeHut(featureID: FeatureID, coordinate: Coordinate, connectionID: Int)
    /// Skips the optional meeple/hut placement step.
    case passMeepleAction
    /// Returns a previously placed occupant to a player's supply.
    case returnMeeple(featureID: FeatureID, occupantIndex: Int, player: PlayerColor, piece: Piece)
}
