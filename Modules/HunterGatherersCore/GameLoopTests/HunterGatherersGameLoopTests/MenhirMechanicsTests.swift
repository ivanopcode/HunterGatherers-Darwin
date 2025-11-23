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
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)],
            assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
        )
        let menhirCap = TileDefinition(
            id: "MEN_FOREST_CAP_E",
            deck: .regular,
            edges: [.north: .grass, .east: .forest, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .east, to: .east, featureType: .forest)],
            assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: true)
        )
        let forestCapWest = TileDefinition(
            id: "FOREST_CAP_W",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .forest],
            connections: [TileConnection(id: 0, from: .west, to: .west, featureType: .forest)],
            assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
        )
        let bridge = TileDefinition(
            id: "FOREST_BRIDGE",
            deck: .regular,
            edges: [.north: .grass, .east: .forest, .south: .grass, .west: .forest],
            connections: [TileConnection(id: 0, from: .west, to: .east, featureType: .forest)],
            assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
        )
        let menhirBonusTile = TileDefinition(
            id: "MEN_FILL",
            deck: .menhir,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)],
            assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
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

        await actions { GameEffect.startGame(setup) }

        // Red turn: place menhir cap on the left with a meeple.
        await actions {
            GameEffect.placeTile(.init(coordinate: .init(x: -1, y: 0), rotation: .degrees0))
        }
        var state = await MainActor.run { relux.store.getState(GameState.self) }
        var snapshot = await state.snapshot()
        guard let highlight = snapshot.meepleHighlights.anchors.first(where: { $0.featureType == .forest }) else { return }
        let redCoordinate = snapshot.meepleHighlights.tileCoordinate
        await actions {
            GameEffect.placeMeeple(.init(
                featureID: highlight.featureID,
                pose: .standing,
                coordinate: redCoordinate,
                connectionID: highlight.connectionID
            ))
        }
        await actions { GameEffect.passMeepleAction }

        // Blue turn: place opposing cap with meeple.
        await actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 1, y: 0), rotation: .degrees0))
        }
        await actions { GameEffect.passMeepleAction }

        // Yellow turn: place bridge to connect and close, no meeple.
        await actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 0), rotation: .degrees0))
        }
        await actions { GameEffect.passMeepleAction }

        state = await MainActor.run { relux.store.getState(GameState.self) }
        snapshot = await state.snapshot()

        let redScore = snapshot.players.first(where: { $0.id == PlayerColor.red })?.score ?? 0
        let blueScore = snapshot.players.first(where: { $0.id == PlayerColor.blue })?.score ?? 0
        #expect(redScore == 6 && blueScore == 6)
        #expect(snapshot.activePlayerIndex == 2) // Yellow keeps turn for bonus
        #expect(snapshot.deckState.isBonusTurn == true)
    }

    @Test
    func mergingCompetedForestsSharesPoints() async throws {
        let relux = try await makeRelux()

        let start = TileDefinition(
            id: "START_EMPTY",
            deck: .start,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)],
            assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
        )
        let capEast = TileDefinition(
            id: "FOREST_CAP_E",
            deck: .regular,
            edges: [.north: .grass, .east: .forest, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .east, to: .east, featureType: .forest)],
            assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
        )
        let capWest = TileDefinition(
            id: "FOREST_CAP_W",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .forest],
            connections: [TileConnection(id: 0, from: .west, to: .west, featureType: .forest)],
            assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
        )
        let bridge = TileDefinition(
            id: "FOREST_BRIDGE",
            deck: .regular,
            edges: [.north: .grass, .east: .forest, .south: .grass, .west: .forest],
            connections: [TileConnection(id: 0, from: .west, to: .east, featureType: .forest)],
            assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
        )
        let filler = TileDefinition(
            id: "FILLER",
            deck: .regular,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [TileConnection(id: 0, from: .center, to: .center, featureType: .grassland)],
            assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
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

        await actions { GameEffect.startGame(setup) }

        // Red places forest cap on the left and meeple.
        await actions {
            GameEffect.placeTile(.init(coordinate: .init(x: -1, y: 0), rotation: .degrees0))
        }
        var state = await MainActor.run { relux.store.getState(GameState.self) }
        var snapshot = await state.snapshot()
        guard let redHighlight = snapshot.meepleHighlights.anchors.first(where: { $0.featureType == .forest }) else { return }
        let redCoord = snapshot.meepleHighlights.tileCoordinate
        await actions {
            GameEffect.placeMeeple(.init(
                featureID: redHighlight.featureID,
                pose: .standing,
                coordinate: redCoord,
                connectionID: redHighlight.connectionID
            ))
        }
        await actions { GameEffect.passMeepleAction }

        // Blue places forest cap on the right and meeple.
        await actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 1, y: 0), rotation: .degrees0))
        }
        state = await MainActor.run { relux.store.getState(GameState.self) }
        snapshot = await state.snapshot()
        guard let blueHighlight = snapshot.meepleHighlights.anchors.first(where: { $0.featureType == .forest }) else { return }
        let blueCoord = snapshot.meepleHighlights.tileCoordinate
        await actions {
            GameEffect.placeMeeple(.init(
                featureID: blueHighlight.featureID,
                pose: .standing,
                coordinate: blueCoord,
                connectionID: blueHighlight.connectionID
            ))
        }
        await actions { GameEffect.passMeepleAction }

        // Yellow places bridge to merge and close the forest.
        await actions {
            GameEffect.placeTile(.init(coordinate: .init(x: 0, y: 0), rotation: .degrees0))
        }
        await actions { GameEffect.passMeepleAction }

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
