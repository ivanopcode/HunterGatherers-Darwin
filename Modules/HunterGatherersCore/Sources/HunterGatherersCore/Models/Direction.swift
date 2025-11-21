import Foundation

public enum Direction: String, CaseIterable, Codable, Sendable {
    case north = "N"
    case east = "E"
    case south = "S"
    case west = "W"
    case center = "CENTER"

    public static var cardinals: [Direction] {
        [.north, .east, .south, .west]
    }

    public var opposite: Direction {
        switch self {
        case .north: return .south
        case .east: return .west
        case .south: return .north
        case .west: return .east
        case .center: return .center
        }
    }

    /// The center edge slot that corresponds to the direction, if any.
    public var centerSlot: EdgeSlot? {
        switch self {
        case .north: return .nCenter
        case .east: return .eCenter
        case .south: return .sCenter
        case .west: return .wCenter
        case .center: return nil
        }
    }

    public func rotated(by rotation: Rotation) -> Direction {
        guard self != .center else { return .center }
        guard rotation.rawValue != 0 else { return self }
        let currentIndex = Direction.cardinals.firstIndex(of: self) ?? 0
        let newIndex = (currentIndex + rotation.rawValue) % Direction.cardinals.count
        return Direction.cardinals[newIndex]
    }
}

extension Direction: CodingKey {
    public init?(stringValue: String) {
        self.init(rawValue: stringValue)
    }

    public var stringValue: String { rawValue }

    public init?(intValue: Int) { return nil }
    public var intValue: Int? { nil }
}

public enum Rotation: Int, CaseIterable, Codable, Sendable {
    case degrees0 = 0
    case degrees90 = 1
    case degrees180 = 2
    case degrees270 = 3

    public var angle: Int { rawValue * 90 }
}
