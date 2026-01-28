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
        await relux.dispatcher.actions {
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
        await relux.dispatcher.actions {
            GameEffect.startGame(setup)
        }
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }
        var state = await MainActor.run { relux.store.getState(GameState.self) }
        var snapshot = await state.snapshot()
        #expect(snapshot.board.tile(at: Coordinate(x: 0, y: 1)) != nil)
        #expect(snapshot.phase == GamePhase.meepleAction)

        await relux.dispatcher.actions {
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
        await relux.dispatcher.actions {
            GameEffect.startGame(setup)
        }
        await relux.dispatcher.actions {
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

        await relux.dispatcher.actions {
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
        await relux.dispatcher.actions {
            GameEffect.startGame(setup)
        }

        // Force a bonus state while holding a regular tile.
        let state = await MainActor.run { relux.store.getState(GameState.self) }
        let snapshot = await state.snapshot()
        let regularTile = try #require(snapshot.currentTile)

        await relux.dispatcher.actions {
            GameEffect.debugForceBonus(tile: regularTile, isBonus: true)
        }

        await relux.dispatcher.actions {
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

        await relux.dispatcher.actions { GameEffect.startGame(setup) }

        // Force bonus and populate the deck
        await relux.dispatcher.actions { GameEffect.debugForceBonus(tile: nil, isBonus: true) }
        await relux.dispatcher.actions { GameEffect.drawTile }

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

        await relux.dispatcher.actions { GameEffect.startGame(setup) }
        await relux.dispatcher.actions { GameEffect.debugForceBonus(tile: nil, isBonus: true) }
        await relux.dispatcher.actions { GameEffect.drawTile }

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

        await relux.dispatcher.actions { GameEffect.startGame(setup) }
        await relux.dispatcher.actions { GameEffect.debugForceBonus(tile: nil, isBonus: true) }
        await relux.dispatcher.actions { GameEffect.drawTile }

        // Place the menhir tile legally at 0,1
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }
        await relux.dispatcher.actions { GameEffect.passMeepleAction } // resolve turn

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

        await relux.dispatcher.actions { GameEffect.startGame(setup) }
        await relux.dispatcher.actions { GameEffect.debugForceBonus(tile: nil, isBonus: true) }
        await relux.dispatcher.actions { GameEffect.drawTile }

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

        await relux.dispatcher.actions { GameEffect.startGame(setup) }

        // Place the river-system tile above the start tile.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }

        let state = await MainActor.run { relux.store.getState(GameState.self) }
        let snapshot = await state.snapshot()
        let highlights = snapshot.meepleHighlights
        let hutAnchor = try #require(highlights.anchors.first(where: {
            if case .hut = $0.kind, $0.featureType.isRiver { return true }
            return false
        }))

        await relux.dispatcher.actions {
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

    @Test
    func keepsHutOnRiverSystemAfterFishermanScores() async throws {
        let relux = try await makeRelux()
        let setup = makeHutPersistsAfterRiverScoringSetup()

        await relux.dispatcher.actions { GameEffect.startGame(setup) }

        // Yellow: place the middle river tile above the start tile and place a hut.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }

        var state = await MainActor.run { relux.store.getState(GameState.self) }
        var snapshot = await state.snapshot()
        let hutAnchor = try #require(snapshot.meepleHighlights.anchors.first(where: {
            if case .hut = $0.kind, $0.featureType.isRiver { return true }
            return false
        }))
        let hutTileCoordinate = snapshot.meepleHighlights.tileCoordinate

        await relux.dispatcher.actions {
            GameEffect.placeHut(.init(
                featureID: hutAnchor.featureID,
                coordinate: hutTileCoordinate,
                connectionID: hutAnchor.connectionID
            ))
        }

        // Red: place the closing river cap above and drop a fisherman to score the river.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 2), rotation: .degrees0))
        }

        state = await MainActor.run { relux.store.getState(GameState.self) }
        snapshot = await state.snapshot()
        let fishermanAnchor = try #require(snapshot.meepleHighlights.anchors.first(where: {
            guard $0.featureType.isRiver else { return false }
            if case let .meeple(pose) = $0.kind { return pose == .standing }
            return false
        }))
        let fishermanTileCoordinate = snapshot.meepleHighlights.tileCoordinate

        await relux.dispatcher.actions {
            GameEffect.placeMeeple(.init(
                featureID: fishermanAnchor.featureID,
                pose: .standing,
                coordinate: fishermanTileCoordinate,
                connectionID: fishermanAnchor.connectionID
            ))
        }

        let updated = await MainActor.run { relux.store.getState(GameState.self) }
        let updatedSnapshot = await updated.snapshot()

        // Meeple should return after scoring; hut must persist for final scoring.
        let yellow = try #require(updatedSnapshot.players.first(where: { $0.id == .yellow }))
        let red = try #require(updatedSnapshot.players.first(where: { $0.id == .red }))

        #expect(yellow.inventory.hutCount == 2)
        #expect(red.inventory.meepleCount == 5)

        let riverFeatures = updatedSnapshot.topology?.features.values.filter { $0.type.isRiver } ?? []
        let huts = riverFeatures
            .flatMap(\.occupants)
            .filter { if case .hut = $0.piece { return true } else { return false } }

        #expect(huts.count == 1)
        #expect(huts.first?.player == .yellow)
        #expect(huts.first?.piece == .hut)
    }

    @Test
    func preventsPhantomPlacementOnOldTiles() async throws {
        let relux = try await makeRelux()
        
        // Setup with Start + 2 Regular tiles (T1, T2)
        // START: Forest North
        // T1: Forest South (connects to START)
        // T2: Any (Grass)
        let start = TileDefinition(
            id: "START",
            deck: .start,
            edges: [.north: .forest, .east: .grass, .south: .forest, .west: .grass],
            connections: [TileConnection(id: 0, from: .north, to: .south, featureType: .forest)]
        )
        let t1 = TileDefinition(
            id: "T1",
            deck: .regular,
            edges: [.north: .forest, .east: .grass, .south: .forest, .west: .grass],
            connections: [TileConnection(id: 0, from: .north, to: .south, featureType: .forest)]
        )
        let t2 = TileDefinition(
            id: "T2",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
        )
        
        let setup = GameSetup(
            tileDefinitions: [start, t1, t2],
            decks: TileDeckSet(startTileID: "START", regularDeck: ["T1", "T2"], menhirDeck: []),
            players: [Player(color: .yellow), Player(color: .red)]
        )
        
        // Start Game. Yellow's Turn.
        await relux.dispatcher.actions { GameEffect.startGame(setup) }
        
        // Yellow draws T1. Places at (0,1) (North of Start).
        // T1 South (Forest) connects to Start North (Forest).
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }
        
        // Pass meeple phase for Yellow.
        await relux.dispatcher.actions { GameEffect.passMeepleAction }
        
        // Red's Turn. Red draws T2.
        // Red must place T2 to enter Meeple Phase.
        // Place T2 at (1, 0) (East of Start). Start East=Grass, T2 West=Grass. Valid.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 1, y: 0), rotation: .degrees0))
        }
        
        var state = await MainActor.run { relux.store.getState(GameState.self) }
        var snapshot = await state.snapshot()
        
        // Verify T2 placed and phase is meepleAction
        #expect(snapshot.board.tile(at: .init(x: 1, y: 0)) != nil, "T2 should be placed")
        #expect(snapshot.phase == .meepleAction, "Phase should be meepleAction")
        #expect(snapshot.meepleOptions != nil, "Meeple options should be available")
        
        // Now we are in Meeple Phase. Options exist for (1, 0).
        // Red tries to place a meeple on T1 (at 0,1), which was placed last turn.
        // We need to find a valid feature ID on (0,1).
        let topology = try #require(snapshot.topology)
        let t1Features = try #require(topology.tileFeatures[Coordinate(x: 0, y: 1)])
        let forestFeatureID = try #require(t1Features[0]) // Connection 0 is Forest
        
        // Verify Red has full inventory
        let red = try #require(snapshot.players.first(where: { $0.id == .red }))
        #expect(red.inventory.meepleCount == 5)
        
        // ATTEMPT ILLEGAL PLACEMENT: Red places meeple on previous tile (0,1)
        await relux.dispatcher.actions {
            GameEffect.placeMeeple(.init(
                featureID: forestFeatureID,
                pose: .standing,
                coordinate: Coordinate(x: 0, y: 1), // Previous tile coordinate
                connectionID: 0
            ))
        }
        
        state = await MainActor.run { relux.store.getState(GameState.self) }
        snapshot = await state.snapshot()
        
        // Assertions:
        // 1. Placement message indicates failure
        #expect(snapshot.placementMessage == "Can only place meeple on the current tile.")
        
        // 2. Red's inventory is unchanged (placement rejected)
        let redAfter = try #require(snapshot.players.first(where: { $0.id == .red }))
        #expect(redAfter.inventory.meepleCount == 5)
        
        // 3. Feature is empty
        let feature = try #require(snapshot.topology?.features[forestFeatureID])
        #expect(feature.occupants.isEmpty)
    }

    @Test
    func finalRegularTileTriggeringBonusTurnMovesToBonusBeforeEnding() async throws {
        let relux = try await makeRelux()
        
        // Setup:
        // Start Tile: Forest North
        // Regular Tile: Forest South (connects to Start), has MENHIR.
        // Menhir Tile: Legal placement.
        
        let start = TileDefinition(
            id: "START_MENHIR_BUG",
            deck: .start,
            edges: [.north: .forest, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .north, to: .north, featureType: .forest)]
        )
        
        let menhirRegular = TileDefinition(
            id: "REG_MENHIR",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .forest, .west: .grass],
            connections: [
                TileConnection(
                    id: 0,
                    from: .south,
                    to: .south,
                    featureType: .forest,
                    assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: true)
                )
            ]
        )
        
        let bonusTile = TileDefinition(
            id: "BONUS_TILE",
            deck: .menhir,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
        )
        
        let setup = GameSetup(
            tileDefinitions: [start, menhirRegular, bonusTile],
            decks: TileDeckSet(startTileID: "START_MENHIR_BUG", regularDeck: ["REG_MENHIR"], menhirDeck: ["BONUS_TILE"]),
            players: [Player(color: .yellow)]
        )
        
        await relux.dispatcher.actions { GameEffect.startGame(setup) }
        
        // Place the final regular tile at (0, 1) (North of Start).
        // Start is at (0,0). Start has Forest North.
        // REG_MENHIR has Forest South.
        // Placing REG_MENHIR at (0, 1) puts its South edge against Start's North edge. Match!
        
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }
        
        // Verify we are in Meeple Phase
        var state = await MainActor.run { relux.store.getState(GameState.self) }
        var snapshot = await state.snapshot()
        #expect(snapshot.phase == .meepleAction)
        
        // Pass meeple. This should trigger scoring.
        // The forest is closed (Start North <-> Reg South).
        // Reg South has Menhir.
        // Should trigger Bonus Turn.
        
        await relux.dispatcher.actions { GameEffect.passMeepleAction }
        
        state = await MainActor.run { relux.store.getState(GameState.self) }
        snapshot = await state.snapshot()
        
        // BUG ASSERTION:
        // Current behavior: Phase is .finalScoring
        // Expected behavior: Phase is .draft (or placement), deckState.isBonusTurn is true
        
        #expect(snapshot.deckState.isBonusTurn, "Should be in bonus turn")
        #expect(snapshot.phase != .finalScoring, "Should not be in final scoring")
        #expect(snapshot.currentTile?.id == "BONUS_TILE", "Should have drawn the bonus tile")
    }
}

private func makeSetup() -> GameSetup {
    let start = TileDefinition(
        id: "START",
        deck: .start,
        edges: [.north: .forest, .east: .grass, .south: .forest, .west: .grass],
        connections: [TileConnection(id: 0, from: .north, to: .south, featureType: .forest)]
    )
    let tile = TileDefinition(
        id: "T1",
        deck: .regular,
        edges: [.north: .forest, .east: .grass, .south: .forest, .west: .grass],
        connections: [TileConnection(id: 0, from: .north, to: .south, featureType: .forest)]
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
        connections: [TileConnection(id: 0, from: .north, to: .south, featureType: .riverSegment)]
    )
    let mLegal = TileDefinition(
        id: "M_LEGAL",
        deck: .menhir,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
    )
    let regular = TileDefinition(
        id: "R1",
        deck: .regular,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
    )

    let start = TileDefinition(
        id: "START_MENHIR_TEST",
        deck: .start,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
    )

    var defs: [TileDefinition] = [start, mIllegal, mLegal, regular]

    // include a second regular if provided
    if regularDeck.contains("R2") {
        let r2 = TileDefinition(
            id: "R2",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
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
        connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .riverSegment)]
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
        hasLake: true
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

private func makeHutPersistsAfterRiverScoringSetup() -> GameSetup {
    let start = TileDefinition(
        id: "START_RIVER_CAP",
        deck: .start,
        edges: [.north: .river, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .north, to: .center, featureType: .riverSegment)]
    )

    let middle = TileDefinition(
        id: "RIVER_MID",
        deck: .regular,
        edges: [.north: .river, .east: .grass, .south: .river, .west: .grass],
        connections: [TileConnection(id: 0, from: .north, to: .south, featureType: .riverSegment)]
    )

    let end = TileDefinition(
        id: "RIVER_END",
        deck: .regular,
        edges: [.north: .grass, .east: .grass, .south: .river, .west: .grass],
        connections: [TileConnection(id: 0, from: .south, to: .center, featureType: .riverSegment)]
    )

    let filler = TileDefinition(
        id: "FILLER",
        deck: .regular,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
    )

    return GameSetup(
        tileDefinitions: [start, middle, end, filler],
        decks: TileDeckSet(
            startTileID: "START_RIVER_CAP",
            regularDeck: ["RIVER_MID", "RIVER_END", "FILLER"],
            menhirDeck: []
        ),
        players: [Player(color: .yellow), Player(color: .red)]
    )
}

private func makeScoringSetup() -> GameSetup {
    let start = TileDefinition(
        id: "START_SCORING",
        deck: .start,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .north, to: .south, featureType: .grassland)]
    )
    let closedForest = TileDefinition(
        id: "T_CLOSED_FOREST",
        deck: .regular,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .forest)]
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
    // Create isolated Relux instance for testing
    let relux = await Relux(
        logger: Relux.Testing.Logger(),
        appStore: Relux.Store(),
        rootSaga: Relux.RootSaga(),
        bindToShared: false
    )
    let module = GameLoopModule()
    _ = await relux.register { module }
    
    // Inject the isolated dispatcher into the saga so it doesn't use Relux.shared
    if let saga = module.sagas.first as? GameLoopSaga {
        await saga.injectDispatcher(relux.dispatcher)
    }
    
    return relux
}
