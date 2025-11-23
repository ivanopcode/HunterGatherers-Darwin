import Foundation
import HunterGatherersCore

public struct BonusStatus: Equatable, Sendable {
    public let player: PlayerColor
    public let reason: String

    public init(player: PlayerColor, reason: String) {
        self.player = player
        self.reason = reason
    }
}
