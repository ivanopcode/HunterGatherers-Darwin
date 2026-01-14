import Foundation
import Relux
import MultiplayerAPI
import HunterGatherersCore

enum MultiplayerEffect: Relux.Effect {
    /// Starts listening for SharePlay sessions (join automatically when a session arrives).
    case startSharePlayListening

    /// Disconnects from any active session and stops listening.
    case stop

    /// Sends a game command via the active multiplayer engine.
    case submit(GameCommand)

    /// Updates the local player's lobby info (name/color/ready) and sends it to the lobby host.
    case updateLobby(displayName: String, preferredColor: PlayerColor?, isReady: Bool)

    /// Leaves the current session (if any).
    case leaveSession

    /// Host-only: starts a SharePlay match by generating a session manifest and broadcasting it.
    case hostSharePlayMatch(sessionID: UUID)
}
