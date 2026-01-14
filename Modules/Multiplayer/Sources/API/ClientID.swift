import Foundation

/// A stable, app-level identifier for a user/device.
///
/// `ClientID` is transport-agnostic and is used for:
/// - assigning and reclaiming player seats (`PlayerColor`) across reconnects
/// - correlating lobby identity (name/color/ready) across transports
///
/// A `ClientID` should be persisted by the application (e.g. Keychain on Apple platforms).
public struct ClientID: Hashable, Codable, Sendable, ExpressibleByStringLiteral, CustomStringConvertible {
    /// The raw string representation of the ID (typically a UUID string).
    public let rawValue: String

    /// Creates a client identifier from a raw string.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// Creates a client identifier from a string literal.
    public init(stringLiteral value: String) {
        self.rawValue = value
    }

    /// Debug-friendly string representation.
    public var description: String { rawValue }
}
