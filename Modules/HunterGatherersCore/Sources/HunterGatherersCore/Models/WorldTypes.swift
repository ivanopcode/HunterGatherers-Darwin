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
}

public extension FeatureType {
    var isRiver: Bool {
        switch self {
        case .riverSegment, .riverSystem:
            return true
        case .forest, .grassland:
            return false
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
