import CoreGraphics
import Testing
@testable import TundraClans

struct GameBoardDoubleTapDragZoomLogicTests {
    @Test
    func zoomScaleInvertsWithDirectionSetting() {
        let pointsPerDoubling: CGFloat = 200
        let swipeUpDeltaY: CGFloat = -200

        let appleScale = GameBoardDoubleTapDragZoomLogic.zoomScale(
            deltaY: swipeUpDeltaY,
            direction: .appleMaps,
            pointsPerDoubling: pointsPerDoubling
        )
        let googleScale = GameBoardDoubleTapDragZoomLogic.zoomScale(
            deltaY: swipeUpDeltaY,
            direction: .googleMaps,
            pointsPerDoubling: pointsPerDoubling
        )

        #expect(abs(appleScale - 2) < 0.0001)
        #expect(abs(googleScale - 0.5) < 0.0001)
        #expect(abs((appleScale * googleScale) - 1) < 0.0001)
    }

    @Test
    func zoomScaleAcceleratesWithDistance() {
        let pointsPerDoubling: CGFloat = 200

        // With the non-linear curve, small drags should be more precise than the linear mapping.
        let halfDeltaY: CGFloat = -pointsPerDoubling / 2
        let halfScale = GameBoardDoubleTapDragZoomLogic.zoomScale(
            deltaY: halfDeltaY,
            direction: .appleMaps,
            pointsPerDoubling: pointsPerDoubling
        )
        let linearHalfScale = CGFloat(pow(2.0, 0.5))
        #expect(halfScale < linearHalfScale)

        // Larger drags should accelerate and cover more range than the linear mapping.
        let oneAndHalfDeltaY: CGFloat = -(pointsPerDoubling * 1.5)
        let oneAndHalfScale = GameBoardDoubleTapDragZoomLogic.zoomScale(
            deltaY: oneAndHalfDeltaY,
            direction: .appleMaps,
            pointsPerDoubling: pointsPerDoubling
        )
        let linearOneAndHalfScale = CGFloat(pow(2.0, 1.5))
        #expect(oneAndHalfScale > linearOneAndHalfScale)
    }
}
