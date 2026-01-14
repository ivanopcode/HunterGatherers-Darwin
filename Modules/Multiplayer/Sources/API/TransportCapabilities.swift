import Foundation

public struct TransportCapabilities: Sendable, Equatable {
    public let isOrderedReliable: Bool
    public let supportsTargetedSend: Bool
    public let maxPayloadBytes: Int?

    public init(isOrderedReliable: Bool, supportsTargetedSend: Bool, maxPayloadBytes: Int? = nil) {
        self.isOrderedReliable = isOrderedReliable
        self.supportsTargetedSend = supportsTargetedSend
        self.maxPayloadBytes = maxPayloadBytes
    }
}

