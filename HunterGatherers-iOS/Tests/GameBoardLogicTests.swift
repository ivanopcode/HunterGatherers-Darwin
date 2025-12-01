import XCTest
@testable import HunterGatherers
import HunterGatherersCore

final class GameBoardLogicTests: XCTestCase {
    func testEdgeRectNorth() {
        let base = CGRect(x: 0, y: 0, width: 100, height: 80)
        let rect = GameBoardLogic.edgeRect(direction: .north, baseRect: base, thickness: 10)
        XCTAssertEqual(rect, CGRect(x: 0, y: 0, width: 100, height: 10))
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
}
