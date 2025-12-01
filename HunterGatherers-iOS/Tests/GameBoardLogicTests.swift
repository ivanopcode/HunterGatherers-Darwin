import XCTest
@testable import HunterGatherers
import HunterGatherersCore

final class GameBoardLogicTests: XCTestCase {
    func testEdgeRectNorth() {
        let base = CGRect(x: 0, y: 0, width: 100, height: 80)
        let rect = GameBoardLogic.edgeRect(direction: .north, baseRect: base, thickness: 10)
        XCTAssertEqual(rect, CGRect(x: 0, y: 0, width: 100, height: 10))
    }

    func testBoardOriginUsesOffset() {
        let size = CGSize(width: 200, height: 100)
        let origin = GameBoardLogic.boardOrigin(size: size, offset: CGSize(width: 10, height: -20))
        XCTAssertEqual(origin.x, 110, accuracy: 0.001)
        XCTAssertEqual(origin.y, 30, accuracy: 0.001)
    }

    func testPointForCoordinateAppliesZoomAndTileSize() {
        let origin = CGPoint(x: 100, y: 100)
        let center = GameBoardLogic.point(for: Coordinate(x: 2, y: -1), origin: origin, tileSize: 50, zoom: 1.2)
        XCTAssertEqual(center.x, 220, accuracy: 0.001)
        XCTAssertEqual(center.y, 160, accuracy: 0.001)
    }

    func testSlotRectangleEastCenter() {
        let base = CGRect(x: 0, y: 0, width: 90, height: 90)
        let rect = GameBoardLogic.slotRectangle(slot: .eCenter, baseRect: base)
        // edgeThickness = 13.5, thirdH = 30
        XCTAssertEqual(rect.origin.x, 90 - 13.5, accuracy: 0.0001)
        XCTAssertEqual(rect.origin.y, 30, accuracy: 0.0001)
        XCTAssertEqual(rect.width, 13.5, accuracy: 0.0001)
        XCTAssertEqual(rect.height, 30, accuracy: 0.0001)
    }

    func testAnchorPointRotationEast() {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 100)
        let point = GameBoardLogic.anchorPoint(for: .north, in: rect, rotation: .degrees90)
        XCTAssertEqual(point, CGPoint(x: rect.maxX, y: rect.midY)) // north rotated to east
    }

    func testRotate90AroundCenter() {
        let center = CGPoint(x: 50, y: 50)
        let point = CGPoint(x: 60, y: 50)
        let rotated = GameBoardLogic.rotate(point, around: center, rotation: .degrees90)
        XCTAssertEqual(rotated.x, 50, accuracy: 0.0001)
        XCTAssertEqual(rotated.y, 60, accuracy: 0.0001)
    }

    func testRotatedAnchorPoint() {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 100)
        let anchor = VisualAnchor(connectionID: 0, type: "GRASS", x: 0.0, y: 0.0)
        let rotated = GameBoardLogic.rotatedAnchorPoint(for: anchor, in: rect, rotation: .degrees180)
        XCTAssertEqual(rotated.x, 100, accuracy: 0.0001)
        XCTAssertEqual(rotated.y, 100, accuracy: 0.0001)
    }

    func testFallbackAnchorUsesSlots() {
        let connection = TileConnection(
            id: 1,
            from: .north,
            to: .north,
            featureType: .grassland,
            slots: [.nLeft]
        )
        let anchor = GameBoardLogic.fallbackVisualAnchor(for: connection)
        XCTAssertEqual(anchor.connectionID, 1)
        XCTAssertEqual(anchor.x, 0.29, accuracy: 0.0001)
        XCTAssertEqual(anchor.y, 0.185, accuracy: 0.0001)
    }

    func testFallbackAnchorUsesDirectionsWhenNoSlots() {
        let connection = TileConnection(
            id: 2,
            from: .north,
            to: .south,
            featureType: .riverSegment
        )
        let anchor = GameBoardLogic.fallbackVisualAnchor(for: connection)
        XCTAssertEqual(anchor.x, 0.5, accuracy: 0.0001)
        XCTAssertEqual(anchor.y, 0.5, accuracy: 0.0001)
    }

    func testFallbackAnchorDefaultsToCenter() {
        let connection = TileConnection(
            id: 3,
            from: .center,
            to: .center,
            featureType: .forest
        )
        let anchor = GameBoardLogic.fallbackVisualAnchor(for: connection)
        XCTAssertEqual(anchor.x, 0.5, accuracy: 0.0001)
        XCTAssertEqual(anchor.y, 0.5, accuracy: 0.0001)
    }
}
