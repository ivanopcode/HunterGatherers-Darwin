import Testing
import Relux
@testable import HunterGatherersCore
@testable import HunterGatherersGameLoop

@Suite("Game loop saga", .serialized)
struct GameLoopSagaTests {
    @Test
    func startsAndDrawsTile() async throws {
        let relux = try await makeRelux()
        let setup = makeSetup()
        await actions {
            GameEffect.startGame(setup)
        }
        let state = await MainActor.run { relux.store.getState(GameState.self) }
        let snapshot = await state.snapshot()
        #expect(snapshot.phase == GamePhase.placement)
        #expect(snapshot.currentTile?.id == "T1")
        #expect(snapshot.deckState.regularDeckCount == 0)
    }

    @Test
    func placesTileAndAdvancesTurn() async throws {
        let relux = try await makeRelux()
        let setup = makeSetup()
        await actions {
            GameEffect.startGame(setup)
        }
        await actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }
        var state = await MainActor.run { relux.store.getState(GameState.self) }
        var snapshot = await state.snapshot()
        #expect(snapshot.board.tile(at: Coordinate(x: 0, y: 1)) != nil)
        #expect(snapshot.phase == GamePhase.meepleAction)

        await actions {
            GameEffect.passMeepleAction
        }

        state = await MainActor.run { relux.store.getState(GameState.self) }
        snapshot = await state.snapshot()
        #expect(snapshot.phase == GamePhase.finalScoring)
        #expect(snapshot.activePlayerIndex == 1 % snapshot.players.count)
    }
}

private func makeSetup() -> GameSetup {
    let start = TileDefinition(
        id: "START",
        deck: .start,
        edges: [.north: .forest, .east: .grass, .south: .forest, .west: .grass],
        connections: [TileConnection(id: 0, from: .north, to: .south, featureType: .forest)],
        assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
    )
    let tile = TileDefinition(
        id: "T1",
        deck: .regular,
        edges: [.north: .forest, .east: .grass, .south: .forest, .west: .grass],
        connections: [TileConnection(id: 0, from: .north, to: .south, featureType: .forest)],
        assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
    )
    let players = [Player(color: .yellow), Player(color: .red)]
    return GameSetup(
        tileDefinitions: [start, tile],
        decks: TileDeckSet(startTileID: "START", regularDeck: ["T1"], menhirDeck: []),
        players: players
    )
}

@MainActor
private func makeRelux() async throws -> Relux {
    if let existing = Relux.shared {
        return existing
    }
    let relux = await Relux(
        logger: Relux.Testing.Logger(),
        appStore: Relux.Store(),
        rootSaga: Relux.RootSaga()
    )
    let module = GameLoopModule()
    _ = await relux.register { module }
    return relux
}
