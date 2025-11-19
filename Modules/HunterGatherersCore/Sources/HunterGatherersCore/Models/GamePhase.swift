import Foundation

public enum GamePhase: Equatable, Sendable {
    case setup
    case draft
    case placement
    case immediateAction(SpecialLogic)
    case meepleAction
    case scoring
    case endTurn
    case finalScoring
}
