import Foundation

public struct TileDefinition: Identifiable, Codable, Sendable {
    public typealias ID = String
    public typealias EdgeMap = [Direction: TerrainType]

    public let id: ID
    public let deck: TileDeck
    public let edges: EdgeMap
    public let connections: [TileConnection]
    public let hasLake: Bool
    public let special: SpecialLogic
    public let visualAnchors: VisualAnchors?

    public init(
        id: ID,
        deck: TileDeck,
        edges: EdgeMap,
        connections: [TileConnection],
        hasLake: Bool = false,
        special: SpecialLogic = .none,
        visualAnchors: VisualAnchors? = nil
    ) {
        self.id = id
        self.deck = deck
        self.edges = edges
        self.connections = connections
        self.hasLake = hasLake
        self.special = special
        self.visualAnchors = visualAnchors
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(ID.self, forKey: .id)
        self.deck = try container.decode(TileDeck.self, forKey: .deck)
        let rawEdges = try container.decode([String: TerrainType].self, forKey: .edges)
        var mappedEdges: EdgeMap = [:]
        for (key, terrain) in rawEdges {
            guard let direction = Direction(rawValue: key) else {
                continue
            }
            mappedEdges[direction] = terrain
        }
        self.edges = mappedEdges
        self.connections = try container.decode([TileConnection].self, forKey: .connections)
        self.hasLake = try container.decodeIfPresent(Bool.self, forKey: .hasLake) ?? false
        self.special = try container.decodeIfPresent(SpecialLogic.self, forKey: .special) ?? .none
        self.visualAnchors = try container.decodeIfPresent(VisualAnchors.self, forKey: .visualAnchors)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(deck, forKey: .deck)

        let encodedEdges = Dictionary(uniqueKeysWithValues: edges.map { ($0.key.rawValue, $0.value) })
        try container.encode(encodedEdges, forKey: .edges)

        try container.encode(connections, forKey: .connections)
        if hasLake {
            try container.encode(true, forKey: .hasLake)
        }
        if special != .none {
            try container.encode(special, forKey: .special)
        }
        try container.encodeIfPresent(visualAnchors, forKey: .visualAnchors)
    }
}

extension TileDefinition: CustomDebugStringConvertible {
    public var debugDescription: String {
        let specials = special == .none ? "" : " special:\(special)"
        let lake = hasLake ? " lake" : ""
        return "TileDefinition(id:\(id) deck:\(deck)\(lake)\(specials))"
    }
}

public struct TileConnection: Codable, Sendable {
    public let id: Int
    public let from: ConnectionEndpoint
    public let to: ConnectionEndpoint
    public let featureType: FeatureType
    public let slots: [EdgeSlot]
    public let assets: TileAssets

    public init(
        id: Int,
        from: ConnectionEndpoint,
        to: ConnectionEndpoint,
        featureType: FeatureType,
        slots: [EdgeSlot] = [],
        assets: TileAssets = .empty
    ) {
        self.id = id
        self.from = from
        self.to = to
        self.featureType = featureType
        self.slots = slots
        self.assets = assets
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(Int.self, forKey: .id)
        self.from = try container.decodeIfPresent(ConnectionEndpoint.self, forKey: .from) ?? .center
        self.to = try container.decodeIfPresent(ConnectionEndpoint.self, forKey: .to) ?? self.from
        self.featureType = try container.decode(FeatureType.self, forKey: .featureType)
        self.assets = try container.decodeIfPresent(TileAssets.self, forKey: .assets) ?? .empty

        if let connects = try container.decodeIfPresent([String].self, forKey: .connects) {
            let mapped = connects.compactMap { EdgeSlot.slots(for: $0) }.flatMap { $0 }
            if mapped.isEmpty, featureType == .lake, connects.contains(where: { $0.uppercased() == "CENTER" }) {
                self.slots = []
                return
            }
            guard !mapped.isEmpty else {
                throw DecodingError.dataCorruptedError(
                    forKey: .connects,
                    in: container,
                    debugDescription: "TileConnection \(id) has empty or invalid connects array"
                )
            }
            self.slots = mapped
        } else {
            // Fallback: legacy from/to mapping with appropriate slot strategy
            self.slots = TileConnection.legacySlots(
                from: from,
                to: to,
                featureType: featureType
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(from, forKey: .from)
        try container.encode(to, forKey: .to)
        try container.encode(featureType, forKey: .featureType)
        try container.encode(assets, forKey: .assets)

        if !slots.isEmpty {
            let keywords = slots.map { slot -> String in
                switch slot {
                case .nLeft: return "N_LEFT"
                case .nCenter: return "N_RIVER"
                case .nRight: return "N_RIGHT"
                case .eLeft: return "E_LEFT"
                case .eCenter: return "E_RIVER"
                case .eRight: return "E_RIGHT"
                case .sLeft: return "S_LEFT"
                case .sCenter: return "S_RIVER"
                case .sRight: return "S_RIGHT"
                case .wLeft: return "W_LEFT"
                case .wCenter: return "W_RIVER"
                case .wRight: return "W_RIGHT"
                }
            }
            try container.encode(keywords, forKey: .connects)
        }
    }
}

extension TileConnection {
    /// Derive slots from legacy `from`/`to` endpoints.
    /// For Rivers, uses center slot (thin).
    /// For Forests/Grasslands, uses full edge slots (fat) to ensure connectivity with segmented edges.
    fileprivate static func legacySlots(
        from: ConnectionEndpoint,
        to: ConnectionEndpoint,
        featureType: FeatureType
    ) -> [EdgeSlot] {
        var ordered: [EdgeSlot] = []
        for endpoint in [from, to] {
            for slot in endpoint.slots(for: featureType) where !ordered.contains(slot) {
                ordered.append(slot)
            }
        }
        return ordered
    }
}

public enum ConnectionEndpoint: String, Codable, Sendable {
    case north = "N"
    case east = "E"
    case south = "S"
    case west = "W"
    case center = "CENTER"

    public var direction: Direction? {
        switch self {
        case .north: return .north
        case .east: return .east
        case .south: return .south
        case .west: return .west
        case .center: return nil
        }
    }

    var asFullEdgeSlots: [EdgeSlot] {
        switch self {
        case .north: return [.nLeft, .nCenter, .nRight]
        case .east: return [.eLeft, .eCenter, .eRight]
        case .south: return [.sLeft, .sCenter, .sRight]
        case .west: return [.wLeft, .wCenter, .wRight]
        case .center: return []
        }
    }
}

private extension ConnectionEndpoint {
    func slots(for featureType: FeatureType) -> [EdgeSlot] {
        guard let direction else { return [] }
        switch featureType {
        case .riverSegment, .riverSystem:
            if let slot = direction.centerSlot { return [slot] }
            return []
        case .forest, .grassland:
            return direction.fullSlots
        case .lake:
            return []
        }
    }
}

public struct TileAssets: Codable, Sendable {
    public let fish: Int
    public let animals: [AnimalType]
    public let mushrooms: Int
    public let menhir: Bool

    public init(fish: Int, animals: [AnimalType], mushrooms: Int, menhir: Bool) {
        self.fish = fish
        self.animals = animals
        self.mushrooms = mushrooms
        self.menhir = menhir
    }

    public static var empty: TileAssets {
        TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
    }
}

public struct VisualAnchors: Codable, Sendable {
    public let features: [VisualAnchor]

    public init(features: [VisualAnchor]) {
        self.features = features
    }
}

public struct VisualAnchor: Codable, Sendable {
    public let connectionID: Int
    public let type: String
    public let x: Double
    public let y: Double

    public init(connectionID: Int, type: String, x: Double, y: Double) {
        self.connectionID = connectionID
        self.type = type
        self.x = x
        self.y = y
    }
}

extension TileDefinition {
    enum CodingKeys: String, CodingKey {
        case id, deck, edges, connections, special
        case hasLake = "has_lake"
        case visualAnchors = "visual_anchors"
    }
}

extension TileConnection {
    enum CodingKeys: String, CodingKey {
        case id, from, to, assets
        case featureType = "type"
        case connects
    }
}

extension VisualAnchor {
    enum CodingKeys: String, CodingKey {
        case connectionID = "connection_id"
        case type
        case x
        case y
    }
}
