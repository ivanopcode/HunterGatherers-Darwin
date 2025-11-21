import Foundation

public struct TopologySnapshot: Sendable {
    public let features: [FeatureID: Feature]
    public let tileFeatures: [Coordinate: [Int: FeatureID]]
}

public actor TopologyManager {
    private var nextFeatureID: Int = 1
    private var parents: [FeatureID: FeatureID] = [:]
    private var featureData: [FeatureID: FeatureAccumulator] = [:]
    private var tileIndexes: [Coordinate: TileFeatureIndex] = [:]

    public init() {}

    public func reset() {
        nextFeatureID = 1
        parents.removeAll()
        featureData.removeAll()
        tileIndexes.removeAll()
    }

    @discardableResult
    public func integrate(tile: BoardTile, board: BoardSnapshot) -> TopologySnapshot {
        let coordinate = tile.instance.coordinate
        precondition(tileIndexes[coordinate] == nil, "Tile already registered in topology")

        var index = TileFeatureIndex()
        let connectionLookup = tile.definition.connectionMap

        for connection in tile.definition.connections {
            let featureID = createFeature(for: connection, tile: tile)
            index.connectionToFeature[connection.id] = featureID
            for direction in connection.cardinalDirections {
                index.edgeToConnections[direction, default: []].append(connection.id)
            }
        }

        tileIndexes[coordinate] = index

        for direction in Direction.cardinals {
            let neighborCoordinate = coordinate.neighbor(in: direction)
            guard let neighborTile = board.tile(at: neighborCoordinate) else { continue }
            guard let neighborIndex = tileIndexes[neighborCoordinate] else { continue }

            let neighborConnectionLookup = neighborTile.definition.connectionMap
            let newConnections = index.edgeToConnections[direction] ?? []
            var consumedNeighborConnections: Set<Int> = []

            for newConnectionID in newConnections {
                guard let newFeatureID = index.connectionToFeature[newConnectionID],
                      let newConnection = connectionLookup[newConnectionID]
                else { continue }

                guard let neighborMatch = matchNeighborConnection(
                    ofType: newConnection.featureType,
                    from: neighborIndex.edgeToConnections[direction.opposite] ?? [],
                    consumed: &consumedNeighborConnections,
                    lookup: neighborConnectionLookup
                ),
                let neighborFeatureID = neighborIndex.connectionToFeature[neighborMatch]
                else { continue }

                join(feature: newFeatureID, with: neighborFeatureID)
            }
        }

        return snapshot()
    }

    @discardableResult
    public func occupy(feature featureID: FeatureID, with occupant: PieceOccupant) -> TopologySnapshot {
        let root = find(featureID)
        guard var data = featureData[root] else { return snapshot() }
        data.occupants.append(occupant)
        featureData[root] = data
        return snapshot()
    }

    @discardableResult
    public func clearOccupants(feature featureID: FeatureID) -> TopologySnapshot {
        let root = find(featureID)
        guard var data = featureData[root] else { return snapshot() }
        if data.occupants.isEmpty { return snapshot() }
        data.occupants.removeAll()
        featureData[root] = data
        return snapshot()
    }

    @discardableResult
    public func removeOccupant(feature featureID: FeatureID, at index: Int) -> TopologySnapshot {
        let root = find(featureID)
        guard var data = featureData[root], data.occupants.indices.contains(index) else { return snapshot() }
        data.occupants.remove(at: index)
        featureData[root] = data
        return snapshot()
    }

    public func snapshot() -> TopologySnapshot {
        var featureSnapshot: [FeatureID: Feature] = [:]
        for (id, accumulator) in featureData {
            featureSnapshot[id] = accumulator.asFeature()
        }

        var tileFeatureSnapshot: [Coordinate: [Int: FeatureID]] = [:]
        for (coordinate, index) in tileIndexes {
            var mapping: [Int: FeatureID] = [:]
            for (connectionID, featureID) in index.connectionToFeature {
                let root = find(featureID)
                mapping[connectionID] = root
            }
            tileFeatureSnapshot[coordinate] = mapping
        }

        return .init(features: featureSnapshot, tileFeatures: tileFeatureSnapshot)
    }

private func createFeature(for connection: TileConnection, tile: BoardTile) -> FeatureID {
        let identifier = FeatureID(nextFeatureID)
        nextFeatureID += 1

        let openConnectors = connection.cardinalDirections.count
        let assets = tile.definition.assets
        let fish = connection.featureType.isRiver ? assets.fish : 0
        let mushrooms = connection.featureType == .forest ? assets.mushrooms : 0
        let animals = connection.featureType == .grassland ? assets.animals : []
        let lakeCount = (tile.definition.hasLake && connection.featureType.isRiver) ? 1 : 0

        let accumulator = FeatureAccumulator(
            id: identifier,
            type: connection.featureType,
            memberTiles: [tile.instance.coordinate],
            openConnectors: openConnectors,
            fish: fish,
            mushrooms: mushrooms,
            animals: animals,
            hasMenhir: tile.definition.assets.menhir && connection.featureType == .forest,
            lakeCount: lakeCount
        )

        parents[identifier] = identifier
        featureData[identifier] = accumulator
        return identifier
    }

    private func matchNeighborConnection(
        ofType type: FeatureType,
        from neighborConnections: [Int],
        consumed: inout Set<Int>,
        lookup: [Int: TileConnection]
    ) -> Int? {
        for connectionID in neighborConnections where !consumed.contains(connectionID) {
            guard let connection = lookup[connectionID],
                  connection.featureType.isCompatible(with: type)
            else { continue }
            consumed.insert(connectionID)
            return connectionID
        }
        return nil
    }

    private func join(feature lhs: FeatureID, with rhs: FeatureID) {
        let leftRoot = find(lhs)
        let rightRoot = find(rhs)

        guard leftRoot != rightRoot else {
            consumeConnectors(for: leftRoot, count: 2)
            return
        }

        guard var leftData = featureData[leftRoot], let rightData = featureData[rightRoot] else {
            return
        }

        leftData.merge(with: rightData)
        parents[rightRoot] = leftRoot
        featureData[leftRoot] = leftData
        featureData.removeValue(forKey: rightRoot)
        consumeConnectors(for: leftRoot, count: 2)
    }

    private func consumeConnectors(for feature: FeatureID, count: Int) {
        guard var data = featureData[feature] else { return }
        data.openConnectors = max(0, data.openConnectors - count)
        featureData[feature] = data
    }

    private func find(_ id: FeatureID) -> FeatureID {
        guard let parent = parents[id] else { return id }
        if parent == id { return id }
        let root = find(parent)
        parents[id] = root
        return root
    }
}

private struct TileFeatureIndex: Sendable {
    var connectionToFeature: [Int: FeatureID] = [:]
    var edgeToConnections: [Direction: [Int]] = [:]
}

private struct FeatureAccumulator: Sendable {
    let id: FeatureID
    var type: FeatureType
    var memberTiles: Set<Coordinate>
    var openConnectors: Int
    var occupants: [PieceOccupant]
    var fish: Int
    var mushrooms: Int
    var animals: [AnimalType]
    var hasMenhir: Bool
    var lakeCount: Int

    init(
        id: FeatureID,
        type: FeatureType,
        memberTiles: [Coordinate],
        openConnectors: Int,
        occupants: [PieceOccupant] = [],
        fish: Int = 0,
        mushrooms: Int = 0,
        animals: [AnimalType] = [],
        hasMenhir: Bool = false,
        lakeCount: Int = 0
    ) {
        self.id = id
        self.type = type
        self.memberTiles = Set(memberTiles)
        self.openConnectors = openConnectors
        self.occupants = occupants
        self.fish = fish
        self.mushrooms = mushrooms
        self.animals = animals
        self.hasMenhir = hasMenhir
        self.lakeCount = lakeCount
    }

    mutating func merge(with other: FeatureAccumulator) {
        // Promote mixed rivers to system to keep huts working across lakes
        if type.isRiver && other.type.isRiver {
            type = .riverSystem
        } else {
            precondition(other.type == type, "Feature types must match")
        }
        memberTiles.formUnion(other.memberTiles)
        openConnectors += other.openConnectors
        occupants.append(contentsOf: other.occupants)
        fish += other.fish
        mushrooms += other.mushrooms
        animals.append(contentsOf: other.animals)
        hasMenhir = hasMenhir || other.hasMenhir
        lakeCount += other.lakeCount
    }

    func asFeature() -> Feature {
        Feature(
            id: id,
            type: type,
            memberTiles: Array(memberTiles),
            openConnectors: openConnectors,
            occupants: occupants,
            fish: fish,
            mushrooms: mushrooms,
            animals: animals,
            hasMenhir: hasMenhir,
            lakeCount: lakeCount
        )
    }
}

private extension TileDefinition {
    var connectionMap: [Int: TileConnection] {
        var result: [Int: TileConnection] = [:]
        for connection in connections {
            result[connection.id] = connection
        }
        return result
    }
}

private extension TileConnection {
    var cardinalDirections: [Direction] {
        var values: [Direction] = []
        if let fromDirection = from.direction {
            values.append(fromDirection)
        }
        if let toDirection = to.direction, !values.contains(toDirection) {
            values.append(toDirection)
        }
        return values
    }
}

private extension FeatureType {
    func isCompatible(with other: FeatureType) -> Bool {
        if self == other { return true }
        if isRiver && other.isRiver { return true }
        return false
    }
}
