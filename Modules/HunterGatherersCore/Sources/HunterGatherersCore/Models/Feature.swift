import Foundation

public struct FeatureID: Hashable, Codable, Sendable {
    public let rawValue: Int
    public init(_ rawValue: Int) { self.rawValue = rawValue }
}

public struct Feature: Codable, Sendable {
    public let id: FeatureID
    public let type: FeatureType
    public var memberTiles: [Coordinate]
    public var openConnectors: Int
    public var occupants: [PieceOccupant]
    public var fish: Int
    public var mushrooms: Int
    public var animals: [AnimalType]
    public var hasMenhir: Bool
    public var lakeCount: Int
    public var systemID: UUID?
    public var isLake: Bool
    public var terminatingLakes: [FeatureID]
    /// True if any member tile carries the WILDFIRE modifier (neutralizes tigers at end-game).
    public var hasWildfire: Bool
    /// Coordinates of PIT_TRAP tiles in this grassland. Their tile + 8 neighbors form the
    /// double-scoring zone at end-game.
    public var pitTrapCoordinates: [Coordinate]
    /// Grassland animals grouped by the tile coordinate they sit on. Needed to attribute
    /// animals to pit-trap zones; the flat `animals` list is the aggregate of these.
    public var animalsByCoordinate: [Coordinate: [AnimalType]]

    public init(
        id: FeatureID,
        type: FeatureType,
        memberTiles: [Coordinate] = [],
        openConnectors: Int = 0,
        occupants: [PieceOccupant] = [],
        fish: Int = 0,
        mushrooms: Int = 0,
        animals: [AnimalType] = [],
        hasMenhir: Bool = false,
        lakeCount: Int = 0,
        systemID: UUID? = nil,
        isLake: Bool = false,
        terminatingLakes: [FeatureID] = [],
        hasWildfire: Bool = false,
        pitTrapCoordinates: [Coordinate] = [],
        animalsByCoordinate: [Coordinate: [AnimalType]] = [:]
    ) {
        self.id = id
        self.type = type
        self.memberTiles = memberTiles
        self.openConnectors = openConnectors
        self.occupants = occupants
        self.fish = fish
        self.mushrooms = mushrooms
        self.animals = animals
        self.hasMenhir = hasMenhir
        self.lakeCount = lakeCount
        self.systemID = systemID
        self.isLake = isLake
        self.terminatingLakes = terminatingLakes
        self.hasWildfire = hasWildfire
        self.pitTrapCoordinates = pitTrapCoordinates
        self.animalsByCoordinate = animalsByCoordinate
    }
}
