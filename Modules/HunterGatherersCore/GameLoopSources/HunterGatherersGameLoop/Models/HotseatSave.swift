import Foundation
import HunterGatherersCore

public enum HotseatMove: Codable, Sendable {
    case commitTurn(TurnCommitRequest)
    case setDraftRotation(Rotation)
    case placeTile(coordinate: Coordinate, rotation: Rotation)
    case placeMeeple(featureID: FeatureID, pose: MeeplePose, coordinate: Coordinate, connectionID: Int)
    case placeHut(featureID: FeatureID, coordinate: Coordinate, connectionID: Int)
    case passMeepleAction
    case returnMeeple(featureID: FeatureID, occupantIndex: Int, player: PlayerColor, piece: Piece)
}

public struct HotseatSave: Codable, Sendable {
    public let setup: GameSetup
    public var moves: [HotseatMove]
    public var undoLowerBound: Int

    public init(setup: GameSetup, moves: [HotseatMove], undoLowerBound: Int = 0) {
        self.setup = setup
        self.moves = moves
        self.undoLowerBound = undoLowerBound
    }
}
