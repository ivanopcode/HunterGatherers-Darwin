import Foundation
import Testing
import Relux
import MultiplayerAPI
import MultiplayerCore
import HunterGatherersCore
import HunterGatherersGameLoop
@testable import TundraClans

@Suite("Game command validator", .serialized)
struct GameCommandValidatorTests {
    @Test
    func acceptsLegalRotateCommittedTile() async throws {
        try await ReluxTestIsolation.shared.withExclusiveRelux {
            let _ = await Relux(
                logger: Relux.Testing.Logger(),
                appStore: Relux.Store(),
                rootSaga: Relux.RootSaga()
            )

            _ = await Relux.shared.register { GameLoopModule() }

            let coordinate = Coordinate(x: 0, y: 0)
            let tile = makeTile(id: "A", coordinate: coordinate, rotation: .degrees0, edges: all(.grass))
            let board = BoardSnapshot(tiles: [coordinate: tile])

            await actions {
                GameAction.updateBoard(board)
                GameAction.setPlayers([Player(color: .yellow), Player(color: .red)])
                GameAction.setActivePlayerIndex(0)
                GameAction.setMeepleHighlights(.init(tileCoordinate: coordinate, anchors: []))
                GameAction.setMeepleOptions(makeDummyMeepleOptions(tileCoordinate: coordinate))
                GameAction.setPhase(.meepleAction)
            }

            let validator = GameCommandValidator()
            try await validator.validate(
                .rotateCommittedTile(coordinate: coordinate, rotation: .degrees90),
                from: "peer",
                proposerSeat: .yellow
            )
        }
    }

    @Test
    func rejectsIllegalRotateCommittedTile() async throws {
        try await ReluxTestIsolation.shared.withExclusiveRelux {
            let _ = await Relux(
                logger: Relux.Testing.Logger(),
                appStore: Relux.Store(),
                rootSaga: Relux.RootSaga()
            )

            _ = await Relux.shared.register { GameLoopModule() }

            let coordinate = Coordinate(x: 0, y: 0)
            let northNeighborCoordinate = Coordinate(x: 0, y: 1)

            let tile = makeTile(
                id: "A",
                coordinate: coordinate,
                rotation: .degrees0,
                edges: [
                    .north: .forest,
                    .east: .grass,
                    .south: .grass,
                    .west: .grass
                ]
            )
            let northNeighbor = makeTile(
                id: "N",
                coordinate: northNeighborCoordinate,
                rotation: .degrees0,
                edges: all(.forest)
            )

            let board = BoardSnapshot(tiles: [
                coordinate: tile,
                northNeighborCoordinate: northNeighbor
            ])

            await actions {
                GameAction.updateBoard(board)
                GameAction.setPlayers([Player(color: .yellow), Player(color: .red)])
                GameAction.setActivePlayerIndex(0)
                GameAction.setMeepleHighlights(.init(tileCoordinate: coordinate, anchors: []))
                GameAction.setMeepleOptions(makeDummyMeepleOptions(tileCoordinate: coordinate))
                GameAction.setPhase(.meepleAction)
            }

            let validator = GameCommandValidator()
            do {
                try await validator.validate(
                    .rotateCommittedTile(coordinate: coordinate, rotation: .degrees90),
                    from: "peer",
                    proposerSeat: .yellow
                )
                Issue.record("Expected rotation to be rejected as illegal.")
            } catch let error as CommandValidationError {
                #expect(error.message.contains("Cannot rotate tile"))
            }
        }
    }

    @Test
    func acceptsUndoCommittedTilePlacementForCurrentTile() async throws {
        try await ReluxTestIsolation.shared.withExclusiveRelux {
            let _ = await Relux(
                logger: Relux.Testing.Logger(),
                appStore: Relux.Store(),
                rootSaga: Relux.RootSaga()
            )

            _ = await Relux.shared.register { GameLoopModule() }

            let coordinate = Coordinate(x: 0, y: 0)
            let tile = makeTile(id: "A", coordinate: coordinate, rotation: .degrees0, edges: all(.grass))
            let board = BoardSnapshot(tiles: [coordinate: tile])

            await actions {
                GameAction.updateBoard(board)
                GameAction.setPlayers([Player(color: .yellow), Player(color: .red)])
                GameAction.setActivePlayerIndex(0)
                GameAction.setMeepleHighlights(.init(tileCoordinate: coordinate, anchors: []))
                GameAction.setMeepleOptions(makeDummyMeepleOptions(tileCoordinate: coordinate))
                GameAction.setPhase(.meepleAction)
            }

            let validator = GameCommandValidator()
            try await validator.validate(
                .undoCommittedTilePlacement(coordinate: coordinate),
                from: "peer",
                proposerSeat: .yellow
            )
        }
    }

    @Test
    func rejectsCommandFromNonActivePlayer() async throws {
        try await ReluxTestIsolation.shared.withExclusiveRelux {
            let _ = await Relux(
                logger: Relux.Testing.Logger(),
                appStore: Relux.Store(),
                rootSaga: Relux.RootSaga()
            )

            _ = await Relux.shared.register { GameLoopModule() }

            let coordinate = Coordinate(x: 0, y: 0)
            let tile = makeTile(id: "A", coordinate: coordinate, rotation: .degrees0, edges: all(.grass))
            let board = BoardSnapshot(tiles: [coordinate: tile])

            await actions {
                GameAction.updateBoard(board)
                GameAction.setPlayers([Player(color: .yellow), Player(color: .red)])
                GameAction.setActivePlayerIndex(0) // active player is yellow
                GameAction.setMeepleHighlights(.init(tileCoordinate: coordinate, anchors: []))
                GameAction.setMeepleOptions(makeDummyMeepleOptions(tileCoordinate: coordinate))
                GameAction.setPhase(.meepleAction)
            }

            let validator = GameCommandValidator()
            do {
                // Red proposes on yellow's turn — even a legal command must be rejected.
                try await validator.validate(
                    .rotateCommittedTile(coordinate: coordinate, rotation: .degrees90),
                    from: "peer",
                    proposerSeat: .red
                )
                Issue.record("Expected out-of-turn command to be rejected.")
            } catch let error as CommandValidationError {
                #expect(error.message.contains("not your turn"))
            }
        }
    }

    @Test
    func rejectsCommandFromUnseatedProposer() async throws {
        try await ReluxTestIsolation.shared.withExclusiveRelux {
            let _ = await Relux(
                logger: Relux.Testing.Logger(),
                appStore: Relux.Store(),
                rootSaga: Relux.RootSaga()
            )

            _ = await Relux.shared.register { GameLoopModule() }

            let coordinate = Coordinate(x: 0, y: 0)
            let tile = makeTile(id: "A", coordinate: coordinate, rotation: .degrees0, edges: all(.grass))
            let board = BoardSnapshot(tiles: [coordinate: tile])

            await actions {
                GameAction.updateBoard(board)
                GameAction.setPlayers([Player(color: .yellow), Player(color: .red)])
                GameAction.setActivePlayerIndex(0)
                GameAction.setMeepleHighlights(.init(tileCoordinate: coordinate, anchors: []))
                GameAction.setMeepleOptions(makeDummyMeepleOptions(tileCoordinate: coordinate))
                GameAction.setPhase(.meepleAction)
            }

            let validator = GameCommandValidator()
            do {
                try await validator.validate(
                    .undoCommittedTilePlacement(coordinate: coordinate),
                    from: "peer",
                    proposerSeat: nil
                )
                Issue.record("Expected command from an unseated proposer to be rejected.")
            } catch let error as CommandValidationError {
                #expect(error.message.contains("does not own a seat"))
            }
        }
    }
}

private func makeDummyMeepleOptions(tileCoordinate: Coordinate) -> MeeplePlacementOptions {
    MeeplePlacementOptions(
        tileCoordinate: tileCoordinate,
        meepleTargets: [
            MeepleTarget(featureID: FeatureID(1), featureType: .forest, pose: .standing)
        ],
        hutTargets: [],
        shamanTargets: [],
        inventory: PlayerInventory()
    )
}

private func makeTile(
    id: TileDefinition.ID,
    coordinate: Coordinate,
    rotation: Rotation,
    edges: TileDefinition.EdgeMap
) -> BoardTile {
    let definition = TileDefinition(
        id: id,
        deck: .regular,
        edges: edges,
        connections: []
    )
    let instance = TileInstance(definitionID: id, coordinate: coordinate, rotation: rotation)
    return BoardTile(instance: instance, definition: definition)
}

private func all(_ terrain: TerrainType) -> TileDefinition.EdgeMap {
    [
        .north: terrain,
        .east: terrain,
        .south: terrain,
        .west: terrain
    ]
}
