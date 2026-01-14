import Foundation
import MultiplayerAPI

public struct CommandValidationError: Error, Sendable, Equatable {
    public let message: String

    public init(_ message: String) {
        self.message = message
    }
}

public protocol CommandValidating: Sendable {
    func validate(_ command: GameCommand, from proposer: PeerID) async throws
}

public struct AcceptAllCommandValidator: CommandValidating {
    public init() {}
    public func validate(_ command: GameCommand, from proposer: PeerID) async throws {}
}

