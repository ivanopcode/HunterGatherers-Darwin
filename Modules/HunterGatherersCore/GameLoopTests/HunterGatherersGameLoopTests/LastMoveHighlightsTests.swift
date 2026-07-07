import Testing
import Relux
@testable import HunterGatherersCore
@testable import HunterGatherersGameLoop

@Suite("Last move highlights", .serialized)
struct LastMoveHighlightsTests {
    @Test
    func recordsRegularTilePlacementAsLastMove() async throws {
        let relux = try await makeRelux()

        let start = TileDefinition(
            id: "START",
            deck: .start,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
        )
        let tile = TileDefinition(
            id: "T1",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
        )

        let setup = GameSetup(
            tileDefinitions: [start, tile],
            decks: TileDeckSet(startTileID: "START", regularDeck: ["T1"], menhirDeck: []),
            players: [Player(color: .yellow), Player(color: .red)]
        )

        await relux.dispatcher.actions { GameEffect.startGame(setup) }
        await relux.dispatcher.actions { GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0)) }

        let state = await MainActor.run { relux.store.getState(GameState.self) }
        let snapshot = await state.snapshot()

        let highlights = snapshot.lastMovesHighlights
        #expect(highlights.latestMoveGroupID == 1)
        let yellowHighlights = highlights.byPlayer[.yellow] ?? []
        #expect(yellowHighlights.count == 1)
        #expect(yellowHighlights.first?.coordinate == Coordinate(x: 0, y: 1))
        #expect(yellowHighlights.first?.kind == .regular)
        #expect(yellowHighlights.first?.moveGroupID == 1)
    }

    @Test
    func menhirBonusAppendsMenhirTileToSameGroup() async throws {
        let relux = try await makeRelux()

        let start = TileDefinition(
            id: "START_EMPTY",
            deck: .start,
            edges: [.north: .grass, .east: .forest, .south: .grass, .west: .forest],
            connections: [TileConnection(id: 0, from: .west, to: .east, featureType: .forest)]
        )
        let menhirCap = TileDefinition(
            id: "MEN_FOREST_CAP_E",
            deck: .regular,
            edges: [.north: .grass, .east: .forest, .south: .grass, .west: .grass],
            connections: [
                TileConnection(
                    id: 0,
                    from: .east,
                    to: .east,
                    featureType: .forest,
                    assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: true)
                )
            ]
        )
        let forestCapWest = TileDefinition(
            id: "FOREST_CAP_W",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .forest],
            connections: [TileConnection(id: 0, from: .west, to: .west, featureType: .forest)]
        )
        let menhirBonusTile = TileDefinition(
            id: "MEN_FILL",
            deck: .menhir,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
        )

        let setup = GameSetup(
            tileDefinitions: [start, menhirCap, forestCapWest, menhirBonusTile],
            decks: TileDeckSet(startTileID: "START_EMPTY", regularDeck: ["MEN_FOREST_CAP_E", "FOREST_CAP_W"], menhirDeck: ["MEN_FILL"]),
            players: [Player(color: .red), Player(color: .blue)]
        )

        await relux.dispatcher.actions { GameEffect.startGame(setup) }

        await relux.dispatcher.actions { GameEffect.placeTile(.init(coordinate: .init(x: -1, y: 0), rotation: .degrees0)) }
        await relux.dispatcher.actions { GameEffect.passMeepleAction }

        await relux.dispatcher.actions { GameEffect.placeTile(.init(coordinate: .init(x: 1, y: 0), rotation: .degrees0)) }
        await relux.dispatcher.actions { GameEffect.passMeepleAction }

        var state = await MainActor.run { relux.store.getState(GameState.self) }
        var snapshot = await state.snapshot()

        #expect(snapshot.activePlayerIndex == 1)
        #expect(snapshot.deckState.isBonusTurn == true)

        let groupID = snapshot.lastMovesHighlights.byPlayer[.blue]?.first?.moveGroupID
        let expectedGroupID = try #require(groupID)

        // Bonus tile should already be drawn; place it and ensure it appends into the same group.
        await relux.dispatcher.actions { GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0)) }

        state = await MainActor.run { relux.store.getState(GameState.self) }
        snapshot = await state.snapshot()

        let blueHighlights = snapshot.lastMovesHighlights.byPlayer[.blue] ?? []
        #expect(blueHighlights.count == 2)
        #expect(Set(blueHighlights.map(\.kind)) == Set([.regular, .menhir]))
        #expect(Set(blueHighlights.map(\.moveGroupID)).count == 1)
        #expect(blueHighlights.allSatisfy { $0.moveGroupID == expectedGroupID })
    }

    @Test
    func undoAndReplaceMenhirBonusTileKeepsGroupPairing() async throws {
        let relux = try await makeRelux()
        await relux.dispatcher.actions { GameEffect.startGame(makeMenhirBonusSetup()) }

        // Blue closes the menhir forest, earning a bonus turn.
        await relux.dispatcher.actions { GameEffect.placeTile(.init(coordinate: .init(x: -1, y: 0), rotation: .degrees0)) }
        await relux.dispatcher.actions { GameEffect.passMeepleAction }
        await relux.dispatcher.actions { GameEffect.placeTile(.init(coordinate: .init(x: 1, y: 0), rotation: .degrees0)) }
        await relux.dispatcher.actions { GameEffect.passMeepleAction }

        var snapshot = await snapshotOf(relux)
        #expect(snapshot.deckState.isBonusTurn == true)
        let expectedGroupID = try #require(snapshot.lastMovesHighlights.byPlayer[.blue]?.first?.moveGroupID)

        // Place the bonus menhir tile, undo it, then re-place it. The regular + menhir moves
        // must stay paired in one group (the undo used to strand the pairing into a new group).
        await relux.dispatcher.actions { GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0)) }
        await relux.dispatcher.actions { GameEffect.undoCommittedTilePlacement }
        await relux.dispatcher.actions { GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0)) }

        snapshot = await snapshotOf(relux)
        let blueHighlights = snapshot.lastMovesHighlights.byPlayer[.blue] ?? []
        #expect(blueHighlights.count == 2)
        #expect(Set(blueHighlights.map(\.kind)) == Set([.regular, .menhir]))
        #expect(Set(blueHighlights.map(\.moveGroupID)).count == 1)
        #expect(blueHighlights.allSatisfy { $0.moveGroupID == expectedGroupID })
    }

    private func snapshotOf(_ relux: Relux) async -> GameStateSnapshot {
        let state = await MainActor.run { relux.store.getState(GameState.self) }
        return await state.snapshot()
    }
}

private func makeMenhirBonusSetup() -> GameSetup {
    let start = TileDefinition(
        id: "START_EMPTY",
        deck: .start,
        edges: [.north: .grass, .east: .forest, .south: .grass, .west: .forest],
        connections: [TileConnection(id: 0, from: .west, to: .east, featureType: .forest)]
    )
    let menhirCap = TileDefinition(
        id: "MEN_FOREST_CAP_E",
        deck: .regular,
        edges: [.north: .grass, .east: .forest, .south: .grass, .west: .grass],
        connections: [
            TileConnection(
                id: 0,
                from: .east,
                to: .east,
                featureType: .forest,
                assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: true)
            )
        ]
    )
    let forestCapWest = TileDefinition(
        id: "FOREST_CAP_W",
        deck: .regular,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .forest],
        connections: [TileConnection(id: 0, from: .west, to: .west, featureType: .forest)]
    )
    let menhirBonusTile = TileDefinition(
        id: "MEN_FILL",
        deck: .menhir,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
    )
    return GameSetup(
        tileDefinitions: [start, menhirCap, forestCapWest, menhirBonusTile],
        decks: TileDeckSet(startTileID: "START_EMPTY", regularDeck: ["MEN_FOREST_CAP_E", "FOREST_CAP_W"], menhirDeck: ["MEN_FILL"]),
        players: [Player(color: .red), Player(color: .blue)]
    )
}

@MainActor
private func makeRelux() async throws -> Relux {
    Relux.shared = nil
    let relux = await Relux(
        logger: Relux.Testing.Logger(),
        appStore: Relux.Store(),
        rootSaga: Relux.RootSaga()
    )
    let module = GameLoopModule()
    _ = await relux.register { module }
    if let saga = module.sagas.first as? GameLoopSaga {
        await saga.injectDispatcher(relux.dispatcher)
    }
    return relux
}
