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
            for direction in connection.connectionDirections {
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
                    newConnection: newConnection,
                    neighborConnectionIDs: neighborIndex.edgeToConnections[direction.opposite] ?? [],
                    consumed: &consumedNeighborConnections,
                    lookup: neighborConnectionLookup
                ),
                let neighborFeatureID = neighborIndex.connectionToFeature[neighborMatch],
                let neighborConnection = neighborConnectionLookup[neighborMatch]
                else { continue }

                join(features: newFeatureID, neighborFeatureID, connection: newConnection, neighborConnection: neighborConnection)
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

        let openConnectors = connection.slots.isEmpty ? connection.cardinalDirections.count : connection.slots.count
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
        newConnection: TileConnection,
        neighborConnectionIDs: [Int],
        consumed: inout Set<Int>,
        lookup: [Int: TileConnection]
    ) -> Int? {
        for connectionID in neighborConnectionIDs where !consumed.contains(connectionID) {
            guard let connection = lookup[connectionID],
                  connection.featureType.isCompatible(with: newConnection.featureType)
            else { continue }
            // Slot compatibility: if either is empty, defaults to cardinal behavior.
            if !newConnection.slots.isEmpty || !connection.slots.isEmpty {
                let slotsA = newConnection.slots.isEmpty ? newConnection.cardinalDirections.flatMap { $0.fullSlots } : newConnection.slots
                let slotsB = connection.slots.isEmpty ? connection.cardinalDirections.flatMap { $0.fullSlots } : connection.slots
                var compatible = false
                for slot in slotsA {
                    if slotsB.contains(slot.opposing) {
                        compatible = true
                        break
                    }
                }
                guard compatible else { continue }
            }
            consumed.insert(connectionID)
            return connectionID
        }
        return nil
    }

    private func join(features lhs: FeatureID, _ rhs: FeatureID, connection: TileConnection, neighborConnection: TileConnection) {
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
        let slotCount = mergeConnectorCount(connection: connection, neighbor: neighborConnection)
        consumeConnectors(for: leftRoot, count: slotCount)
    }

    private func consumeConnectors(for feature: FeatureID, count: Int) {
        guard var data = featureData[feature] else { return }
        data.openConnectors = max(0, data.openConnectors - count)
        featureData[feature] = data
    }

    private func mergeConnectorCount(connection: TileConnection, neighbor: TileConnection) -> Int {
        let slotsA = connection.slots.isEmpty ? connection.cardinalDirections.flatMap { $0.fullSlots } : connection.slots
        let slotsB = neighbor.slots.isEmpty ? neighbor.cardinalDirections.flatMap { $0.fullSlots } : neighbor.slots
        var merged = 0
        for slot in slotsA {
            if slotsB.contains(slot.opposing) {
                merged += 1
            }
        }
        return max(2, merged) // fallback to 2 for legacy behavior, but use real slot matches when present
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

    /// Preferred directions derived from slots when present, otherwise legacy cardinal endpoints.
    var connectionDirections: [Direction] {
        if !slots.isEmpty {
            return Array(Set(slots.map(\.direction)))
        }
        return cardinalDirections
    }
}

private extension FeatureType {
    func isCompatible(with other: FeatureType) -> Bool {
        if self == other { return true }
        if isRiver && other.isRiver { return true }
        return false
    }
}

private extension Direction {
    var fullSlots: [EdgeSlot] {
        switch self {
        case .north: return [.nLeft, .nCenter, .nRight]
        case .east: return [.eLeft, .eCenter, .eRight]
        case .south: return [.sLeft, .sCenter, .sRight]
        case .west: return [.wLeft, .wCenter, .wRight]
        case .center: return []
        }
    }
}
