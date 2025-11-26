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

        let counts = feature.animals.reduce(into: [AnimalType: Int]()) { partial, animal in
            partial[animal, default: 0] += 1
        }
        let tigers = counts[.tiger] ?? 0
        let deer = counts[.deer] ?? 0
        let remainingDeer = max(0, deer - tigers)

        let points = (counts[.mammoth] ?? 0) * 3
            + (counts[.aurochs] ?? 0) * 2
            + remainingDeer

        guard points > 0 else { return nil }
        let assignments = majority.map { ScoreAssignment(player: $0, points: points) }
        return FinalScoreOutcome(
            featureID: feature.id,
            featureType: feature.type,
            assignments: assignments
        )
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
