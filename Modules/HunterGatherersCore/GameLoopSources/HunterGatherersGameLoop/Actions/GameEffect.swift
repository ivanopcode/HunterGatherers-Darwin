import Foundation
import Relux
import HunterGatherersCore

public enum GameEffect: Relux.Effect {
    case startGame(GameSetup)
    case drawTile
    case setDraftRotation(Rotation)
    case placeTile(TilePlacementRequest)
    case placeMeeple(MeeplePlacementRequest)
    case placeHut(HutPlacementRequest)
    case passMeepleAction
    case returnMeeple(ShamanTarget)
#if DEBUG
    case debugForceBonus(tile: TileDefinition?, isBonus: Bool)
#endif
}
