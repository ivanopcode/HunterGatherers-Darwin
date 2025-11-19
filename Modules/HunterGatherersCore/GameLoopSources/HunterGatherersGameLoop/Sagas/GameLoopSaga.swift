import Foundation
import Relux
import HunterGatherersCore

public actor GameLoopSaga: Relux.Saga {
    private var definitions: [TileDefinition.ID: TileDefinition] = [:]
    private var deck: TileDeckSet = .init(startTileID: "", regularDeck: [], menhirDeck: [])
    private var board: BoardSnapshot = .init()
    private var activePlayerIndex: Int = 0
    private var currentTile: TileDefinition?
    private var currentRotation: Rotation = .degrees0
    private var scoredFeatures: Set<FeatureID> = []
    private var playerCount: Int = 1

    private let placementValidator: PlacementValidator
    private let topologyManager: TopologyManager
    private let scorer: FeatureScorer

    public init(
        placementValidator: PlacementValidator = .init(),
        topologyManager: TopologyManager = .init(),
        scorer: FeatureScorer = .init()
    ) {
        self.placementValidator = placementValidator
        self.topologyManager = topologyManager
        self.scorer = scorer
    }

    public func apply(_ effect: any Relux.Effect) async {
        guard let effect = effect as? GameEffect else { return }
        switch effect {
        case let .startGame(setup):
            await startGame(setup)
        case .drawTile:
            await drawNextTile()
        case let .setDraftRotation(rotation):
            await setDraftRotation(rotation)
        case let .placeTile(request):
            await placeTile(request)
        }
    }

    private func startGame(_ setup: GameSetup) async {
        board = .init()
        scoredFeatures.removeAll()
        definitions = Dictionary(uniqueKeysWithValues: setup.tileDefinitions.map { ($0.id, $0) })
        deck = setup.decks
        activePlayerIndex = 0
        playerCount = max(1, setup.players.count)
        currentRotation = .degrees0
        await topologyManager.reset()

        if let startDefinition = definitions[deck.startTileID] {
            let startInstance = TileInstance(
                definitionID: startDefinition.id,
                coordinate: setup.startCoordinate,
                rotation: .degrees0
            )
            let startBoardTile = BoardTile(instance: startInstance, definition: startDefinition)
            let snapshot = await topologyManager.integrate(tile: startBoardTile, board: board)
            board.place(startBoardTile)
            let boardCopy = board
            await actions {
                GameAction.updateBoard(boardCopy)
                GameAction.updateTopology(snapshot)
            }
        }

        let initialDeckState = DeckState(
            regularDeckCount: deck.regularDeck.count,
            menhirDeckCount: deck.menhirDeck.count
        )
        let activeIndex = activePlayerIndex
        await actions {
            GameAction.setPlayers(setup.players)
            GameAction.setActivePlayerIndex(activeIndex)
            GameAction.setPhase(.draft)
            GameAction.setDeckState(initialDeckState)
        }

        await drawNextTile()
    }

    private func drawNextTile() async {
        guard let tile = popNextTile() else {
            await actions {
                GameAction.setCurrentTile(nil)
                GameAction.setPhase(.finalScoring)
            }
            return
        }
        currentTile = tile
        currentRotation = .degrees0
        let deckState = DeckState(
            regularDeckCount: deck.regularDeck.count,
            menhirDeckCount: deck.menhirDeck.count
        )
        await actions {
            GameAction.setCurrentTile(tile)
            GameAction.setDeckState(deckState)
            GameAction.setPhase(.placement)
            GameAction.setDraftRotation(.degrees0)
            GameAction.setPlacementMessage(nil)
        }
    }

    private func setDraftRotation(_ rotation: Rotation) async {
        guard currentTile != nil else { return }
        currentRotation = rotation
        await actions {
            GameAction.setDraftRotation(rotation)
        }
    }

    private func placeTile(_ request: TilePlacementRequest) async {
        guard let definition = currentTile else {
            await actions {
                GameAction.setPlacementMessage("Draw a tile before placing.")
            }
            return
        }

        let validation = placementValidator.validate(
            definition: definition,
            at: request.coordinate,
            rotation: request.rotation,
            on: board
        )

        guard validation.isValid else {
            let text = placementMessage(for: validation.errors)
            await actions {
                GameAction.setPlacementMessage(text)
            }
            return
        }

        let rotation = currentRotation

        let instance = TileInstance(
            definitionID: definition.id,
            coordinate: request.coordinate,
            rotation: rotation
        )
        let boardTile = BoardTile(instance: instance, definition: definition)
        let topologySnapshot = await topologyManager.integrate(tile: boardTile, board: board)
        board.place(boardTile)
        currentTile = nil
        currentRotation = .degrees0

        let boardCopy = board
        await actions {
            GameAction.updateBoard(boardCopy)
            GameAction.updateTopology(topologySnapshot)
            GameAction.setCurrentTile(nil)
            GameAction.setDraftRotation(.degrees0)
            GameAction.setPlacementMessage(nil)
        }

        let newlyClosed = topologySnapshot.features.values.filter { feature in
            feature.openConnectors == 0 && !scoredFeatures.contains(feature.id)
        }

        if !newlyClosed.isEmpty {
            var scoredNow: Set<FeatureID> = []
            for feature in newlyClosed {
                if let outcome = scorer.score(feature: feature) {
                    scoredNow.insert(feature.id)
                    for assignment in outcome.assignments {
                        await actions {
                            GameAction.applyScore(player: assignment.player, delta: assignment.points)
                        }
                    }
                }
            }
            if !scoredNow.isEmpty {
                scoredFeatures.formUnion(scoredNow)
                let scoredBatch = scoredNow
                await actions {
                    GameAction.markFeaturesScored(scoredBatch)
                }
            }
        }

        await advanceTurn()
    }

    private func advanceTurn() async {
        activePlayerIndex = (activePlayerIndex + 1) % playerCount
        let index = activePlayerIndex
        await actions {
            GameAction.setActivePlayerIndex(index)
            GameAction.setPhase(.draft)
        }
        await drawNextTile()
    }

    private func popNextTile() -> TileDefinition? {
        guard !deck.regularDeck.isEmpty else { return nil }
        let nextID = deck.regularDeck.removeFirst()
        return definitions[nextID]
    }

    private func placementMessage(for errors: [PlacementValidationError]) -> String {
        guard !errors.isEmpty else { return "Invalid placement." }
        if errors.count == 1, let first = errors.first {
            return describe(first)
        }
        let descriptions = errors
            .map(describe)
        return descriptions.joined(separator: "\n")
    }

    private func describe(_ error: PlacementValidationError) -> String {
        switch error {
        case .tileAlreadyPlaced:
            return "A tile already occupies that coordinate."
        case .noAdjacentTile:
            return "Placement must touch at least one existing tile."
        case let .edgeMismatch(direction):
            return "\(direction.displayName) edge doesn't match its neighbor."
        }
    }
}

private extension Direction {
    var displayName: String {
        switch self {
        case .north: return "North"
        case .east: return "East"
        case .south: return "South"
        case .west: return "West"
        case .center: return "Center"
        }
    }
}
