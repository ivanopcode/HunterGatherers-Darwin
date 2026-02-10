import XCTest
@testable import TundraClans
@testable import HunterGatherersCore
import HunterGatherersGameLoop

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

    func testDisplayedCommittedRotationPrefersTemporaryIllegalOverStagedAndCommitted() {
        let result = GameBoardLogic.displayedCommittedRotation(
            committed: .degrees0,
            staged: .degrees90,
            temporaryIllegal: .degrees180
        )
        XCTAssertEqual(result, .degrees180)
    }

    func testDisplayedCommittedRotationPrefersStagedWhenNoTemporaryIllegal() {
        let result = GameBoardLogic.displayedCommittedRotation(
            committed: .degrees0,
            staged: .degrees270,
            temporaryIllegal: nil
        )
        XCTAssertEqual(result, .degrees270)
    }

    func testDisplayedCommittedRotationFallsBackToCommitted() {
        let result = GameBoardLogic.displayedCommittedRotation(
            committed: .degrees90,
            staged: nil,
            temporaryIllegal: nil
        )
        XCTAssertEqual(result, .degrees90)
    }

    func testCommittedRotationAwaitingSyncWhenStagedDiffersFromCommitted() {
        let isAwaiting = GameBoardLogic.isCommittedRotationAwaitingAuthoritativeSync(
            isMeeplePhase: true,
            committed: .degrees0,
            staged: .degrees90,
            temporaryIllegal: nil
        )
        XCTAssertTrue(isAwaiting)
    }

    func testCommittedRotationAwaitingSyncIgnoresTemporaryIllegalPreview() {
        let isAwaiting = GameBoardLogic.isCommittedRotationAwaitingAuthoritativeSync(
            isMeeplePhase: true,
            committed: .degrees0,
            staged: .degrees90,
            temporaryIllegal: .degrees180
        )
        XCTAssertFalse(isAwaiting)
    }

    func testCommittedRotationAwaitingSyncHandles270To0Wrap() {
        let isAwaiting = GameBoardLogic.isCommittedRotationAwaitingAuthoritativeSync(
            isMeeplePhase: true,
            committed: .degrees270,
            staged: .degrees0,
            temporaryIllegal: nil
        )
        XCTAssertTrue(isAwaiting)
    }

    func testCommittedRotationAwaitingSyncDisabledOutsideMeeplePhase() {
        let isAwaiting = GameBoardLogic.isCommittedRotationAwaitingAuthoritativeSync(
            isMeeplePhase: false,
            committed: .degrees0,
            staged: .degrees90,
            temporaryIllegal: nil
        )
        XCTAssertFalse(isAwaiting)
    }

    func testVisibleCoordinateBoundsCenteredNoPadding() {
        let canvasSize = CGSize(width: 200, height: 200)
        let bounds = GameBoardLogic.visibleCoordinateBounds(
            canvasSize: canvasSize,
            boardOffset: .zero,
            tileSize: 50,
            zoom: 1,
            paddingTiles: 0
        )

        XCTAssertEqual(bounds.minX, -2)
        XCTAssertEqual(bounds.maxX, 2)
        XCTAssertEqual(bounds.minY, -2)
        XCTAssertEqual(bounds.maxY, 2)
        XCTAssertTrue(bounds.contains(Coordinate(x: 0, y: 0)))
    }

    func testVisibleCoordinateBoundsScalesWithZoom() {
        let canvasSize = CGSize(width: 200, height: 200)
        let boardOffset: CGSize = .zero
        let tileSize: CGFloat = 50
        let paddingTiles = 0

        let zoomOut = GameBoardLogic.visibleCoordinateBounds(canvasSize: canvasSize,
                                                             boardOffset: boardOffset,
                                                             tileSize: tileSize,
                                                             zoom: 0.5,
                                                             paddingTiles: paddingTiles)
        let zoom1 = GameBoardLogic.visibleCoordinateBounds(canvasSize: canvasSize,
                                                           boardOffset: boardOffset,
                                                           tileSize: tileSize,
                                                           zoom: 1,
                                                           paddingTiles: paddingTiles)
        let zoom2 = GameBoardLogic.visibleCoordinateBounds(canvasSize: canvasSize,
                                                           boardOffset: boardOffset,
                                                           tileSize: tileSize,
                                                           zoom: 2,
                                                           paddingTiles: paddingTiles)

        let span1X = zoom1.maxX - zoom1.minX
        let span2X = zoom2.maxX - zoom2.minX
        let spanOutX = zoomOut.maxX - zoomOut.minX
        let span1Y = zoom1.maxY - zoom1.minY
        let span2Y = zoom2.maxY - zoom2.minY
        let spanOutY = zoomOut.maxY - zoomOut.minY

        XCTAssertLessThan(span2X, span1X)
        XCTAssertLessThan(span2Y, span1Y)
        XCTAssertGreaterThan(spanOutX, span1X)
        XCTAssertGreaterThan(spanOutY, span1Y)
    }

    func testVisibleCoordinateBoundsShiftsWithBoardOffset() {
        let canvasSize = CGSize(width: 200, height: 200)
        let tileSize: CGFloat = 50
        let zoom: CGFloat = 1

        let offset1 = CGSize(width: 0, height: 0)
        let offset2 = CGSize(width: 50, height: 0)

        let bounds1 = GameBoardLogic.visibleCoordinateBounds(canvasSize: canvasSize,
                                                             boardOffset: offset1,
                                                             tileSize: tileSize,
                                                             zoom: zoom,
                                                             paddingTiles: 0)
        let bounds2 = GameBoardLogic.visibleCoordinateBounds(canvasSize: canvasSize,
                                                             boardOffset: offset2,
                                                             tileSize: tileSize,
                                                             zoom: zoom,
                                                             paddingTiles: 0)

        XCTAssertLessThan(bounds2.minX, bounds1.minX)
        XCTAssertLessThan(bounds2.maxX, bounds1.maxX)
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

    func testRotateEndpoint() {
        let rotated = GameBoardLogic.rotate(ConnectionEndpoint.north, by: .degrees90)
        XCTAssertEqual(rotated, .east)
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

    func testTerrainPaletteMapping() {
        XCTAssertEqual(GameBoardLogic.terrainPalette(.forest), .forest)
        XCTAssertEqual(GameBoardLogic.terrainPalette(.grass), .grass)
        XCTAssertEqual(GameBoardLogic.terrainPalette(.river), .river)
    }

    func testFeaturePaletteMapping() {
        XCTAssertEqual(GameBoardLogic.featurePalette(.forest), .forest)
        XCTAssertEqual(GameBoardLogic.featurePalette(.grassland), .grass)
        XCTAssertEqual(GameBoardLogic.featurePalette(.riverSegment), .river)
        XCTAssertEqual(GameBoardLogic.featurePalette(.riverSystem), .river)
        XCTAssertEqual(GameBoardLogic.featurePalette(.lake), .lake)
    }

    func testSymbolForPieces() {
        XCTAssertEqual(GameBoardLogic.symbol(for: .hut), "▲")
        XCTAssertEqual(GameBoardLogic.symbol(for: .tribeMember(.standing)), "S")
        XCTAssertEqual(GameBoardLogic.symbol(for: .tribeMember(.lying)), "H")
    }

    func testDeckDisplayRegularTurn() {
        let deckState = DeckState(
            regularDeckCount: 10,
            menhirDeckCount: 2,
            regularTotalCount: 12,
            menhirTotalCount: 2,
            isBonusTurn: false
        )
        let tile = TileDefinition(
            id: "R",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: []
        )
        let display = GameBoardLogic.deckDisplay(deckState: deckState, currentTile: tile, activePlayerColor: .red)
        XCTAssertFalse(display.isBonus)
        XCTAssertEqual(display.inHandRegular, 1)
        XCTAssertEqual(display.inHandMenhir, 0)
        XCTAssertEqual(display.remainingRegular, 10)
        XCTAssertEqual(display.remainingMenhir, 2)
        XCTAssertEqual(display.activePlayerColor, .red)
    }

    func testDeckDisplayBonusTurnWithMenhirInHand() {
        let deckState = DeckState(
            regularDeckCount: 5,
            menhirDeckCount: 1,
            regularTotalCount: 5,
            menhirTotalCount: 2,
            isBonusTurn: true
        )
        let menhirTile = TileDefinition(
            id: "M1",
            deck: .menhir,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: []
        )
        let display = GameBoardLogic.deckDisplay(deckState: deckState, currentTile: menhirTile, activePlayerColor: nil)
        XCTAssertTrue(display.isBonus)
        XCTAssertEqual(display.inHandMenhir, 1)
        XCTAssertEqual(display.inHandRegular, 0)
        XCTAssertEqual(display.remainingMenhir, 1)
        XCTAssertEqual(display.remainingRegular, 5)
        XCTAssertNil(display.activePlayerColor)
    }

    func testCoordinateFromBoardPoint() {
        let boardPoint = CGPoint(x: 150, y: 0)
        let coord = GameBoardLogic.coordinate(
            for: boardPoint,
            boardSize: CGSize(width: 200, height: 100),
            boardOffset: CGSize(width: 0, height: 0),
            tileSize: 50,
            zoom: 1
        )
        XCTAssertEqual(coord?.x, 1)
        XCTAssertEqual(coord?.y, 1)
    }

    func testCoordinateReturnsNilWhenBoardSizeZero() {
        let boardPoint = CGPoint(x: 10, y: 10)
        let coord = GameBoardLogic.coordinate(
            for: boardPoint,
            boardSize: .zero,
            boardOffset: .zero,
            tileSize: 96,
            zoom: 1
        )
        XCTAssertNil(coord)
    }

    func testBoardSpacePoint() {
        let global = CGPoint(x: 120, y: 80)
        let frame = CGRect(x: 100, y: 50, width: 200, height: 200)
        let local = GameBoardLogic.boardSpacePoint(globalPoint: global, boardFrame: frame)
        XCTAssertEqual(local?.x, 20)
        XCTAssertEqual(local?.y, 30)
    }

    func testScoreRowsActiveAndDelta() {
        let players = [
            Player(color: .yellow, score: 10),
            Player(color: .red, score: 15)
        ]
        let rows = GameBoardLogic.scoreRows(
            players: players,
            activeIndex: 1,
            scoreDeltas: [.yellow: -1, .red: 3]
        )
        XCTAssertEqual(rows.count, 2)
        XCTAssertFalse(rows[0].isActive)
        XCTAssertEqual(rows[0].delta, -1)
        XCTAssertTrue(rows[1].isActive)
        XCTAssertEqual(rows[1].delta, 3)
        XCTAssertEqual(rows[1].progress, 1.0)
        XCTAssertLessThan(rows[0].progress, rows[1].progress)
    }

    func testBonusBannerVM() {
        let status = BonusStatus(player: .blue, reason: "Closed menhir forest")
        let vm = GameBoardLogic.bonusBanner(status: status)
        XCTAssertEqual(vm.title, "Bonus Turn")
        XCTAssertTrue(vm.detail.contains("Closed menhir forest"))
        XCTAssertEqual(vm.tint, .blue)
    }

    func testScoreEventBannerVM() {
        let event = ScoreEvent(
            featureID: FeatureID(1),
            featureType: .forest,
            totalPoints: 7,
            winners: [.yellow, .red]
        )
        let vm = GameBoardLogic.scoreEventBanner(event)
        XCTAssertEqual(vm.icon, "flag.checkered")
        XCTAssertTrue(vm.headline.contains("7"))
        XCTAssertTrue(vm.subline.contains("Yellow"))
        XCTAssertTrue(vm.subline.contains("Red"))
    }

    func testFinalScoringFlag() {
        XCTAssertTrue(GameBoardLogic.shouldShowFinalScoring(.finalScoring))
        XCTAssertFalse(GameBoardLogic.shouldShowFinalScoring(.placement))
    }

    func testDebugFeaturesBuildsDotsAndBadge() {
        let connection = TileConnection(id: 0, from: .north, to: .south, featureType: .grassland, slots: [.nCenter, .sCenter])
        let tileDef = TileDefinition(
            id: "T",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [connection]
        )
        let tile = BoardTile(instance: TileInstance(definitionID: "T", coordinate: .init(x: 0, y: 0), rotation: .degrees0), definition: tileDef)
        let featureID = FeatureID(1)
        let feature = Feature(
            id: featureID,
            type: .grassland,
            memberTiles: [tile.instance.coordinate],
            openConnectors: 0,
            occupants: [],
            fish: 0,
            mushrooms: 0,
            animals: [],
            hasMenhir: false,
            lakeCount: 0,
            systemID: nil,
            terminatingLakes: []
        )
        let topo = TopologySnapshot(
            features: [featureID: feature],
            tileFeatures: [tile.instance.coordinate: [0: featureID]]
        )
        let connectionLookup = Dictionary(uniqueKeysWithValues: tileDef.connections.map { ($0.id, $0) })

        let vms = GameBoardLogic.debugFeatures(
            tile: tile,
            topology: topo,
            connectionLookup: connectionLookup,
            coordinate: tile.instance.coordinate,
            tileSize: 100,
            origin: CGPoint(x: 50, y: 50)
        )
        XCTAssertEqual(vms.count, 1)
        guard let vm = vms.first else {
            XCTFail("Expected debug VM")
            return
        }
        XCTAssertEqual(vm.featureID, featureID)
        XCTAssertEqual(vm.dots.count, 2) // nCenter + sCenter
        XCTAssertFalse(vm.badge.isOpen)
        XCTAssertTrue(vm.badge.label.contains("F1"))
        XCTAssertGreaterThan(vm.badge.rect.width, 0)
        XCTAssertGreaterThan(vm.dots.first?.radius ?? 0, 0)
    }

    func testDebugDrawInstructionsScaling() {
        let connection = TileConnection(id: 0, from: .north, to: .south, featureType: .grassland, slots: [.nCenter, .sCenter])
        let tileDef = TileDefinition(
            id: "T",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [connection]
        )
        let tile = BoardTile(instance: TileInstance(definitionID: "T", coordinate: .init(x: 0, y: 0), rotation: .degrees0), definition: tileDef)
        let featureID = FeatureID(1)
        let feature = Feature(id: featureID, type: .grassland, memberTiles: [tile.instance.coordinate])
        let topo = TopologySnapshot(
            features: [featureID: feature],
            tileFeatures: [tile.instance.coordinate: [0: featureID]]
        )

        let connectionLookup = Dictionary(uniqueKeysWithValues: tileDef.connections.map { ($0.id, $0) })
        let instr = GameBoardLogic.debugDrawInstructions(
            tile: tile,
            topology: topo,
            connectionLookup: connectionLookup,
            coordinate: tile.instance.coordinate,
            tileSize: 192, // 2x base
            origin: CGPoint(x: 100, y: 100)
        )
        XCTAssertEqual(instr.dots.count, 2)
        // radius scales with tile size (base radius 4 -> doubled)
        let width = instr.dots.first?.rect.width ?? 0
        XCTAssertGreaterThan(width, 8) // should be ~16
        XCTAssertEqual(instr.badges.count, 1)
        guard let badge = instr.badges.first else {
            XCTFail("Expected badge instruction")
            return
        }
        XCTAssertGreaterThan(badge.cornerRadius, 4) // scaled corner radius
    }
}
