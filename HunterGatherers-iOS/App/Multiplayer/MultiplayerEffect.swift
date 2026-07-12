import Foundation
import Relux
import MultiplayerAPI
import HunterGatherersCore

enum MultiplayerEffect: Relux.Effect {
    /// Starts listening for SharePlay sessions (join automatically when a session arrives).
    case startSharePlayListening

    /// Start (or join) a server-relay "Play Online" session scoped to a room code. Swaps the engine
    /// onto the WebSocket relay transport and enters the same lobby/match flow as SharePlay.
    case startRelaySession(room: String)

    /// Local device network stability changed.
    ///
    /// This effect is dispatched internally (not by UI) to proactively pause the match during
    /// transient connection changes and to resume once the connection is stable again.
    case localNetworkStabilityChanged(isStable: Bool, reason: String?)

    /// Disconnects from any active session and stops listening.
    case stop

    /// Sends a game command via the active multiplayer engine.
    ///
    /// `commandID` must be created at the start of any optimistic UI flow so the saga can later
    /// reconcile the optimistic state when it observes `commandCommitted(commandID)` / `rejectCommand(commandID)`.
    case submit(commandID: UUID, command: GameCommand)

    /// Forces a full resync (manual recovery escape hatch).
    ///
    /// - Host: broadcasts a full sync snapshot (manifest + committed log) to all peers.
    /// - Client: restarts local match state from the manifest and requests a full resync from seq 1.
    case forceResync

    /// Updates the local player's lobby info (name/color/ready) and sends it to the lobby host.
    case updateLobby(displayName: String, preferredColor: PlayerColor?, isReady: Bool)

    /// Leaves the current session (if any).
    case leaveSession

    /// Ends the active match (host broadcasts to all; non-host leaves the session locally).
    case endMatch

    /// Host-only: starts a SharePlay match by generating a session manifest and broadcasting it.
    case hostSharePlayMatch(sessionID: UUID)
}
