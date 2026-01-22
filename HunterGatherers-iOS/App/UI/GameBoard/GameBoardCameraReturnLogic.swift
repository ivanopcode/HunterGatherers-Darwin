import HunterGatherersCore

enum GameBoardCameraReturnLogic {
    static func isRestorePhase(_ phase: GamePhase) -> Bool {
        phase == .draft || phase == .finalScoring || phase == .setup
    }

    static func shouldQueueReturn(phase: GamePhase, hasZoomReturnState: Bool, isAnimating: Bool) -> Bool {
        isRestorePhase(phase) && hasZoomReturnState && isAnimating
    }

    static func shouldRestoreAfterAnimation(phase: GamePhase, hasZoomReturnState: Bool, isReturnQueued: Bool) -> Bool {
        hasZoomReturnState && (isReturnQueued || isRestorePhase(phase))
    }
}
