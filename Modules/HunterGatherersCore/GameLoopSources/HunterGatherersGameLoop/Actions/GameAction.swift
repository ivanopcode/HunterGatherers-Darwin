import Foundation
import Relux
import HunterGatherersCore

public enum GameAction: Relux.Action {
    case setPhase(GamePhase)
    case setPlayers([Player])
    case setActivePlayerIndex(Int)
    case setDeckState(DeckState)
    case setCurrentTile(TileDefinition?)
    case setDraftRotation(Rotation)
    case setPlacementMessage(String?)
    case setLastMoveDescription(MoveDescription?)
    case setLastHuntingTrapSummary(HuntingTrapSummary?)
    case setLastMovesHighlights(LastMovesHighlights)
    case setMeepleOptions(MeeplePlacementOptions?)
    case setMeepleHighlights(MeepleHighlights)
    case syncMeeplePhase(board: BoardSnapshot, topology: TopologySnapshot, options: MeeplePlacementOptions, highlights: MeepleHighlights)
    case setBonusStatus(BonusStatus?)
    case didScoreFeature(ScoreEvent)
    case updateBoard(BoardSnapshot)
    case updateTopology(TopologySnapshot)
    case markFeaturesScored(Set<FeatureID>)
    case setScoredFeatures(Set<FeatureID>)
    case applyScore(player: PlayerColor, delta: Int)
    case log(GameLogEvent)
}

public struct GameActionLog: Relux.Action {
    public let message: String
    public init(_ message: String) { self.message = message }
}
