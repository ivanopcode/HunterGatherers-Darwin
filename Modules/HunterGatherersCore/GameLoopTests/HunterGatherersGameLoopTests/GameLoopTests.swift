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

    @Test
    func returnsMeepleAfterScoringClosedFeature() async throws {
        let relux = try await makeRelux()
        let setup = makeScoringSetup()
        await actions {
            GameEffect.startGame(setup)
        }
        await actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }

        var state = await MainActor.run { relux.store.getState(GameState.self) }
        var snapshot = await state.snapshot()
        let anchors = snapshot.meepleHighlights.anchors
        #expect(!anchors.isEmpty, "Meeple highlight missing for scoring test")
        guard let highlight = anchors.first else { return }
        let tileCoordinate = snapshot.meepleHighlights.tileCoordinate
        let featureID = highlight.featureID
        let connectionID = highlight.connectionID

        await actions {
            GameEffect.placeMeeple(.init(
                featureID: featureID,
                pose: .standing,
                coordinate: tileCoordinate,
                connectionID: connectionID
            ))
        }

        state = await MainActor.run { relux.store.getState(GameState.self) }
        snapshot = await state.snapshot()
        #expect(snapshot.players.first?.score == 2)
        #expect(snapshot.players.first?.inventory.meepleCount == 5)
        #expect(snapshot.topology?.features[featureID]?.occupants.isEmpty == true)
    }

    @Test
    func blocksRegularTileDuringBonusTurn() async throws {
        let relux = try await makeRelux()
        let setup = makeSetup()
        await actions {
            GameEffect.startGame(setup)
        }

        // Force a bonus state while holding a regular tile.
        let state = await MainActor.run { relux.store.getState(GameState.self) }
        let snapshot = await state.snapshot()
        let regularTile = try #require(snapshot.currentTile)

        await actions {
            GameEffect.debugForceBonus(tile: regularTile, isBonus: true)
        }

        await actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 1, y: 0), rotation: .degrees0))
        }

        let updated = await MainActor.run { relux.store.getState(GameState.self) }
        let updatedSnapshot = await updated.snapshot()

        #expect(updatedSnapshot.board.tile(at: .init(x: 1, y: 0)) == nil)
    }

    @Test
    func bonusDrawsMenhirAfterIllegalRequeue() async throws {
        let relux = try await makeRelux()
        let setup = makeMenhirTestSetup(
            menhirDeck: ["M_ILLEGAL", "M_LEGAL"],
            regularDeck: ["R1"]
        )

        await actions { GameEffect.startGame(setup) }

        // Force bonus and populate the deck
        await actions { GameEffect.debugForceBonus(tile: nil, isBonus: true) }
        await actions { GameEffect.drawTile }

        let state = await MainActor.run { relux.store.getState(GameState.self) }
        let snapshot = await state.snapshot()

        // Should have drawn the legal menhir tile, not the regular one.
        #expect(snapshot.currentTile?.id == "M_LEGAL")
        #expect(snapshot.deckState.isBonusTurn == true)
        #expect(snapshot.deckState.menhirDeckCount == 1) // illegal one requeued
    }

    @Test
    func bonusForfeitsWhenNoLegalMenhirMoves() async throws {
        let relux = try await makeRelux()
        let setup = makeMenhirTestSetup(
            menhirDeck: ["M_ILLEGAL"],
            regularDeck: ["R1", "R2"]
        )

        await actions { GameEffect.startGame(setup) }
        await actions { GameEffect.debugForceBonus(tile: nil, isBonus: true) }
        await actions { GameEffect.drawTile }

        let state = await MainActor.run { relux.store.getState(GameState.self) }
        let snapshot = await state.snapshot()

        // Bonus should be cleared, active player advanced to next.
        #expect(snapshot.deckState.isBonusTurn == false)
        #expect(snapshot.activePlayerIndex == 1 % snapshot.players.count)
        #expect(snapshot.currentTile?.deck == .regular || snapshot.currentTile == nil)
    }

    @Test
    func menhirBonusEndsAndRegularResumes() async throws {
        let relux = try await makeRelux()
        let setup = makeMenhirTestSetup(
            menhirDeck: ["M_LEGAL"],
            regularDeck: ["R1"]
        )

        await actions { GameEffect.startGame(setup) }
        await actions { GameEffect.debugForceBonus(tile: nil, isBonus: true) }
        await actions { GameEffect.drawTile }

        // Place the menhir tile legally at 0,1
        await actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }
        await actions { GameEffect.passMeepleAction } // resolve turn

        let state = await MainActor.run { relux.store.getState(GameState.self) }
        let snapshot = await state.snapshot()

        #expect(snapshot.deckState.isBonusTurn == false)
        #expect(snapshot.currentTile?.deck == .regular || snapshot.currentTile == nil)
    }

    @Test
    func bonusSkippedWhenMenhirDeckEmpty() async throws {
        let relux = try await makeRelux()
        // Empty menhir deck, but regular has tiles
        let setup = makeMenhirTestSetup(
            menhirDeck: [],
            regularDeck: ["R1", "R2"]
        )

        await actions { GameEffect.startGame(setup) }
        await actions { GameEffect.debugForceBonus(tile: nil, isBonus: true) }
        await actions { GameEffect.drawTile }

        let state = await MainActor.run { relux.store.getState(GameState.self) }
        let snapshot = await state.snapshot()

        #expect(snapshot.deckState.isBonusTurn == false)
        #expect(snapshot.activePlayerIndex == 1 % snapshot.players.count)
        #expect(snapshot.currentTile?.deck == .regular || snapshot.currentTile == nil)
    }

    @Test
    func placeHutUsesCorrectHighlightWhenMeepleAlsoAvailable() async throws {
        let relux = try await makeRelux()
        let setup = makeHutHighlightSetup()

        await actions { GameEffect.startGame(setup) }

        // Place the river-system tile above the start tile.
        await actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }

        let state = await MainActor.run { relux.store.getState(GameState.self) }
        let snapshot = await state.snapshot()
        let highlights = snapshot.meepleHighlights
        let hutAnchor = try #require(highlights.anchors.first(where: {
            if case .hut = $0.kind, $0.featureType.isRiver { return true }
            return false
        }))

        await actions {
            GameEffect.placeHut(.init(
                featureID: hutAnchor.featureID,
                coordinate: highlights.tileCoordinate,
                connectionID: hutAnchor.connectionID
            ))
        }

        let updated = await MainActor.run { relux.store.getState(GameState.self) }
        let updatedSnapshot = await updated.snapshot()
        let feature = try #require(updatedSnapshot.topology?.features[hutAnchor.featureID])

        #expect(feature.occupants.contains { if case .hut = $0.piece { return true } else { return false } })
        #expect(updatedSnapshot.players.first?.inventory.hutCount == 2)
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

private func makeMenhirTestSetup(menhirDeck: [String], regularDeck: [String]) -> GameSetup {
    // Illegal menhir: rivers only; legal menhir: grass everywhere
    let mIllegal = TileDefinition(
        id: "M_ILLEGAL",
        deck: .menhir,
        edges: [.north: .river, .east: .river, .south: .river, .west: .river],
        connections: [TileConnection(id: 0, from: .north, to: .south, featureType: .riverSegment)],
        assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
    )
    let mLegal = TileDefinition(
        id: "M_LEGAL",
        deck: .menhir,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)],
        assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
    )
    let regular = TileDefinition(
        id: "R1",
        deck: .regular,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)],
        assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
    )

    let start = TileDefinition(
        id: "START_MENHIR_TEST",
        deck: .start,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)],
        assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
    )

    var defs: [TileDefinition] = [start, mIllegal, mLegal, regular]

    // include a second regular if provided
    if regularDeck.contains("R2") {
        let r2 = TileDefinition(
            id: "R2",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)],
            assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
        )
        defs.append(r2)
    }

    return GameSetup(
        tileDefinitions: defs,
        decks: TileDeckSet(
            startTileID: "START_MENHIR_TEST",
            regularDeck: regularDeck,
            menhirDeck: menhirDeck
        ),
        players: [Player(color: .yellow), Player(color: .red)]
    )
}

private func makeHutHighlightSetup() -> GameSetup {
    let start = TileDefinition(
        id: "START_RIVER_HUT",
        deck: .start,
        edges: [.north: .river, .east: .river, .south: .river, .west: .river],
        connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .riverSegment)],
        assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
    )

    let riverSystemTile = TileDefinition(
        id: "RIVER_SYSTEM_HUT",
        deck: .regular,
        edges: [.north: .river, .east: .river, .south: .river, .west: .river],
        connections: [
            TileConnection(
                id: 0,
                from: .center,
                to: .center,
                featureType: .riverSystem,
                slots: [.nCenter, .eCenter, .sCenter, .wCenter]
            )
        ],
        hasLake: true,
        assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
    )

    return GameSetup(
        tileDefinitions: [start, riverSystemTile],
        decks: TileDeckSet(
            startTileID: "START_RIVER_HUT",
            regularDeck: ["RIVER_SYSTEM_HUT"],
            menhirDeck: []
        ),
        players: [Player(color: .yellow)]
    )
}

private func makeScoringSetup() -> GameSetup {
    let start = TileDefinition(
        id: "START_SCORING",
        deck: .start,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .north, to: .south, featureType: .grassland)],
        assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
    )
    let closedForest = TileDefinition(
        id: "T_CLOSED_FOREST",
        deck: .regular,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .forest)],
        assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
    )
    let players = [Player(color: .yellow)]
    return GameSetup(
        tileDefinitions: [start, closedForest],
        decks: TileDeckSet(startTileID: "START_SCORING", regularDeck: ["T_CLOSED_FOREST"], menhirDeck: []),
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
