import Foundation

/// A transport-scoped peer identifier.
///
/// `PeerID` is **ephemeral** and must not be used for seat ownership because it may change on reconnect.
/// The multiplayer layer maps `PeerID` to the stable `ClientID` via handshake messages (`hello`/`pong`).
public struct PeerID: Hashable, Codable, Sendable, ExpressibleByStringLiteral, CustomStringConvertible {
    /// The raw string representation of the peer (transport-defined).
    public let rawValue: String

    /// Creates a peer identifier from a raw string.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// Creates a peer identifier from a string literal.
    public init(stringLiteral value: String) {
        self.rawValue = value
    }

    /// Debug-friendly string representation.
    public var description: String { rawValue }
}
