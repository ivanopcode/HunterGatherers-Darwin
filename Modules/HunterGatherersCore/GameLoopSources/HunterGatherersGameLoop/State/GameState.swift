import Foundation
import Relux
import HunterGatherersCore

public actor GameState: Relux.BusinessState {
    public private(set) var phase: GamePhase = .setup
    public private(set) var players: [Player] = []
    public private(set) var activePlayerIndex: Int = 0
    public private(set) var deckState: DeckState = .init()
    public private(set) var currentTile: TileDefinition?
    public private(set) var draftRotation: Rotation = .degrees0
    public private(set) var board: BoardSnapshot = .init()
    public private(set) var topology: TopologySnapshot?
    public private(set) var scoredFeatures: Set<FeatureID> = []
    public private(set) var lastMoveDescription: MoveDescription?
    public private(set) var lastHuntingTrapSummary: HuntingTrapSummary?
    public private(set) var lastMovesHighlights: LastMovesHighlights = .empty
    public private(set) var meepleOptions: MeeplePlacementOptions?
    public private(set) var meepleHighlights: MeepleHighlights = .empty
    public private(set) var bonusStatus: BonusStatus?
    public private(set) var placementMessage: String?
    public private(set) var logs: [GameLogEvent] = []

    public init() {}

    public func reduce(with action: any Relux.Action) async {
        guard let action = action as? GameAction else { return }

        switch action {
        case let .setPhase(newPhase):
            self.phase = newPhase
        case let .setPlayers(players):
            self.players = players
        case let .setActivePlayerIndex(index):
            self.activePlayerIndex = index
        case let .setDeckState(state):
            self.deckState = state
        case let .setCurrentTile(tile):
            self.currentTile = tile
        case let .setDraftRotation(rotation):
            self.draftRotation = rotation
        case let .setPlacementMessage(message):
            self.placementMessage = message
        case let .setLastMoveDescription(description):
            self.lastMoveDescription = description
        case let .setLastHuntingTrapSummary(summary):
            self.lastHuntingTrapSummary = summary
        case let .setLastMovesHighlights(highlights):
            self.lastMovesHighlights = highlights
        case .didScoreFeature:
            break
        case let .setMeepleOptions(options):
            self.meepleOptions = options
        case let .setMeepleHighlights(highlights):
            self.meepleHighlights = highlights
        case let .syncMeeplePhase(board, topology, options, highlights):
            self.board = board
            self.topology = topology
            self.meepleOptions = options
            self.meepleHighlights = highlights
        case let .setBonusStatus(status):
            self.bonusStatus = status
        case let .updateBoard(board):
            self.board = board
        case let .updateTopology(snapshot):
            self.topology = snapshot
        case let .markFeaturesScored(features):
            self.scoredFeatures.formUnion(features)
        case let .setScoredFeatures(features):
            self.scoredFeatures = features
        case let .applyScore(player, delta):
            guard let idx = players.firstIndex(where: { $0.id == player }) else { break }
            var updated = players[idx]
            updated.score += delta
            players[idx] = updated
        case let .log(event):
            self.logs.append(event)
        }
    }

    public func cleanup() async {
        phase = .setup
        players = []
        activePlayerIndex = 0
        deckState = .init()
        currentTile = nil
        draftRotation = .degrees0
        board = .init()
        topology = nil
        scoredFeatures.removeAll()
        lastMoveDescription = nil
        lastHuntingTrapSummary = nil
        lastMovesHighlights = .empty
        meepleOptions = nil
        meepleHighlights = .empty
        bonusStatus = nil
        placementMessage = nil
        logs.removeAll()
    }

    public func snapshot() -> GameStateSnapshot {
        GameStateSnapshot(
            phase: phase,
            players: players,
            activePlayerIndex: activePlayerIndex,
            deckState: deckState,
            currentTile: currentTile,
            draftRotation: draftRotation,
            board: board,
            topology: topology,
            scoredFeatures: scoredFeatures,
            lastMoveDescription: lastMoveDescription,
            lastHuntingTrapSummary: lastHuntingTrapSummary,
            lastMovesHighlights: lastMovesHighlights,
            meepleOptions: meepleOptions,
            meepleHighlights: meepleHighlights,
            bonusStatus: bonusStatus,
            placementMessage: placementMessage,
            logs: logs
        )
    }
}

public struct GameStateSnapshot: Sendable {
    public let phase: GamePhase
    public let players: [Player]
    public let activePlayerIndex: Int
    public let deckState: DeckState
    public let currentTile: TileDefinition?
    public let draftRotation: Rotation
    public let board: BoardSnapshot
    public let topology: TopologySnapshot?
    public let scoredFeatures: Set<FeatureID>
    public let lastMoveDescription: MoveDescription?
    public let lastHuntingTrapSummary: HuntingTrapSummary?
    public let lastMovesHighlights: LastMovesHighlights
    public let meepleOptions: MeeplePlacementOptions?
    public let meepleHighlights: MeepleHighlights
    public let bonusStatus: BonusStatus?
    public let placementMessage: String?
    public let logs: [GameLogEvent]
}
