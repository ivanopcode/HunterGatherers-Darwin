import Foundation
import Relux
import HunterGatherersCore

public enum GameEffect: Relux.Effect {
    case startGame(GameSetup)
    case drawTile
    case setDraftRotation(Rotation)
    case commitTurn(TurnCommitRequest)
    case placeTile(TilePlacementRequest)
    case rotateCommittedTile(TilePlacementRequest)
    case undoCommittedTilePlacement
    case placeMeeple(MeeplePlacementRequest)
    case placeHut(HutPlacementRequest)
    case passMeepleAction
    case returnMeeple(ShamanTarget)
#if DEBUG
    case debugForceBonus(tile: TileDefinition?, isBonus: Bool)
#endif
}
