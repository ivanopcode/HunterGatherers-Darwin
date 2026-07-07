import Testing
import Relux
@testable import HunterGatherersCore
@testable import HunterGatherersGameLoop

/// Regression tests for saga-level rule bugs: stale scored-feature IDs after topology
/// rebuilds, double-scored special tiles, unlimited shaman use, and missing phase guards.
@Suite("Game loop bug regressions", .serialized)
struct BugRegressionTests {

    // MARK: - Menhir bonus must not re-trigger after a committed-tile rotation

    @Test
    func rotationRebuildDoesNotRegrantMenhirBonus() async throws {
        let relux = try await makeRelux()
        await relux.dispatcher.actions {
            GameEffect.startGame(makeMenhirRotationSetup())
        }

        // Yellow closes the menhir forest -> bonus turn granted.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }
        await relux.dispatcher.actions {
            GameEffect.passMeepleAction
        }

        var snapshot = await stateSnapshot(relux)
        #expect(snapshot.deckState.isBonusTurn == true)
        #expect(snapshot.currentTile?.id == "M1")

        // Yellow plays the bonus menhir tile, then rotates it during the meeple phase,
        // forcing a topology rebuild that renumbers every feature.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 1, y: 0), rotation: .degrees0))
        }
        await relux.dispatcher.actions {
            GameEffect.rotateCommittedTile(.init(coordinate: .init(x: 1, y: 0), rotation: .degrees90))
        }
        await relux.dispatcher.actions {
            GameEffect.passMeepleAction
        }

        // The already-handled menhir forest must not grant a second bonus turn.
        snapshot = await stateSnapshot(relux)
        #expect(snapshot.deckState.isBonusTurn == false)
        #expect(snapshot.activePlayerIndex == 1)
        #expect(snapshot.currentTile?.id == "R1")
        #expect(snapshot.deckState.menhirDeckCount == 1)
    }

    // MARK: - Hunting trap animals leave the board

    @Test
    func huntingTrapAnimalsAreNotScoredAgainAtGameEnd() async throws {
        let relux = try await makeRelux()
        await relux.dispatcher.actions {
            GameEffect.startGame(makeHuntingTrapSetup())
        }

        // Yellow places the trap next to the start meadow (2 deer): +2 immediately.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }
        var snapshot = await stateSnapshot(relux)
        #expect(snapshot.players.first { $0.id == .yellow }?.score == 2)

        // Yellow puts a hunter on the trapped meadow.
        let options = try #require(snapshot.meepleOptions)
        let target = try #require(options.meepleTargets.first { $0.featureType == .grassland })
        let anchor = try #require(snapshot.meepleHighlights.anchors.first { $0.featureID == target.id })
        let pose = try #require(target.pose)
        await relux.dispatcher.actions {
            GameEffect.placeMeeple(.init(
                featureID: target.id,
                pose: pose,
                coordinate: options.tileCoordinate,
                connectionID: anchor.connectionID
            ))
        }

        // Red plays the last tile; the game ends and grasslands score.
        await relux.dispatcher.actions {
            GameEffect.commitTurn(.init(coordinate: .init(x: 1, y: 0), rotation: .degrees0, pieceAction: .pass))
        }

        snapshot = await stateSnapshot(relux)
        #expect(snapshot.phase == .finalScoring)
        // Scavenged deer are gone: final grassland scoring adds nothing on top of the trap's +2.
        #expect(snapshot.players.first { $0.id == .yellow }?.score == 2)
    }

    // MARK: - Shaman returns exactly one meeple

    @Test
    func shamanReturnsOnlyOneMeeplePerPlacement() async throws {
        let relux = try await makeRelux()
        await relux.dispatcher.actions {
            GameEffect.startGame(makeShamanSetup())
        }

        // Turn 1 (yellow): forest tile + meeple.
        await placeTileWithMeeple(relux, at: .init(x: 1, y: 0))
        // Turn 2 (red): filler, pass.
        await relux.dispatcher.actions {
            GameEffect.commitTurn(.init(coordinate: .init(x: 2, y: 0), rotation: .degrees0, pieceAction: .pass))
        }
        // Turn 3 (yellow): river tile + meeple.
        await placeTileWithMeeple(relux, at: .init(x: 3, y: 0))
        // Turn 4 (red): filler, pass.
        await relux.dispatcher.actions {
            GameEffect.commitTurn(.init(coordinate: .init(x: 4, y: 0), rotation: .degrees0, pieceAction: .pass))
        }

        var snapshot = await stateSnapshot(relux)
        let meeplesBefore = try #require(snapshot.players.first { $0.id == .yellow }).inventory.meepleCount

        // Turn 5 (yellow): shaman tile.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 5, y: 0), rotation: .degrees0))
        }
        snapshot = await stateSnapshot(relux)
        let shamanTargets = try #require(snapshot.meepleOptions).shamanTargets
        #expect(shamanTargets.count == 2)

        // First return succeeds and consumes the shaman.
        await relux.dispatcher.actions {
            GameEffect.returnMeeple(shamanTargets[0])
        }
        snapshot = await stateSnapshot(relux)
        #expect(snapshot.players.first { $0.id == .yellow }?.inventory.meepleCount == meeplesBefore + 1)
        #expect(snapshot.meepleOptions?.shamanTargets.isEmpty == true)

        // Second return (stale target from the original options) must be a no-op.
        await relux.dispatcher.actions {
            GameEffect.returnMeeple(shamanTargets[1])
        }
        snapshot = await stateSnapshot(relux)
        #expect(snapshot.players.first { $0.id == .yellow }?.inventory.meepleCount == meeplesBefore + 1)

        let remainingMeeples = try #require(snapshot.topology).features.values
            .flatMap(\.occupants)
            .filter { $0.player == .yellow }
        #expect(remainingMeeples.count == 1)
    }

    // MARK: - Logboat points are taken back on undo

    @Test
    func undoRevertsLogboatBonus() async throws {
        let relux = try await makeRelux()
        await relux.dispatcher.actions {
            GameEffect.startGame(makeLogboatUndoSetup())
        }

        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }
        var snapshot = await stateSnapshot(relux)
        #expect(snapshot.players.first { $0.id == .yellow }?.score == 2)

        await relux.dispatcher.actions {
            GameEffect.undoCommittedTilePlacement
        }
        snapshot = await stateSnapshot(relux)
        #expect(snapshot.players.first { $0.id == .yellow }?.score == 0)
        #expect(snapshot.currentTile?.id == "LOGBOAT_S")

        // Re-placing awards the bonus exactly once, not cumulatively.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }
        snapshot = await stateSnapshot(relux)
        #expect(snapshot.players.first { $0.id == .yellow }?.score == 2)
    }

    // MARK: - Undo is rejected once final scoring has run

    @Test
    func undoAfterFinalScoringIsRejected() async throws {
        let relux = try await makeRelux()
        await relux.dispatcher.actions {
            GameEffect.startGame(makeSingleTileSetup())
        }
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }
        await relux.dispatcher.actions {
            GameEffect.passMeepleAction
        }

        var snapshot = await stateSnapshot(relux)
        #expect(snapshot.phase == .finalScoring)

        await relux.dispatcher.actions {
            GameEffect.undoCommittedTilePlacement
        }
        snapshot = await stateSnapshot(relux)
        #expect(snapshot.phase == .finalScoring)
        #expect(snapshot.board.tile(at: .init(x: 0, y: 1)) != nil)
        #expect(snapshot.currentTile == nil)
    }

    // MARK: - Stray pass outside the meeple phase is ignored

    @Test
    func strayPassDuringPlacementIsIgnored() async throws {
        let relux = try await makeRelux()
        await relux.dispatcher.actions {
            GameEffect.startGame(makeSingleTileSetup())
        }

        await relux.dispatcher.actions {
            GameEffect.passMeepleAction
        }

        let snapshot = await stateSnapshot(relux)
        #expect(snapshot.phase == .placement)
        #expect(snapshot.currentTile?.id == "T1")
        #expect(snapshot.activePlayerIndex == 0)
    }

    // MARK: - Deck exhaustion ends the game without rotating the active player twice

    @Test
    func deckExhaustionRotatesActivePlayerOnce() async throws {
        let relux = try await makeRelux()
        await relux.dispatcher.actions {
            GameEffect.startGame(makeExhaustionSetup())
        }
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }
        await relux.dispatcher.actions {
            GameEffect.passMeepleAction
        }

        let snapshot = await stateSnapshot(relux)
        #expect(snapshot.phase == .finalScoring)
        // Player 1 was next and could not draw a placeable tile; the end-of-game state
        // must point at them, not skip ahead to player 0.
        #expect(snapshot.activePlayerIndex == 1)
    }

    // MARK: - Unknown deck ID is skipped, not treated as deck exhaustion

    @Test
    func unknownDeckIdIsSkippedNotEndingGame() async throws {
        let relux = try await makeRelux()
        await relux.dispatcher.actions {
            GameEffect.startGame(makeUnknownDeckIdSetup())
        }

        // The regular deck is [GHOST, T1]; GHOST has no definition. It must be skipped and T1
        // drawn, not treated as deck exhaustion (which would end the game before T1 is played).
        let snapshot = await stateSnapshot(relux)
        #expect(snapshot.phase == .placement)
        #expect(snapshot.currentTile?.id == "T1")
    }

    // MARK: - Helpers

    private func placeTileWithMeeple(_ relux: Relux, at coordinate: Coordinate) async {
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: coordinate, rotation: .degrees0))
        }
        let snapshot = await stateSnapshot(relux)
        guard let options = snapshot.meepleOptions,
              let target = options.meepleTargets.first(where: { $0.featureType != .grassland }),
              let pose = target.pose,
              let anchor = snapshot.meepleHighlights.anchors.first(where: { $0.featureID == target.id })
        else {
            Issue.record("Expected a meeple target after placement at \(coordinate)")
            return
        }
        await relux.dispatcher.actions {
            GameEffect.placeMeeple(.init(
                featureID: target.id,
                pose: pose,
                coordinate: options.tileCoordinate,
                connectionID: anchor.connectionID
            ))
        }
    }

    private func stateSnapshot(_ relux: Relux) async -> GameStateSnapshot {
        let state = await MainActor.run { relux.store.getState(GameState.self) }
        return await state.snapshot()
    }
}

// MARK: - Setups

private func makeMenhirRotationSetup() -> GameSetup {
    let start = TileDefinition(
        id: "START_MB",
        deck: .start,
        edges: [.north: .forest, .east: .grass, .south: .grass, .west: .grass],
        connections: [
            TileConnection(id: 0, from: .north, to: .north, featureType: .forest)
        ]
    )
    let forestCap = TileDefinition(
        id: "F_CAP",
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
    let grassAll = { (id: String, deck: TileDeck) in
        TileDefinition(
            id: id,
            deck: deck,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
        )
    }
    return GameSetup(
        tileDefinitions: [start, forestCap, grassAll("R1", .regular), grassAll("M1", .menhir), grassAll("M2", .menhir)],
        decks: TileDeckSet(startTileID: "START_MB", regularDeck: ["F_CAP", "R1"], menhirDeck: ["M1", "M2"]),
        players: [Player(color: .yellow), Player(color: .red)]
    )
}

private func makeHuntingTrapSetup() -> GameSetup {
    let start = TileDefinition(
        id: "START_HT",
        deck: .start,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: [
            TileConnection(
                id: 0,
                from: .north,
                to: .south,
                featureType: .grassland,
                assets: TileAssets(fish: 0, animals: [.deer, .deer], mushrooms: 0, menhir: false)
            )
        ]
    )
    let trap = TileDefinition(
        id: "TRAP",
        deck: .regular,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: [
            TileConnection(id: 0, from: .south, to: .north, featureType: .grassland)
        ],
        special: .huntingTrap
    )
    let filler = TileDefinition(
        id: "FILLER",
        deck: .regular,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
    )
    return GameSetup(
        tileDefinitions: [start, trap, filler],
        decks: TileDeckSet(startTileID: "START_HT", regularDeck: ["TRAP", "FILLER"], menhirDeck: []),
        players: [Player(color: .yellow), Player(color: .red)]
    )
}

private func makeShamanSetup() -> GameSetup {
    let grassAll = { (id: String, deck: TileDeck, special: SpecialLogic) in
        TileDefinition(
            id: id,
            deck: deck,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)],
            special: special
        )
    }
    let forestCap = TileDefinition(
        id: "P1_FOREST",
        deck: .regular,
        edges: [.north: .forest, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .north, to: .north, featureType: .forest)]
    )
    let riverCap = TileDefinition(
        id: "P2_RIVER",
        deck: .regular,
        edges: [.north: .river, .east: .grass, .south: .grass, .west: .grass],
        connections: [TileConnection(id: 0, from: .north, to: .north, featureType: .riverSegment)]
    )
    return GameSetup(
        tileDefinitions: [
            grassAll("START_SH", .start, .none),
            forestCap,
            grassAll("RED_T1", .regular, .none),
            riverCap,
            grassAll("RED_T2", .regular, .none),
            grassAll("SHAMAN_T", .regular, .shaman)
        ],
        decks: TileDeckSet(
            startTileID: "START_SH",
            regularDeck: ["P1_FOREST", "RED_T1", "P2_RIVER", "RED_T2", "SHAMAN_T"],
            menhirDeck: []
        ),
        players: [Player(color: .yellow), Player(color: .red)]
    )
}

private func makeLogboatUndoSetup() -> GameSetup {
    let startLake = TileDefinition(
        id: "START_LK",
        deck: .start,
        edges: [.north: .river, .east: .grass, .south: .grass, .west: .grass],
        connections: [
            TileConnection(id: 0, from: .north, to: .center, featureType: .riverSegment),
            TileConnection(id: 1, from: .center, to: .center, featureType: .lake)
        ],
        hasLake: true
    )
    let logboat = TileDefinition(
        id: "LOGBOAT_S",
        deck: .regular,
        edges: [.north: .grass, .east: .grass, .south: .river, .west: .grass],
        connections: [
            TileConnection(id: 0, from: .south, to: .south, featureType: .riverSegment)
        ],
        special: .logboat
    )
    return GameSetup(
        tileDefinitions: [startLake, logboat],
        decks: TileDeckSet(startTileID: "START_LK", regularDeck: ["LOGBOAT_S"], menhirDeck: []),
        players: [Player(color: .yellow), Player(color: .red)]
    )
}

private func makeSingleTileSetup() -> GameSetup {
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
    return GameSetup(
        tileDefinitions: [start, tile],
        decks: TileDeckSet(startTileID: "START", regularDeck: ["T1"], menhirDeck: []),
        players: [Player(color: .yellow), Player(color: .red)]
    )
}

private func makeUnknownDeckIdSetup() -> GameSetup {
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
    // "GHOST" is in the deck order but has no definition (data inconsistency).
    return GameSetup(
        tileDefinitions: [start, tile],
        decks: TileDeckSet(startTileID: "START", regularDeck: ["GHOST", "T1"], menhirDeck: []),
        players: [Player(color: .yellow), Player(color: .red)]
    )
}

private func makeExhaustionSetup() -> GameSetup {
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
    let unplaceable = TileDefinition(
        id: "T2_RIVERS",
        deck: .regular,
        edges: [.north: .river, .east: .river, .south: .river, .west: .river],
        connections: [TileConnection(id: 0, from: .north, to: .south, featureType: .riverSegment)]
    )
    return GameSetup(
        tileDefinitions: [start, tile, unplaceable],
        decks: TileDeckSet(startTileID: "START", regularDeck: ["T1", "T2_RIVERS"], menhirDeck: []),
        players: [Player(color: .yellow), Player(color: .red)]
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
