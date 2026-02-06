import Foundation
import HunterGatherersGameLoop

actor HotseatGameStore {
    private enum Keys {
        static let hotseatSave = "com.tundraclans.huntergatherers.hotseat.save"
    }

    static let shared = HotseatGameStore()

    private let defaults: UserDefaults
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(defaults: @Sendable () -> UserDefaults = { .standard }) {
        self.defaults = defaults()

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        self.encoder = encoder

        self.decoder = JSONDecoder()
    }

    func hasSave() -> Bool {
        defaults.data(forKey: Keys.hotseatSave) != nil
    }

    func load() -> HotseatSave? {
        guard let data = defaults.data(forKey: Keys.hotseatSave) else { return nil }
        return try? decoder.decode(HotseatSave.self, from: data)
    }

    func save(_ save: HotseatSave) {
        guard let data = try? encoder.encode(save) else { return }
        defaults.set(data, forKey: Keys.hotseatSave)
    }

    func clear() {
        defaults.removeObject(forKey: Keys.hotseatSave)
    }

    func startNewGame(setup: GameSetup) {
        save(.init(setup: setup, moves: []))
    }

    func appendMove(_ move: HotseatMove) {
        guard var current = load() else { return }
        if case let .commitTurn(request) = move,
           let lastMove = current.moves.last,
           case let .placeTile(coordinate, _) = lastMove,
           coordinate == request.coordinate,
           current.moves.count > current.undoLowerBound {
            current.moves.removeLast()
        }
        current.moves.append(move)
        switch move {
        case .commitTurn, .placeMeeple, .placeHut, .passMeepleAction:
            current.undoLowerBound = current.moves.count
        case .setDraftRotation, .placeTile, .returnMeeple:
            break
        }
        save(current)
    }

    @discardableResult
    func popLastMove() -> HotseatSave? {
        guard var current = load(), current.moves.count > current.undoLowerBound else { return nil }
        current.moves.removeLast()
        save(current)
        return current
    }

    @discardableResult
    func undoTurnToStart() -> HotseatSave? {
        guard var current = load() else { return nil }

        // If we have any uncommitted actions in the current turn, drop them to return to the
        // start of the turn (tile-in-hand).
        if current.moves.count > current.undoLowerBound {
            current.moves = Array(current.moves.prefix(current.undoLowerBound))
            save(current)
            return current
        }

        // If we're already at a commit boundary (start of the next turn), allow undoing the most
        // recently committed turn by rewinding to the previous boundary.
        guard current.undoLowerBound > 0 else { return nil }

        let lastCommittedIndex = current.undoLowerBound - 1
        var previousBoundary = 0
        if lastCommittedIndex > 0 {
            for index in stride(from: lastCommittedIndex - 1, through: 0, by: -1) {
                if current.moves[index].isTurnCommitMarker {
                    previousBoundary = index + 1
                    break
                }
            }
        }

        current.moves = Array(current.moves.prefix(previousBoundary))
        current.undoLowerBound = previousBoundary
        save(current)
        return current
    }
}

private extension HotseatMove {
    var isTurnCommitMarker: Bool {
        switch self {
        case .commitTurn, .placeMeeple, .placeHut, .passMeepleAction:
            return true
        case .setDraftRotation, .placeTile, .returnMeeple:
            return false
        }
    }
}
