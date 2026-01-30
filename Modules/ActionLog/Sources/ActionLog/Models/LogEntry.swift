import Foundation
import SwiftUI

public struct LogEntry: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let timestamp: Date
    public let category: LogCategory
    public let message: String
    public let detail: String?
    public let relatedPlayer: String?
    public let accentColor: Color
    
    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        category: LogCategory,
        message: String,
        detail: String? = nil,
        relatedPlayer: String? = nil,
        accentColor: Color = .gray
    ) {
        self.id = id
        self.timestamp = timestamp
        self.category = category
        self.message = message
        self.detail = detail
        self.relatedPlayer = relatedPlayer
        self.accentColor = accentColor
    }
    
    public enum LogCategory: String, Sendable {
        case placement
        case meeple
        case scoring
        case system
        
        public var iconName: String {
            switch self {
            case .placement: return "square.grid.2x2"
            case .meeple: return "person.fill"
            case .scoring: return "star.circle.fill"
            case .system: return "gearshape"
            }
        }
    }
}
