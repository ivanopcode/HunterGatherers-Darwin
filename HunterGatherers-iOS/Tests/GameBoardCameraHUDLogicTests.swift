import CoreGraphics
import Testing
@testable import TundraClans

struct GameBoardCameraHUDLogicTests {
    @Test
    func resetTargetCentersOriginAndUsesDefaultZoom() {
        let target = GameBoardCameraHUDLogic.resetTarget()
        #expect(target.zoom == GameBoardCameraHUDLogic.defaultZoom)
        #expect(target.offset == .zero)

        let boardSize = CGSize(width: 320, height: 200)
        let origin = GameBoardLogic.boardOrigin(size: boardSize, offset: target.offset)
        #expect(origin == CGPoint(x: boardSize.width / 2, y: boardSize.height / 2))
    }
}

