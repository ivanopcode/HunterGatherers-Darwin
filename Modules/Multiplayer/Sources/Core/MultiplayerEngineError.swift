import Foundation
import HunterGatherersCore

/// Errors produced by `MultiplayerEngine` when performing session-level operations.
public enum MultiplayerEngineError: Error, Sendable, Equatable, LocalizedError {
    /// Attempted a lobby-host-only operation as a non-host.
    case notLobbyHost
    /// Attempted to submit a command while the match is paused.
    case matchPaused(MultiplayerPauseReason)
    /// Attempted a match-only operation while no match is active.
    case noActiveMatch
    /// Attempted a match-host-only operation as a non-host.
    case notMatchHost

    /// Localized, user-friendly error description.
    public var errorDescription: String? {
        switch self {
        case .notLobbyHost:
            return "Only the lobby host can start the match."
        case let .matchPaused(reason):
            switch reason {
            case .hostDisconnected:
                return "Match paused: waiting for the host to reconnect."
            case let .playerDisconnected(color):
                return "Match paused: waiting for \(color.rawValue.capitalized) to reconnect."
            case let .playerNetworkUnstable(color):
                return "Match paused: waiting for \(color.rawValue.capitalized)'s connection to stabilize."
            case .resyncing:
                return "Match paused: syncing…"
            }
        case .noActiveMatch:
            return "No active match."
        case .notMatchHost:
            return "Only the match host can end the match."
        }
    }
}
