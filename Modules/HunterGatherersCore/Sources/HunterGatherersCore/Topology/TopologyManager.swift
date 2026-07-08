import Foundation

public struct TopologySnapshot: Sendable {
    public let features: [FeatureID: Feature]
    public let tileFeatures: [Coordinate: [Int: FeatureID]]
}

extension TopologySnapshot: CustomDebugStringConvertible {
    public var debugDescription: String {
        let total = features.count
        let closed = features.values.filter { $0.openConnectors == 0 }.count
        let rivers = features.values.filter { $0.type.isRiver }.count
        let forests = features.values.filter { $0.type == .forest }.count
        let grasslands = features.values.filter { $0.type == .grassland }.count

        let sample = features.values
            .sorted { $0.id.rawValue < $1.id.rawValue }
            .prefix(4)
            .map { feature in
                let members = feature.memberTiles.count
                return "#\(feature.id.rawValue):\(feature.type) tiles:\(members) open:\(feature.openConnectors)"
            }
            .joined(separator: " | ")

        return "TopologySnapshot(features: \(total) [closed:\(closed) rivers:\(rivers) forests:\(forests) grass:\(grasslands)]\(sample.isEmpty ? "" : " { \(sample) }"))"
    }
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

        let rotation = tile.instance.rotation
        var index = TileFeatureIndex()
        let connectionLookup = tile.definition.connectionMap
        var resolvedSlots: [Int: [EdgeSlot]] = [:]
        var resolvedDirections: [Int: [Direction]] = [:]
        var mergeHistory: [FeatureID: Set<FeatureID>] = [:]
        let lakeFeatureID: FeatureID?
        if tile.definition.hasLake {
            let fish = tile.definition.connections
                .filter { $0.featureType.isRiver || $0.featureType.isLake }
                .reduce(0) { $0 + $1.assets.fish }
            lakeFeatureID = createLakeFeature(for: tile, fish: fish)
        } else {
            lakeFeatureID = nil
        }

        for connection in tile.definition.connections {
            let slots = resolveSlots(for: connection, rotation: rotation)
            resolvedSlots[connection.id] = slots
            let dirs = slots.isEmpty
                ? connection.cardinalDirections.map { $0.rotated(by: rotation) }
                : Array(Set(slots.map(\.direction)))
            resolvedDirections[connection.id] = dirs
        }

        for connection in tile.definition.connections {
            let slots = resolvedSlots[connection.id] ?? []
            let dirs = resolvedDirections[connection.id] ?? connection.cardinalDirections.map { $0.rotated(by: rotation) }
            let featureID: FeatureID
            if connection.featureType.isLake, let synthesizedLake = lakeFeatureID {
                // The synthesized lake feature already represents this tile's lake (and holds
                // its fish). Map the explicit LAKE connection to it instead of creating a
                // second, duplicate lake feature (which double-counted fish in aggregates and
                // left the synthesized lake unreachable through `tileFeatures`).
                featureID = synthesizedLake
            } else {
                featureID = createFeature(
                    for: connection,
                    slots: slots,
                    tile: tile,
                    terminatingLake: connection.featureType.isRiver ? lakeFeatureID : nil
                )
            }
            index.connectionToFeature[connection.id] = featureID
            for direction in dirs {
                index.edgeToConnections[direction, default: []].append(connection.id)
            }
        }

        tileIndexes[coordinate] = index

        if tile.definition.hasLake {
            let riverFeatures = index.connectionToFeature.compactMap { (connectionID, featureID) -> FeatureID? in
                guard let connection = connectionLookup[connectionID], connection.featureType.isRiver else { return nil }
                return featureID
            }
            if let first = riverFeatures.first, riverFeatures.count > 1 {
                unifySystemIDs(primary: first, others: Array(riverFeatures.dropFirst()))
            }
        }

        for direction in Direction.cardinals {
            let neighborCoordinate = coordinate.neighbor(in: direction)
            guard let neighborTile = board.tile(at: neighborCoordinate) else { continue }
            guard let neighborIndex = tileIndexes[neighborCoordinate] else { continue }

            let neighborConnectionLookup = neighborTile.definition.connectionMap
            let neighborRotation = neighborTile.instance.rotation
            let newConnections = index.edgeToConnections[direction] ?? []

            for newConnectionID in newConnections {
                guard let newFeatureID = index.connectionToFeature[newConnectionID],
                      let newConnection = connectionLookup[newConnectionID]
                else { continue }

                let slotsA = resolvedSlots[newConnectionID] ?? []
                // A single connection can touch several distinct neighbor connections on the
                // shared edge (e.g. a grassland wrapping around a river spring owns both
                // flanking slots), so every physically-contacting pair must be joined.
                let matches = matchNeighborConnections(
                    newConnection: newConnection,
                    slotsA: slotsA,
                    edgeDirection: direction,
                    neighborRotation: neighborRotation,
                    neighborConnectionIDs: neighborIndex.edgeToConnections[direction.opposite] ?? [],
                    lookup: neighborConnectionLookup
                )

                for match in matches {
                    guard let neighborFeatureID = neighborIndex.connectionToFeature[match.connectionID],
                          let neighborConnection = neighborConnectionLookup[match.connectionID]
                    else { continue }

                    join(
                        features: newFeatureID,
                        neighborFeatureID,
                        connection: newConnection,
                        slotsA: match.slotsA,
                        neighborConnection: neighborConnection,
                        slotsB: match.slotsB,
                        direction: direction,
                        mergeHistory: &mergeHistory
                    )
                }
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

    /// Removes only `Piece.tribeMember` occupants from the feature, leaving huts in place.
    ///
    /// In *Hunters & Gatherers*, huts persist on a river system for final scoring and should not be returned
    /// when a closed river segment is scored during play.
    @discardableResult
    public func clearTribeMembers(feature featureID: FeatureID) -> TopologySnapshot {
        let root = find(featureID)
        guard var data = featureData[root] else { return snapshot() }
        let originalCount = data.occupants.count
        guard originalCount > 0 else { return snapshot() }
        data.occupants.removeAll { occupant in
            if case .tribeMember = occupant.piece { return true }
            return false
        }
        guard data.occupants.count != originalCount else { return snapshot() }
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

    /// Removes the first occupant of the feature matching player and piece.
    ///
    /// Occupant indices captured in UI options can go stale (topology rebuilds reorder
    /// occupants), so identity-based removal is the safe path for the shaman action.
    /// Returns whether an occupant was actually removed so callers can gate side effects
    /// (e.g. inventory refunds) on real removal.
    public func removeFirstOccupant(
        feature featureID: FeatureID,
        player: PlayerColor,
        piece: Piece
    ) -> (snapshot: TopologySnapshot, removed: PieceOccupant?) {
        let root = find(featureID)
        guard var data = featureData[root],
              let index = data.occupants.firstIndex(where: { $0.player == player && $0.piece == piece })
        else { return (snapshot(), nil) }
        let removed = data.occupants.remove(at: index)
        featureData[root] = data
        return (snapshot(), removed)
    }

    /// Removes up to the given per-type counts of animals from the feature.
    ///
    /// Used when a hunting trap scavenges animals: the physical game removes the chips
    /// from the board so end-game grassland scoring cannot count them again.
    @discardableResult
    public func removeAnimals(_ counts: [AnimalType: Int], from featureID: FeatureID) -> TopologySnapshot {
        guard !counts.isEmpty else { return snapshot() }
        let root = find(featureID)
        guard var data = featureData[root] else { return snapshot() }
        var remaining = counts
        // Prune per-coordinate first (deterministic order so peers agree on zone attribution
        // in the rare hunting-trap + pit-trap grassland), then rebuild the aggregate from it.
        let orderedCoordinates = data.animalsByCoordinate.keys.sorted { ($0.y, $0.x) < ($1.y, $1.x) }
        for coordinate in orderedCoordinates {
            guard let animals = data.animalsByCoordinate[coordinate] else { continue }
            var kept: [AnimalType] = []
            for animal in animals {
                if let left = remaining[animal], left > 0 {
                    remaining[animal] = left - 1
                } else {
                    kept.append(animal)
                }
            }
            if kept.isEmpty {
                data.animalsByCoordinate.removeValue(forKey: coordinate)
            } else {
                data.animalsByCoordinate[coordinate] = kept
            }
        }
        data.animals = orderedCoordinates.compactMap { data.animalsByCoordinate[$0] }.flatMap { $0 }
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

    private func createFeature(
        for connection: TileConnection,
        slots: [EdgeSlot],
        tile: BoardTile,
        terminatingLake: FeatureID? = nil
    ) -> FeatureID {
        let identifier = allocateFeatureID()

        let openConnectors = slots.isEmpty
            ? connection.cardinalDirections.count
            : slots.count
        let assets = connection.assets
        let fish: Int
        if connection.featureType.isLake {
            fish = assets.fish
        } else if connection.featureType.isRiver && tile.definition.hasLake {
            // Fish from lake tiles belong to the lake, not the river arm.
            fish = 0
        } else if connection.featureType.isRiver {
            fish = assets.fish
        } else {
            fish = 0
        }
        let mushrooms = connection.featureType == .forest ? assets.mushrooms : 0
        let isGrassland = connection.featureType == .grassland
        let coordinate = tile.instance.coordinate
        let animals = isGrassland ? assets.animals : []
        let lakeCount = (connection.featureType.isLake || (tile.definition.hasLake && connection.featureType.isRiver)) ? 1 : 0
        let systemID: UUID? = connection.featureType.isRiver ? UUID() : nil
        let isLake = connection.featureType.isLake
        let terminatingLakes: Set<FeatureID> = (connection.featureType.isRiver && terminatingLake != nil)
            ? Set([terminatingLake!])
            : Set()
        // WILDFIRE/PIT_TRAP are grassland end-game modifiers; attach them (and per-coordinate
        // animals for zone attribution) only to the tile's grassland feature.
        let hasWildfire = isGrassland && tile.definition.special == .wildfire
        let pitTrapCoordinates: Set<Coordinate> = (isGrassland && tile.definition.special == .pitTrap) ? [coordinate] : []
        let animalsByCoordinate: [Coordinate: [AnimalType]] = (isGrassland && !animals.isEmpty) ? [coordinate: animals] : [:]

        let accumulator = FeatureAccumulator(
            id: identifier,
            type: connection.featureType,
            memberTiles: [coordinate],
            openConnectors: openConnectors,
            fish: fish,
            mushrooms: mushrooms,
            animals: animals,
            hasMenhir: assets.menhir && connection.featureType == .forest,
            lakeCount: lakeCount,
            systemID: systemID,
            isLake: isLake,
            terminatingLakes: terminatingLakes,
            hasWildfire: hasWildfire,
            pitTrapCoordinates: pitTrapCoordinates,
            animalsByCoordinate: animalsByCoordinate
        )

        parents[identifier] = identifier
        featureData[identifier] = accumulator
        return identifier
    }

    private func createLakeFeature(for tile: BoardTile, fish: Int) -> FeatureID {
        let identifier = allocateFeatureID()
        let accumulator = FeatureAccumulator(
            id: identifier,
            type: .lake,
            memberTiles: [tile.instance.coordinate],
            openConnectors: 0,
            fish: fish,
            mushrooms: 0,
            animals: [],
            hasMenhir: false,
            lakeCount: 1,
            systemID: nil,
            isLake: true,
            terminatingLakes: []
        )
        parents[identifier] = identifier
        featureData[identifier] = accumulator
        return identifier
    }

    private func allocateFeatureID() -> FeatureID {
        let maxExisting = highestAllocatedFeatureID()
        if nextFeatureID <= maxExisting {
            debugLog("nextFeatureID (\(nextFeatureID)) was behind max allocated ID (\(maxExisting)); bumping generator.")
            nextFeatureID = maxExisting + 1
        }

        var candidate = FeatureID(nextFeatureID)
        while parents[candidate] != nil || featureData[candidate] != nil {
            debugLog("Feature ID collision on \(candidate.rawValue); advancing generator.")
            nextFeatureID += 1
            candidate = FeatureID(nextFeatureID)
        }

        nextFeatureID += 1
        return candidate
    }

    private func highestAllocatedFeatureID() -> Int {
        let parentMax = parents.keys.map(\.rawValue).max() ?? 0
        let dataMax = featureData.keys.map(\.rawValue).max() ?? 0
        let tileIndexMax = tileIndexes.values
            .flatMap { $0.connectionToFeature.values }
            .map(\.rawValue)
            .max() ?? 0
        return max(parentMax, dataMax, tileIndexMax)
    }

    private func matchNeighborConnections(
        newConnection: TileConnection,
        slotsA: [EdgeSlot],
        edgeDirection: Direction,
        neighborRotation: Rotation,
        neighborConnectionIDs: [Int],
        lookup: [Int: TileConnection]
    ) -> [(connectionID: Int, slotsA: [EdgeSlot], slotsB: [EdgeSlot])] {
        let slotsAOnEdge = slotsA.filter { $0.direction == edgeDirection }
        let activeSlotsA = slotsAOnEdge.isEmpty ? slotsA : slotsAOnEdge

        var matches: [(connectionID: Int, slotsA: [EdgeSlot], slotsB: [EdgeSlot])] = []
        for connectionID in neighborConnectionIDs {
            guard let connection = lookup[connectionID],
                  connection.featureType.isCompatible(with: newConnection.featureType)
            else { continue }
            let slotsB = resolveSlots(for: connection, rotation: neighborRotation)
            let slotsBOnEdge = slotsB.filter { $0.direction == edgeDirection.opposite }
            let activeSlotsB = slotsBOnEdge.isEmpty ? slotsB : slotsBOnEdge
            guard !activeSlotsA.isEmpty, !activeSlotsB.isEmpty else { continue }
            let compatible = activeSlotsA.contains { slot in activeSlotsB.contains(slot.opposing) }
            guard compatible else { continue }
            matches.append((connectionID, activeSlotsA, activeSlotsB))
        }
        return matches
    }

    private func join(
        features lhs: FeatureID,
        _ rhs: FeatureID,
        connection: TileConnection,
        slotsA: [EdgeSlot],
        neighborConnection: TileConnection,
        slotsB: [EdgeSlot],
        direction: Direction,
        mergeHistory: inout [FeatureID: Set<FeatureID>]
    ) {
        let leftRoot = find(lhs)
        let rightRoot = find(rhs)
        let alreadyMerged = mergeHistory[lhs]?.contains(leftRoot) ?? false

        guard leftRoot != rightRoot else {
            consolidateFeaturesSharingRoot(lhs: lhs, rhs: rhs, root: leftRoot)
            let matched = mergeConnectorCount(slotsA: slotsA, slotsB: slotsB, direction: direction)
            consumeConnectors(for: leftRoot, count: matched)
            if !alreadyMerged {
                debugLog("Unexpected identical roots for features \(lhs.rawValue) and \(rhs.rawValue); treated as already merged.")
            }
            mergeHistory[lhs, default: []].insert(leftRoot)
            return
        }

        guard var leftData = featureData[leftRoot], let rightData = featureData[rightRoot] else {
            return
        }

        leftData.merge(with: rightData)
        featureData[leftRoot] = leftData
        if leftData.type.isRiver && rightData.type.isRiver {
            mergeSystemIDs(primary: leftRoot, rhs: rightRoot)
            // Refresh after mergeSystemIDs may have updated stored data
            leftData = featureData[leftRoot] ?? leftData
        } else if leftData.systemID == nil {
            leftData.systemID = rightData.systemID
        }
        parents[rightRoot] = leftRoot
        featureData[leftRoot] = leftData
        featureData.removeValue(forKey: rightRoot)
        let slotCount = mergeConnectorCount(slotsA: slotsA, slotsB: slotsB, direction: direction)
        consumeConnectors(for: leftRoot, count: slotCount)
        mergeHistory[lhs, default: []].insert(leftRoot)
    }

    private func consumeConnectors(for feature: FeatureID, count: Int) {
        guard var data = featureData[feature] else { return }
        data.openConnectors = max(0, data.openConnectors - count)
        featureData[feature] = data
    }

    private func consolidateFeaturesSharingRoot(lhs: FeatureID, rhs: FeatureID, root: FeatureID) {
        var updated = featureData[root]
        var merged = false

        if lhs != root, let lhsData = featureData[lhs] {
            if var existing = updated {
                existing.merge(with: lhsData)
                updated = existing
            } else {
                updated = lhsData
            }
            featureData.removeValue(forKey: lhs)
            parents[lhs] = root
            merged = true
        }

        if rhs != root, let rhsData = featureData[rhs] {
            if var existing = updated {
                existing.merge(with: rhsData)
                updated = existing
            } else {
                updated = rhsData
            }
            featureData.removeValue(forKey: rhs)
            parents[rhs] = root
            merged = true
        }

        if merged, let mergedData = updated {
            featureData[root] = mergedData
            debugLog("Consolidated duplicate feature data into root \(root.rawValue).")
        }
    }

    private func unifySystemIDs(primary: FeatureID, others: [FeatureID]) {
        let primaryRoot = find(primary)
        guard var primaryData = featureData[primaryRoot] else { return }
        
        // Ensure primary has a system ID
        let system = primaryData.systemID ?? UUID()
        if primaryData.systemID == nil {
            primaryData.systemID = system
            featureData[primaryRoot] = primaryData
        }

        for id in others {
            let root = find(id)
            guard var data = featureData[root] else { continue }
            // Do NOT merge the features. Only sync the systemID.
            if data.systemID != system {
                data.systemID = system
                featureData[root] = data
            }
        }
    }

    /// Merge system IDs for river features when two systems connect.
    private func mergeSystemIDs(primary: FeatureID, rhs: FeatureID) {
        guard var primaryData = featureData[primary], let rhsData = featureData[rhs] else { return }
        let targetSystem = primaryData.systemID ?? rhsData.systemID ?? UUID()
        primaryData.systemID = targetSystem
        featureData[primary] = primaryData

        if let oldSystem = rhsData.systemID, oldSystem != targetSystem {
            // Reassign every feature that belonged to the old system ID.
            for (id, var data) in featureData where data.systemID == oldSystem {
                data.systemID = targetSystem
                featureData[id] = data
            }
        }

        if var rhsUpdated = featureData[rhs] {
            rhsUpdated.systemID = targetSystem
            featureData[rhs] = rhsUpdated
        }
    }

    private func mergeConnectorCount(slotsA: [EdgeSlot], slotsB: [EdgeSlot], direction: Direction) -> Int {
        var merged = 0
        for slot in slotsA where slot.direction == direction {
            if slotsB.contains(slot.opposing) { merged += 1 }
        }
        // Each matched slot represents one connector on each feature; consume both sides,
        // but do not over-consume when only a single slot matched.
        return merged * 2
    }

    private func resolveSlots(for connection: TileConnection, rotation: Rotation) -> [EdgeSlot] {
        let base = connection.slots.isEmpty
            ? connection.cardinalDirections.compactMap { $0.centerSlot }
            : connection.slots
        return base.map { $0.rotated(by: rotation) }
    }

    private func find(_ id: FeatureID) -> FeatureID {
        guard let parent = parents[id] else { return id }
        if parent == id { return id }
        let root = find(parent)
        parents[id] = root
        return root
    }

#if DEBUG
    func debugSetNextFeatureID(_ value: Int) {
        nextFeatureID = value
    }
#endif

    private func debugLog(_ message: String) {
#if DEBUG
        print("[TopologyManager] \(message)")
#endif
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
    var systemID: UUID?
    var isLake: Bool
    var terminatingLakes: Set<FeatureID>
    var hasWildfire: Bool
    var pitTrapCoordinates: Set<Coordinate>
    var animalsByCoordinate: [Coordinate: [AnimalType]]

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
        lakeCount: Int = 0,
        systemID: UUID? = nil,
        isLake: Bool = false,
        terminatingLakes: Set<FeatureID> = [],
        hasWildfire: Bool = false,
        pitTrapCoordinates: Set<Coordinate> = [],
        animalsByCoordinate: [Coordinate: [AnimalType]] = [:]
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
        self.systemID = systemID
        self.isLake = isLake
        self.terminatingLakes = terminatingLakes
        self.hasWildfire = hasWildfire
        self.pitTrapCoordinates = pitTrapCoordinates
        self.animalsByCoordinate = animalsByCoordinate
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
        if systemID == nil { systemID = other.systemID }
        terminatingLakes.formUnion(other.terminatingLakes)
        hasWildfire = hasWildfire || other.hasWildfire
        pitTrapCoordinates.formUnion(other.pitTrapCoordinates)
        for (coordinate, animals) in other.animalsByCoordinate {
            animalsByCoordinate[coordinate, default: []].append(contentsOf: animals)
        }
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
            lakeCount: lakeCount,
            systemID: systemID,
            isLake: isLake,
            terminatingLakes: Array(terminatingLakes).sorted { $0.rawValue < $1.rawValue },
            hasWildfire: hasWildfire,
            pitTrapCoordinates: Array(pitTrapCoordinates).sorted { ($0.y, $0.x) < ($1.y, $1.x) },
            animalsByCoordinate: animalsByCoordinate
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

public extension TileConnection {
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

public extension Direction {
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
