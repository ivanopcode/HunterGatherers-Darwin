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
}

