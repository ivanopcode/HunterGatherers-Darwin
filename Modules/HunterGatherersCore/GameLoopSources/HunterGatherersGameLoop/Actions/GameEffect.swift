import Foundation
import Relux
import HunterGatherersCore

public enum GameEffect: Relux.Effect {
    case startGame(GameSetup)
    case drawTile
    case placeTile(TilePlacementRequest)
}
