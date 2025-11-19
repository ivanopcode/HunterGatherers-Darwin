import Foundation

public struct TileDefinition: Identifiable, Codable, Sendable {
    public typealias ID = String
    public typealias EdgeMap = [Direction: TerrainType]

    public let id: ID
    public let deck: TileDeck
    public let edges: EdgeMap
    public let connections: [TileConnection]
    public let hasLake: Bool
    public let assets: TileAssets
    public let special: SpecialLogic
    public let visualAnchors: VisualAnchors?

    public init(
        id: ID,
        deck: TileDeck,
        edges: EdgeMap,
        connections: [TileConnection],
        hasLake: Bool = false,
        assets: TileAssets,
        special: SpecialLogic = .none,
        visualAnchors: VisualAnchors? = nil
    ) {
        self.id = id
        self.deck = deck
        self.edges = edges
        self.connections = connections
        self.hasLake = hasLake
        self.assets = assets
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
        self.assets = try container.decode(TileAssets.self, forKey: .assets)
        self.special = try container.decodeIfPresent(SpecialLogic.self, forKey: .special) ?? .none
        self.visualAnchors = try container.decodeIfPresent(VisualAnchors.self, forKey: .visualAnchors)
    }
}

public struct TileConnection: Codable, Sendable {
    public let id: Int
    public let from: ConnectionEndpoint
    public let to: ConnectionEndpoint
    public let featureType: FeatureType

    public init(id: Int, from: ConnectionEndpoint, to: ConnectionEndpoint, featureType: FeatureType) {
        self.id = id
        self.from = from
        self.to = to
        self.featureType = featureType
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
        case id, deck, edges, connections, assets, special
        case hasLake = "has_lake"
        case visualAnchors = "visual_anchors"
    }
}

extension TileConnection {
    enum CodingKeys: String, CodingKey {
        case id, from, to
        case featureType = "type"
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
