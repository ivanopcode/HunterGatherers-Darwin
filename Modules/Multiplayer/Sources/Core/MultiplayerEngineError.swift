import Foundation
import HunterGatherersCore

public enum MultiplayerEngineError: Error, Sendable, Equatable, LocalizedError {
    case notLobbyHost
    case matchPaused(MultiplayerPauseReason)
    case noActiveMatch
    case notMatchHost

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
