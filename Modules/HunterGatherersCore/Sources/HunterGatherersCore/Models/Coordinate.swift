import Foundation

public struct Coordinate: Hashable, Codable, Sendable {
    public let x: Int
    public let y: Int

    public init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }

    public func neighbor(in direction: Direction) -> Coordinate {
        switch direction {
        case .north: return .init(x: x, y: y + 1)
        case .east: return .init(x: x + 1, y: y)
        case .south: return .init(x: x, y: y - 1)
        case .west: return .init(x: x - 1, y: y)
        case .center: return self
        }
    }
}
