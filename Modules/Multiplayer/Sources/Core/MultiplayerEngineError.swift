import Foundation

public enum MultiplayerEngineError: Error, Sendable, Equatable, LocalizedError {
    case notLobbyHost

    public var errorDescription: String? {
        switch self {
        case .notLobbyHost:
            return "Only the lobby host can start the match."
        }
    }
}

