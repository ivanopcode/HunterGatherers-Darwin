import XCTest
import HunterGatherersCore
import HunterGatherersGameLoop
@testable import TundraClans

@MainActor
final class MeepleActionMenusOverlayTests: XCTestCase {
    func testPrimaryAnchorHighlightsUsesLowestConnectionPerFeature() {
        let highlights = MeepleHighlights(
            tileCoordinate: .init(x: 0, y: 0),
            anchors: [
                makeHighlight(featureID: 7, connectionID: 5, isOpen: true, kind: .hut),
                makeHighlight(featureID: 2, connectionID: 9, isOpen: true, kind: .meeple(.lying)),
                makeHighlight(featureID: 7, connectionID: 2, isOpen: false, kind: .meeple(.standing)),
                makeHighlight(featureID: 2, connectionID: 4, isOpen: true, kind: .hut)
            ]
        )

        let primary = UI.GameBoard.BoardView.MeepleActionMenusOverlay.primaryAnchorHighlights(from: highlights)

        XCTAssertEqual(primary.map { $0.featureID.rawValue }, [2, 7])
        XCTAssertEqual(primary.map(\.connectionID), [4, 2])
        XCTAssertEqual(primary.map(\.isOpen), [true, false])
    }

    func testPrimaryAnchorHighlightsPrefersMeepleWhenConnectionMatches() {
        let highlights = MeepleHighlights(
            tileCoordinate: .init(x: 0, y: 0),
            anchors: [
                makeHighlight(featureID: 11, connectionID: 3, isOpen: false, kind: .hut),
                makeHighlight(featureID: 11, connectionID: 3, isOpen: true, kind: .meeple(.standing))
            ]
        )

        let primary = UI.GameBoard.BoardView.MeepleActionMenusOverlay.primaryAnchorHighlights(from: highlights)
        XCTAssertEqual(primary.count, 1)
        XCTAssertEqual(primary[0].connectionID, 3)
        if case .meeple = primary[0].kind {
            XCTAssertTrue(primary[0].isOpen)
        } else {
            XCTFail("Expected meeple highlight to win tie-breaker for equal connection IDs")
        }
    }
}

private func makeHighlight(
    featureID: Int,
    connectionID: Int,
    isOpen: Bool,
    kind: MeepleHighlights.AnchorHighlight.Kind
) -> MeepleHighlights.AnchorHighlight {
    MeepleHighlights.AnchorHighlight(
        connectionID: connectionID,
        featureID: FeatureID(featureID),
        featureType: .forest,
        anchor: .init(connectionID: connectionID, type: "forest", x: 0.5, y: 0.5),
        isOpen: isOpen,
        kind: kind
    )
}
