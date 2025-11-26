import Foundation

public enum TerrainType: String, Codable, CaseIterable, Sendable {
    case grass = "GRASS"
    case forest = "FOREST"
    case river = "RIVER"
}

public enum FeatureType: String, Codable, CaseIterable, Sendable {
    case forest = "FOREST"
    case riverSegment = "RIVER_SEGMENT"
    case riverSystem = "RIVER_SYSTEM"
    case grassland = "GRASSLAND"
    case lake = "LAKE"
}

public extension FeatureType {
    var isRiver: Bool {
        switch self {
        case .riverSegment, .riverSystem:
            return true
        case .forest, .grassland, .lake:
            return false
        }
    }
    
    var isLake: Bool {
        self == .lake
    }
}

/// A 12-slot edge model: 3 slots per edge, ordered clockwise starting at North-Left.
public enum EdgeSlot: Int, Codable, CaseIterable, Sendable {
    case nLeft = 0, nCenter, nRight
    case eLeft, eCenter, eRight
    case sLeft, sCenter, sRight
    case wLeft, wCenter, wRight

    public var direction: Direction {
        switch self {
        case .nLeft, .nCenter, .nRight: return .north
        case .eLeft, .eCenter, .eRight: return .east
        case .sLeft, .sCenter, .sRight: return .south
        case .wLeft, .wCenter, .wRight: return .west
        }
    }

    public var opposing: EdgeSlot {
        switch self {
        case .nLeft: return .sRight
        case .nCenter: return .sCenter
        case .nRight: return .sLeft
        case .sLeft: return .nRight
        case .sCenter: return .nCenter
        case .sRight: return .nLeft
        case .eLeft: return .wRight
        case .eCenter: return .wCenter
        case .eRight: return .wLeft
        case .wLeft: return .eRight
        case .wCenter: return .eCenter
        case .wRight: return .eLeft
        }
    }

    public func rotated(by rotation: Rotation) -> EdgeSlot {
        let offset = rotation.rawValue * 3
        let newRaw = (self.rawValue + offset) % 12
        return EdgeSlot(rawValue: newRaw)!
    }

    public static func slots(for keyword: String) -> [EdgeSlot]? {
        switch keyword.uppercased() {
        case "N": return [.nLeft, .nCenter, .nRight]
        case "N_LEFT": return [.nLeft]
        case "N_RIVER", "N_CENTER": return [.nCenter]
        case "N_RIGHT": return [.nRight]
        case "E": return [.eLeft, .eCenter, .eRight]
        case "E_LEFT": return [.eLeft]
        case "E_RIVER", "E_CENTER": return [.eCenter]
        case "E_RIGHT": return [.eRight]
        case "S": return [.sLeft, .sCenter, .sRight]
        case "S_LEFT": return [.sLeft]
        case "S_RIVER", "S_CENTER": return [.sCenter]
        case "S_RIGHT": return [.sRight]
        case "W": return [.wLeft, .wCenter, .wRight]
        case "W_LEFT": return [.wLeft]
        case "W_RIVER", "W_CENTER": return [.wCenter]
        case "W_RIGHT": return [.wRight]
        case "CENTER": return []
        default: return nil
        }
    }
}

public extension FeatureType {
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        if let value = FeatureType(rawValue: raw) {
            self = value
        } else if raw.uppercased() == "GRASS" {
            self = .grassland
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unexpected feature type: \(raw)")
        }
    }
}

public enum AnimalType: String, Codable, CaseIterable, Sendable {
    case mammoth = "MAMMOTH"
    case aurochs = "AUROCHS"
    case deer = "DEER"
    case tiger = "TIGER"
}

public enum TileDeck: String, Codable, CaseIterable, Sendable {
    case start = "START"
    case regular = "REGULAR"
    case menhir = "MENHIR"
}

public enum SpecialAction: String, Codable, CaseIterable, Sendable {
    case none = "NONE"
    case logboat = "LOGBOAT"
    case huntingTrap = "HUNTING_TRAP"
    case shaman = "SHAMAN"
}

public enum PassiveModifier: String, Codable, CaseIterable, Sendable {
    case none = "NONE"
    case wildfire = "WILDFIRE"
    case pitTrap = "PIT_TRAP"
    case raft = "RAFT"
    case mushrooms = "MUSHROOMS"
}

public enum SpecialLogic: String, Codable, Sendable {
    case none = "NONE"
    case logboat = "LOGBOAT"
    case huntingTrap = "HUNTING_TRAP"
    case shaman = "SHAMAN"
    case wildfire = "WILDFIRE"
    case pitTrap = "PIT_TRAP"
    case raft = "RAFT"
    case mushrooms = "MUSHROOMS"

    public var isAction: Bool {
        switch self {
        case .logboat, .huntingTrap, .shaman:
            return true
        default:
            return false
        }
    }

    public var isModifier: Bool { !isAction || self == .mushrooms }
}
