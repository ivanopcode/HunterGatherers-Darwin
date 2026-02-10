import CoreGraphics

enum GameBoardDoubleTapDragZoomLogic {
    static func zoomScale(
        deltaY: CGFloat,
        direction: UI.GameBoard.DoubleTapDragZoomDirection,
        pointsPerDoubling: CGFloat
    ) -> CGFloat {
        guard pointsPerDoubling > 0 else { return 1 }

        let zoomDelta = (-deltaY) * direction.swipeUpZoomDeltaMultiplier
        let exponent = zoomDelta / pointsPerDoubling
        return CGFloat(pow(2.0, Double(exponent)))
    }
}

