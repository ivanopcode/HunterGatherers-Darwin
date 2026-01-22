import Testing
@testable import TundraClans
import HunterGatherersCore

struct GameBoardCameraReturnLogicTests {
    @Test
    func shouldQueueReturnWhenRestorePhaseOccursMidAnimation() {
        #expect(GameBoardCameraReturnLogic.shouldQueueReturn(phase: .draft, hasZoomReturnState: true, isAnimating: true))
    }

    @Test
    func shouldNotQueueReturnWhenNotAnimating() {
        #expect(!GameBoardCameraReturnLogic.shouldQueueReturn(phase: .draft, hasZoomReturnState: true, isAnimating: false))
    }

    @Test
    func shouldNotQueueReturnWhenNoZoomReturnState() {
        #expect(!GameBoardCameraReturnLogic.shouldQueueReturn(phase: .draft, hasZoomReturnState: false, isAnimating: true))
    }

    @Test
    func restoresAfterAnimationWhenQueuedEvenIfPhaseAlreadyAdvanced() {
        // Regression: `.draft` could occur during a zoom-in animation and immediately advance to `.placement`
        // before the animation completed. We must still restore the camera afterwards.
        #expect(GameBoardCameraReturnLogic.shouldRestoreAfterAnimation(
            phase: .placement,
            hasZoomReturnState: true,
            isReturnQueued: true
        ))
    }

    @Test
    func restoresAfterAnimationWhenInRestorePhase() {
        #expect(GameBoardCameraReturnLogic.shouldRestoreAfterAnimation(
            phase: .draft,
            hasZoomReturnState: true,
            isReturnQueued: false
        ))
    }

    @Test
    func doesNotRestoreAfterAnimationWithoutZoomReturnState() {
        #expect(!GameBoardCameraReturnLogic.shouldRestoreAfterAnimation(
            phase: .draft,
            hasZoomReturnState: false,
            isReturnQueued: true
        ))
    }
}

