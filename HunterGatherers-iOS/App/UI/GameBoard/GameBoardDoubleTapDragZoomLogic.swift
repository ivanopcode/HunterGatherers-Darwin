import CoreGraphics

enum GameBoardDoubleTapDragZoomLogic {
    static let dragCurveExponent: CGFloat = 1.8

    static func zoomScale(
        deltaY: CGFloat,
        direction: UI.GameBoard.DoubleTapDragZoomDirection,
        pointsPerDoubling: CGFloat
    ) -> CGFloat {
        guard pointsPerDoubling > 0 else { return 1 }

        let zoomDelta = (-deltaY) * direction.swipeUpZoomDeltaMultiplier
        let zoomLevels = zoomDelta / pointsPerDoubling

        // Non-linear drag response that is linear in log2(zoom) near the "doubling" point, but
        // accelerates as the user drags further. This matches the feel of Maps-style zooming where
        // small movements allow fine adjustment and larger drags cover more range.
        //
        // At |zoomDelta| == pointsPerDoubling => zoomLevels == 1 => exponent == 1 => scale == 2×.
        let sign: CGFloat = zoomLevels >= 0 ? 1 : -1
        let curvedLevels = CGFloat(pow(Double(abs(zoomLevels)), Double(dragCurveExponent))) * sign

        return CGFloat(pow(2.0, Double(curvedLevels)))
    }
}
