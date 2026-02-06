import Foundation
import Testing
@testable import TundraClans
import HunterGatherersCore
import HunterGatherersGameLoop

struct HotseatUndoTests {
    @Test
    func undoTurnToStartTruncatesMovesBeyondLowerBound() async throws {
        let suiteName = "HotseatUndoTests.undoTurnToStartTruncatesMovesBeyondLowerBound"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = HotseatGameStore(defaults: { UserDefaults(suiteName: suiteName) ?? .standard })
        let setup = makeSetup()
        await store.startNewGame(setup: setup)

        await store.appendMove(HotseatMove.passMeepleAction)

        let saveAfterCommit = await store.load()
        let lowerBound = try #require(saveAfterCommit?.undoLowerBound)
        #expect(lowerBound == 1)

        await store.appendMove(HotseatMove.setDraftRotation(Rotation.degrees90))
        await store.appendMove(HotseatMove.placeTile(coordinate: Coordinate(x: 1, y: 2), rotation: Rotation.degrees0))

        let undone = await store.undoTurnToStart()
        let saveAfterUndo = try #require(undone)
        #expect(saveAfterUndo.moves.count == lowerBound)
        #expect(saveAfterUndo.undoLowerBound == lowerBound)

        let firstMove = try #require(saveAfterUndo.moves.first)
        #expect(firstMove.isPassMeepleAction)
    }

    @Test
    func commitTurnCompactsTrailingProvisionalTileMove() async throws {
        let suiteName = "HotseatUndoTests.commitTurnCompactsTrailingProvisionalTileMove"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = HotseatGameStore(defaults: { UserDefaults(suiteName: suiteName) ?? .standard })
        let setup = makeSetup()
        await store.startNewGame(setup: setup)

        let coordinate = Coordinate(x: 1, y: 2)
        let rotation = Rotation.degrees90
        await store.appendMove(.placeTile(coordinate: coordinate, rotation: rotation))
        await store.appendMove(.commitTurn(.init(
            coordinate: coordinate,
            rotation: rotation,
            pieceAction: .pass
        )))

        let save = try #require(await store.load())
        #expect(save.moves.count == 1)
        #expect(save.moves[0].isCommitTurn)
        #expect(save.undoLowerBound == 1)
    }

    @Test
    func commitTurnCompactsTrailingProvisionalTileMoveWhenRotationChanged() async throws {
        let suiteName = "HotseatUndoTests.commitTurnCompactsTrailingProvisionalTileMoveWhenRotationChanged"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = HotseatGameStore(defaults: { UserDefaults(suiteName: suiteName) ?? .standard })
        let setup = makeSetup()
        await store.startNewGame(setup: setup)

        let coordinate = Coordinate(x: 1, y: 2)
        await store.appendMove(.placeTile(coordinate: coordinate, rotation: .degrees0))
        await store.appendMove(.commitTurn(.init(
            coordinate: coordinate,
            rotation: .degrees90,
            pieceAction: .pass
        )))

        let save = try #require(await store.load())
        #expect(save.moves.count == 1)
        #expect(save.moves[0].isCommitTurn)
        #expect(save.undoLowerBound == 1)
    }

    @Test
    func undoTurnToStartReturnsNilWhenNoMovesRecorded() async throws {
        let suiteName = "HotseatUndoTests.undoTurnToStartReturnsNilWhenNoMovesRecorded"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = HotseatGameStore(defaults: { UserDefaults(suiteName: suiteName) ?? .standard })
        let setup = makeSetup()
        await store.startNewGame(setup: setup)

        let undone = await store.undoTurnToStart()
        #expect(undone == nil)
    }

    @Test
    func undoTurnToStartRewindsLastCommittedTurnAtBoundary() async throws {
        let suiteName = "HotseatUndoTests.undoTurnToStartRewindsLastCommittedTurnAtBoundary"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = HotseatGameStore(defaults: { UserDefaults(suiteName: suiteName) ?? .standard })
        let setup = makeSetup()
        await store.startNewGame(setup: setup)

        // Turn 1 (committed)
        await store.appendMove(HotseatMove.placeTile(coordinate: Coordinate(x: 1, y: 2), rotation: Rotation.degrees0))
        await store.appendMove(HotseatMove.passMeepleAction)

        // Turn 2 (committed)
        await store.appendMove(HotseatMove.placeTile(coordinate: Coordinate(x: 2, y: 2), rotation: Rotation.degrees0))
        await store.appendMove(HotseatMove.passMeepleAction)

        let saveBefore = await store.load()
        let beforeMoves = try #require(saveBefore?.moves)
        let beforeLowerBound = try #require(saveBefore?.undoLowerBound)
        #expect(beforeMoves.count == 4)
        #expect(beforeLowerBound == beforeMoves.count)

        let undone = await store.undoTurnToStart()
        let saveAfter = try #require(undone)

        // Should rewind to the boundary after turn 1 commit (index 2).
        #expect(saveAfter.undoLowerBound == 2)
        #expect(saveAfter.moves.count == 2)
        #expect(saveAfter.moves[0].isPlaceTile)
        #expect(saveAfter.moves[1].isPassMeepleAction)
    }

    @Test
    func hotseatSaveRoundTripsSetupWithTileDefinitions() async throws {
        let suiteName = "HotseatUndoTests.hotseatSaveRoundTripsSetupWithTileDefinitions"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = HotseatGameStore(defaults: { UserDefaults(suiteName: suiteName) ?? .standard })

        let startTile = TileDefinition(
            id: "S",
            deck: .start,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: []
        )

        let tile = TileDefinition(
            id: "T",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: []
        )

        let setup = GameSetup(
            tileDefinitions: [startTile, tile],
            decks: TileDeckSet(startTileID: "S", regularDeck: ["T"], menhirDeck: []),
            players: [Player(color: .yellow)]
        )

        await store.startNewGame(setup: setup)

        let loaded = await store.load()
        let save = try #require(loaded)
        #expect(save.setup.tileDefinitions.count == 2)
        #expect(save.setup.decks.startTileID == "S")
        #expect(save.setup.decks.regularDeck == ["T"])
    }

    private func makeSetup() -> GameSetup {
        GameSetup(
            tileDefinitions: [],
            decks: TileDeckSet(startTileID: "S", regularDeck: [], menhirDeck: []),
            players: [Player(color: .yellow)]
        )
    }
}

private extension HotseatMove {
    var isPlaceTile: Bool {
        if case .placeTile = self { return true }
        return false
    }

    var isCommitTurn: Bool {
        if case .commitTurn = self { return true }
        return false
    }

    var isPassMeepleAction: Bool {
        if case .passMeepleAction = self { return true }
        return false
    }
}
