import Testing
import Relux
@testable import HunterGatherersCore
@testable import HunterGatherersGameLoop

@Suite("Menhir mechanics", .serialized)
struct MenhirMechanicsTests {
    @Test
    func playerClosesOpponentsMenhirForestGetsBonusTurn() async throws {
        let relux = try await makeRelux()

        let start = TileDefinition(
            id: "START_EMPTY",
            deck: .start,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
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
        let bridge = TileDefinition(
            id: "FOREST_BRIDGE",
            deck: .regular,
            edges: [.north: .grass, .east: .forest, .south: .grass, .west: .forest],
            connections: [TileConnection(id: 0, from: .west, to: .east, featureType: .forest)]
        )
        let menhirBonusTile = TileDefinition(
            id: "MEN_FILL",
            deck: .menhir,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
        )

        let setup = GameSetup(
            tileDefinitions: [start, menhirCap, forestCapWest, bridge, menhirBonusTile],
            decks: TileDeckSet(
                startTileID: "START_EMPTY",
                regularDeck: ["MEN_FOREST_CAP_E", "FOREST_CAP_W", "FOREST_BRIDGE"],
                menhirDeck: ["MEN_FILL"]
            ),
            players: [Player(color: .red), Player(color: .blue), Player(color: .yellow)]
        )

        await relux.dispatcher.actions { GameEffect.startGame(setup) }

        // Red turn: place menhir cap on the left with a meeple.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: -1, y: 0), rotation: .degrees0))
        }
        var state = await MainActor.run { relux.store.getState(GameState.self) }
        var snapshot = await state.snapshot()
        guard let highlight = snapshot.meepleHighlights.anchors.first(where: { $0.featureType == .forest }) else { return }
        let redCoordinate = snapshot.meepleHighlights.tileCoordinate
        await relux.dispatcher.actions {
            GameEffect.placeMeeple(.init(
                featureID: highlight.featureID,
                pose: .standing,
                coordinate: redCoordinate,
                connectionID: highlight.connectionID
            ))
        }
        await relux.dispatcher.actions { GameEffect.passMeepleAction }

        // Blue turn: place opposing cap with meeple.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 1, y: 0), rotation: .degrees0))
        }
        await relux.dispatcher.actions { GameEffect.passMeepleAction }

        // Yellow turn: place bridge to connect and close, no meeple.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 0), rotation: .degrees0))
        }
        await relux.dispatcher.actions { GameEffect.passMeepleAction }

        state = await MainActor.run { relux.store.getState(GameState.self) }
        snapshot = await state.snapshot()

        let redScore = snapshot.players.first(where: { $0.id == PlayerColor.red })?.score ?? 0
        let blueScore = snapshot.players.first(where: { $0.id == PlayerColor.blue })?.score ?? 0
        #expect(redScore == 6 && blueScore == 6)
        #expect(snapshot.activePlayerIndex == 2) // Yellow keeps turn for bonus
        #expect(snapshot.deckState.isBonusTurn == true)
    }

    @Test
    func menhirBonusTriggersOnlyOnceForUnscoredMenhirForest() async throws {
        let relux = try await makeRelux()

        let start = TileDefinition(
            id: "START_EMPTY",
            deck: .start,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
        )
        let bridge = TileDefinition(
            id: "FOREST_BRIDGE",
            deck: .regular,
            edges: [.north: .grass, .east: .forest, .south: .grass, .west: .forest],
            connections: [TileConnection(id: 0, from: .west, to: .east, featureType: .forest)]
        )
        let menhirCapEast = TileDefinition(
            id: "MENHIR_CAP_E",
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
        let capWest = TileDefinition(
            id: "CAP_W",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .forest],
            connections: [TileConnection(id: 0, from: .west, to: .west, featureType: .forest)]
        )
        let filler1 = TileDefinition(
            id: "FILLER_1",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
        )
        let filler2 = TileDefinition(
            id: "FILLER_2",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
        )
        let menhir1 = TileDefinition(
            id: "MEN_FILL_1",
            deck: .menhir,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
        )
        let menhir2 = TileDefinition(
            id: "MEN_FILL_2",
            deck: .menhir,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
        )

        let setup = GameSetup(
            tileDefinitions: [start, bridge, menhirCapEast, capWest, filler1, filler2, menhir1, menhir2],
            decks: TileDeckSet(
                startTileID: "START_EMPTY",
                regularDeck: ["FOREST_BRIDGE", "MENHIR_CAP_E", "CAP_W", "FILLER_1", "FILLER_2"],
                menhirDeck: ["MEN_FILL_1", "MEN_FILL_2"]
            ),
            players: [Player(color: .red), Player(color: .blue)]
        )

        await relux.dispatcher.actions { GameEffect.startGame(setup) }

        // Red: place the bridge above start.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 1), rotation: .degrees0))
        }
        await relux.dispatcher.actions { GameEffect.passMeepleAction }

        // Blue: place menhir cap to connect, but do NOT place a meeple (no scoring outcome expected).
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: -1, y: 1), rotation: .degrees0))
        }
        await relux.dispatcher.actions { GameEffect.passMeepleAction }

        // Red: cap the other side, closing a menhir forest (bonus should trigger once).
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 1, y: 1), rotation: .degrees0))
        }
        await relux.dispatcher.actions { GameEffect.passMeepleAction }

        var state = await MainActor.run { relux.store.getState(GameState.self) }
        var snapshot = await state.snapshot()
        #expect(snapshot.activePlayerIndex == 0)
        #expect(snapshot.deckState.isBonusTurn == true)

        // Bonus: play a menhir tile.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 2), rotation: .degrees0))
        }
        await relux.dispatcher.actions { GameEffect.passMeepleAction }

        state = await MainActor.run { relux.store.getState(GameState.self) }
        snapshot = await state.snapshot()
        #expect(snapshot.activePlayerIndex == 1)
        #expect(snapshot.deckState.isBonusTurn == false)
        #expect(snapshot.currentTile?.id == "FILLER_1")

        // Blue: unrelated regular placement must NOT re-trigger menhir bonus from the already-closed forest.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 3), rotation: .degrees0))
        }
        await relux.dispatcher.actions { GameEffect.passMeepleAction }

        state = await MainActor.run { relux.store.getState(GameState.self) }
        snapshot = await state.snapshot()
        #expect(snapshot.activePlayerIndex == 0)
        #expect(snapshot.deckState.isBonusTurn == false)
        #expect(snapshot.currentTile?.id == "FILLER_2")
    }

    @Test
    func mergingCompetedForestsSharesPoints() async throws {
        let relux = try await makeRelux()

        let start = TileDefinition(
            id: "START_EMPTY",
            deck: .start,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
        )
        let capEast = TileDefinition(
            id: "FOREST_CAP_E",
            deck: .regular,
            edges: [.north: .grass, .east: .forest, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .east, to: .east, featureType: .forest)]
        )
        let capWest = TileDefinition(
            id: "FOREST_CAP_W",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .forest],
            connections: [TileConnection(id: 0, from: .west, to: .west, featureType: .forest)]
        )
        let bridge = TileDefinition(
            id: "FOREST_BRIDGE",
            deck: .regular,
            edges: [.north: .grass, .east: .forest, .south: .grass, .west: .forest],
            connections: [TileConnection(id: 0, from: .west, to: .east, featureType: .forest)]
        )
        let filler = TileDefinition(
            id: "FILLER",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)]
        )

        let setup = GameSetup(
            tileDefinitions: [start, capEast, capWest, bridge, filler],
            decks: TileDeckSet(
                startTileID: "START_EMPTY",
                regularDeck: ["FOREST_CAP_E", "FOREST_CAP_W", "FOREST_BRIDGE", "FILLER"],
                menhirDeck: []
            ),
            players: [Player(color: .red), Player(color: .blue), Player(color: .yellow)]
        )

        await relux.dispatcher.actions { GameEffect.startGame(setup) }

        // Red places forest cap on the left and meeple.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: -1, y: 0), rotation: .degrees0))
        }
        var state = await MainActor.run { relux.store.getState(GameState.self) }
        var snapshot = await state.snapshot()
        guard let redHighlight = snapshot.meepleHighlights.anchors.first(where: { $0.featureType == .forest }) else { return }
        let redCoord = snapshot.meepleHighlights.tileCoordinate
        await relux.dispatcher.actions {
            GameEffect.placeMeeple(.init(
                featureID: redHighlight.featureID,
                pose: .standing,
                coordinate: redCoord,
                connectionID: redHighlight.connectionID
            ))
        }
        await relux.dispatcher.actions { GameEffect.passMeepleAction }

        // Blue places forest cap on the right and meeple.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 1, y: 0), rotation: .degrees0))
        }
        state = await MainActor.run { relux.store.getState(GameState.self) }
        snapshot = await state.snapshot()
        guard let blueHighlight = snapshot.meepleHighlights.anchors.first(where: { $0.featureType == .forest }) else { return }
        let blueCoord = snapshot.meepleHighlights.tileCoordinate
        await relux.dispatcher.actions {
            GameEffect.placeMeeple(.init(
                featureID: blueHighlight.featureID,
                pose: .standing,
                coordinate: blueCoord,
                connectionID: blueHighlight.connectionID
            ))
        }
        await relux.dispatcher.actions { GameEffect.passMeepleAction }

        // Yellow places bridge to merge and close the forest.
        await relux.dispatcher.actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 0), rotation: .degrees0))
        }
        await relux.dispatcher.actions { GameEffect.passMeepleAction }

        state = await MainActor.run { relux.store.getState(GameState.self) }
        snapshot = await state.snapshot()

        let redScore = snapshot.players.first(where: { $0.id == PlayerColor.red })?.score ?? 0
        let blueScore = snapshot.players.first(where: { $0.id == PlayerColor.blue })?.score ?? 0
        #expect(redScore == blueScore)
        #expect(redScore == 6)
    }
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
