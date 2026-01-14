import Foundation
import HunterGatherersCore

public enum GameCommand: Codable, Sendable, Equatable {
    case placeTile(coordinate: Coordinate, rotation: Rotation)
    case placeMeeple(featureID: FeatureID, pose: MeeplePose, coordinate: Coordinate, connectionID: Int)
    case placeHut(featureID: FeatureID, coordinate: Coordinate, connectionID: Int)
    case passMeepleAction
    case returnMeeple(featureID: FeatureID, occupantIndex: Int, player: PlayerColor, piece: Piece)
}

