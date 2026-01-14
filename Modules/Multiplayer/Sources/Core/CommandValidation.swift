import Foundation
import MultiplayerAPI

/// Error thrown when a proposed command fails validation.
public struct CommandValidationError: Error, Sendable, Equatable {
    /// Human-readable validation failure reason.
    public let message: String

    /// Creates a validation error with a message.
    public init(_ message: String) {
        self.message = message
    }
}

/// Validates proposed commands before they are committed by the host.
///
/// This hook is used to enforce authority rules (e.g. "is it your turn?") without coupling the transport layer
/// to the game rules implementation.
public protocol CommandValidating: Sendable {
    /// Validates a proposed command originating from a transport peer.
    ///
    /// - Throws: `CommandValidationError` if the command should be rejected.
    func validate(_ command: GameCommand, from proposer: PeerID) async throws
}

/// Validator that accepts all commands.
///
/// This is useful for tests and for early development when authority validation lives elsewhere.
public struct AcceptAllCommandValidator: CommandValidating {
    /// Creates an accept-all validator.
    public init() {}
    /// Accepts all commands.
    public func validate(_ command: GameCommand, from proposer: PeerID) async throws {}
}
