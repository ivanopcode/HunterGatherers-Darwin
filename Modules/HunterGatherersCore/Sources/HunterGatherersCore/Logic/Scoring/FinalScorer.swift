import Foundation

public struct FinalScoreOutcome: Sendable {
    public let featureID: FeatureID
    public let featureType: FeatureType
    public let assignments: [ScoreAssignment]
}

public struct FinalScorer: Sendable {
    public init() {}

    public func score(topology: TopologySnapshot) -> [FinalScoreOutcome] {
        var outcomes: [FinalScoreOutcome] = []

        outcomes.append(contentsOf: scoreRiverSystems(topology: topology))

        for feature in topology.features.values where feature.type == .grassland {
            if let outcome = scoreGrassland(feature) {
                outcomes.append(outcome)
            }
        }

        return outcomes
    }

    private func scoreRiverSystems(topology: TopologySnapshot) -> [FinalScoreOutcome] {
        // Group river segments by systemID; fallback to feature.id if nil.
        let riverFeatures = topology.features.values.filter { $0.type.isRiver }
        let systems = Dictionary(grouping: riverFeatures) { feature in
            feature.systemID ?? UUID(uuidString: feature.id.rawValue.description) ?? UUID()
        }

        var outcomes: [FinalScoreOutcome] = []

        for (_, segments) in systems {
            let huts = segments.flatMap { occupants(of: $0, matching: { occ in
                if case .hut = occ.piece { return true }
                return false
            }) }
            guard let majority = majorityPlayers(from: huts), !majority.isEmpty else { continue }
            let segmentFish = segments.reduce(0) { $0 + $1.fish }
            let lakeFish = lakeFish(for: segments, topology: topology)
            let points = segmentFish + lakeFish
            let assignments = majority.map { ScoreAssignment(player: $0, points: points) }
            if let first = segments.first {
                outcomes.append(FinalScoreOutcome(
                    featureID: first.id,
                    featureType: .riverSystem,
                    assignments: assignments
                ))
            }
        }

        return outcomes
    }

    private func lakeFish(for segments: [Feature], topology: TopologySnapshot) -> Int {
        let lakeIDs = segments.reduce(into: Set<FeatureID>()) { set, segment in
            set.formUnion(segment.terminatingLakes)
        }
        return lakeIDs.reduce(into: 0) { total, lakeID in
            if let lake = topology.features[lakeID], lake.type.isLake {
                total += lake.fish
            }
        }
    }

    private func scoreGrassland(_ feature: Feature) -> FinalScoreOutcome? {
        let hunters = occupants(of: feature, matching: { occ in
            if case let .tribeMember(pose) = occ.piece { return pose == .lying }
            return false
        })
        guard let majority = majorityPlayers(from: hunters) else { return nil }

        let points = grasslandPoints(for: feature)
        guard points > 0 else { return nil }
        let assignments = majority.map { ScoreAssignment(player: $0, points: points) }
        return FinalScoreOutcome(
            featureID: feature.id,
            featureType: feature.type,
            assignments: assignments
        )
    }

    /// Grassland points with the WILDFIRE and PIT_TRAP end-game modifiers (Docs/1 §4.2.B).
    func grasslandPoints(for feature: Feature) -> Int {
        // Partition animals into pit-trap Zone A (trap tile + 8 neighbors, scored 2x) and
        // Zone B (everything else, 1x). No pit trap → the whole grassland is Zone B.
        var zoneA: [AnimalType: Int] = [:]
        var zoneB: [AnimalType: Int] = [:]
        for (coordinate, animals) in feature.animalsByCoordinate {
            let inZoneA = feature.pitTrapCoordinates.contains { isWithinTrapZone(coordinate, trap: $0) }
            for animal in animals {
                if inZoneA { zoneA[animal, default: 0] += 1 } else { zoneB[animal, default: 0] += 1 }
            }
        }

        // WILDFIRE neutralizes every tiger in the grassland.
        let tigers = feature.hasWildfire ? 0 : (zoneA[.tiger, default: 0] + zoneB[.tiger, default: 0])

        // Tigers eat the lowest-value deer first: Zone B (1x), then Zone A (2x).
        let eatenB = min(tigers, zoneB[.deer, default: 0])
        let eatenA = min(tigers - eatenB, zoneA[.deer, default: 0])
        let remainingDeerB = zoneB[.deer, default: 0] - eatenB
        let remainingDeerA = zoneA[.deer, default: 0] - eatenA

        let pointsB = zoneB[.mammoth, default: 0] * 3 + zoneB[.aurochs, default: 0] * 2 + remainingDeerB
        let pointsA = (zoneA[.mammoth, default: 0] * 3 + zoneA[.aurochs, default: 0] * 2 + remainingDeerA) * 2
        return pointsB + pointsA
    }

    /// Zone A is the pit-trap tile plus its 8 orthogonal/diagonal neighbors (Chebyshev ≤ 1).
    private func isWithinTrapZone(_ coordinate: Coordinate, trap: Coordinate) -> Bool {
        abs(coordinate.x - trap.x) <= 1 && abs(coordinate.y - trap.y) <= 1
    }

    private func occupants(
        of feature: Feature,
        matching predicate: (PieceOccupant) -> Bool
    ) -> [PieceOccupant] {
        feature.occupants.filter(predicate)
    }

    private func majorityPlayers(from occupants: [PieceOccupant]) -> [PlayerColor]? {
        var counts: [PlayerColor: Int] = [:]
        for occupant in occupants {
            counts[occupant.player, default: 0] += 1
        }
        guard let maxCount = counts.values.max(), maxCount > 0 else { return nil }
        let winners = counts.filter { $0.value == maxCount }.map { $0.key }
        return winners
    }
}
