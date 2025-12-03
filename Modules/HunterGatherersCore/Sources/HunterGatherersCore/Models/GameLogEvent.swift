import Foundation

public struct GameLogEvent: Identifiable, Equatable, Sendable, Codable {
    public let id: UUID
    public let timestamp: Date
    public let category: GameLogCategory
    public let message: String
    public let detail: String?
    public let relatedPlayer: PlayerColor?
    
    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        category: GameLogCategory,
        message: String,
        detail: String? = nil,
        relatedPlayer: PlayerColor? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.category = category
        self.message = message
        self.detail = detail
        self.relatedPlayer = relatedPlayer
    }
}

public enum GameLogCategory: String, Sendable, Codable {
    case placement
    case meeple
    case scoring
    case system
}
