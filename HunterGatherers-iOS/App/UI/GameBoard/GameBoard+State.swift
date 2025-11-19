import Foundation
import Relux
import HunterGatherersCore
import HunterGatherersGameLoop

extension UI.GameBoard {
    @MainActor
    final class GameBoardState: Relux.HybridState, ObservableObject {
        @Published var tiles: [Coordinate: BoardTile] = [:]
        @Published var boardSnapshot: BoardSnapshot = .init()
        @Published var phase: GamePhase = .setup
        @Published var deckState: DeckState = .init()
        @Published var currentTile: TileDefinition?
        @Published var draftRotation: Rotation = .degrees0
        @Published var placementMessage: String?
        @Published var meepleOptions: MeeplePlacementOptions?
        @Published var meepleHighlights: MeepleHighlights = .empty
        @Published var players: [Player] = []
        @Published var activePlayerIndex: Int = 0

        func reduce(with action: any Relux.Action) async {
            switch action as? GameAction {
            case let .setPhase(newPhase):
                phase = newPhase
            case let .setDeckState(state):
                deckState = state
            case let .setCurrentTile(tile):
                currentTile = tile
            case let .setDraftRotation(rotation):
                draftRotation = rotation
            case let .setPlacementMessage(message):
                placementMessage = message
            case let .setMeepleOptions(options):
                meepleOptions = options
            case let .setMeepleHighlights(highlights):
                meepleHighlights = highlights
            case let .setPlayers(players):
                self.players = players
            case let .setActivePlayerIndex(index):
                activePlayerIndex = index
            case let .updateBoard(board):
                boardSnapshot = board
                tiles = board.tilesMap
            case let .applyScore(player, delta):
                guard let idx = players.firstIndex(where: { $0.id == player }) else { break }
                var snapshot = players
                var model = snapshot[idx]
                model.score += delta
                snapshot[idx] = model
                players = snapshot
            default:
                break
            }
        }

        func cleanup() async {
            tiles = [:]
            boardSnapshot = .init()
            phase = .setup
            deckState = .init()
            currentTile = nil
            draftRotation = .degrees0
            placementMessage = nil
            meepleOptions = nil
            meepleHighlights = .empty
            players = []
            activePlayerIndex = 0
        }
    }
}

extension UI.GameBoard {
    @MainActor
    struct Module: Relux.Module {
        let states: [any Relux.AnyState]
        let sagas: [any Relux.Saga] = []

        init() {
            self.states = [GameBoardState()]
        }
    }
}
