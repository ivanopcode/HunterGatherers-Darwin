import Foundation

/// Declares behavioral limits and guarantees of a `MultiplayerTransport`.
///
/// The multiplayer engine uses these flags to adapt behavior without coupling to transport-specific details.
public struct TransportCapabilities: Sendable, Equatable {
    /// Whether the transport provides ordered, reliable delivery for all messages.
    ///
    /// Multiplayer assumes this for authoritative messages (manifest, committed commands, sync payloads).
    public let isOrderedReliable: Bool
    /// Whether the transport can send a message to a strict subset of peers.
    ///
    /// If `false`, the engine must broadcast and rely on higher-level filtering.
    public let supportsTargetedSend: Bool
    /// Optional maximum payload size for a single message.
    ///
    /// SharePlay payload limits are not publicly documented; transports may leave this as `nil`.
    public let maxPayloadBytes: Int?

    /// Creates capability flags for a transport.
    public init(isOrderedReliable: Bool, supportsTargetedSend: Bool, maxPayloadBytes: Int? = nil) {
        self.isOrderedReliable = isOrderedReliable
        self.supportsTargetedSend = supportsTargetedSend
        self.maxPayloadBytes = maxPayloadBytes
    }
}
