import Foundation
import Relux
import MultiplayerCore
import MultiplayerAPI
import HunterGatherersCore
import HunterGatherersGameLoop

/// Host-side validation for a subset of `GameCommand` values.
///
/// The multiplayer engine is intentionally game-agnostic; this validator bridges host authority rules
/// (phase/legality checks) without requiring a full replay/reset when illegal commands are proposed.
struct GameCommandValidator: CommandValidating {
    func validate(_ command: GameCommand, from proposer: PeerID) async throws {
        _ = proposer

        switch command {
        case let .rotateCommittedTile(coordinate, rotation):
            try await validateRotateCommittedTile(coordinate: coordinate, rotation: rotation)
        case let .undoCommittedTilePlacement(coordinate):
            try await validateUndoCommittedTilePlacement(coordinate: coordinate)
        default:
            return
        }
    }

    private func validateRotateCommittedTile(coordinate: Coordinate, rotation: Rotation) async throws {
        let snapshot = try await gameSnapshot()

        guard snapshot.phase == .meepleAction else {
            throw CommandValidationError("Cannot rotate tile outside meeple action phase.")
        }
        guard snapshot.meepleOptions != nil else {
            throw CommandValidationError("No meeple action pending.")
        }
        guard coordinate == snapshot.meepleHighlights.tileCoordinate else {
            throw CommandValidationError("Rotation must target the current tile.")
        }
        guard let tile = snapshot.board.tile(at: coordinate) else {
            throw CommandValidationError("No tile found at target coordinate.")
        }
        guard rotation != tile.instance.rotation else {
            throw CommandValidationError("Rotation is unchanged.")
        }

        var tiles = snapshot.board.tilesMap
        tiles.removeValue(forKey: coordinate)
        let boardWithoutCurrentTile = BoardSnapshot(tiles: tiles)

        let validation = PlacementValidator().validate(
            definition: tile.definition,
            at: coordinate,
            rotation: rotation,
            on: boardWithoutCurrentTile
        )
        guard validation.isValid else {
            throw CommandValidationError("Cannot rotate tile to this orientation.")
        }
    }

    private func validateUndoCommittedTilePlacement(coordinate: Coordinate) async throws {
        let snapshot = try await gameSnapshot()

        guard snapshot.phase == .meepleAction else {
            throw CommandValidationError("Cannot undo tile outside meeple action phase.")
        }
        guard snapshot.meepleOptions != nil else {
            throw CommandValidationError("No meeple action pending.")
        }
        guard coordinate == snapshot.meepleHighlights.tileCoordinate else {
            throw CommandValidationError("Undo must target the current tile.")
        }
        guard snapshot.board.tile(at: coordinate) != nil else {
            throw CommandValidationError("No tile found at target coordinate.")
        }
    }

    private func gameSnapshot() async throws -> GameStateSnapshot {
        let state: GameState = await MainActor.run {
            Relux.shared.store.getState(GameState.self)
        }
        return await state.snapshot()
    }
}

