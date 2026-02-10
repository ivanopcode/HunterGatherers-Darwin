import CoreGraphics

enum GameBoardCameraHUDLogic {
    static let defaultZoom: CGFloat = 1.0

    struct CameraTarget: Equatable {
        let zoom: CGFloat
        let offset: CGSize
    }

    static func resetTarget() -> CameraTarget {
        CameraTarget(zoom: defaultZoom, offset: .zero)
    }
}

