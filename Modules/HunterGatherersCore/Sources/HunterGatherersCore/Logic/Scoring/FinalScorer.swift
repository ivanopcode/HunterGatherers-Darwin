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

        for feature in topology.features.values {
            switch feature.type {
            case .riverSystem:
                if let outcome = scoreRiver(feature) {
                    outcomes.append(outcome)
                }
            case .grassland:
                if let outcome = scoreGrassland(feature) {
                    outcomes.append(outcome)
                }
            case .forest, .riverSegment:
                continue
            }
        }

        return outcomes
    }

    private func scoreRiver(_ feature: Feature) -> FinalScoreOutcome? {
        let huts = occupants(of: feature, matching: { occ in
            if case .hut = occ.piece { return true }
            return false
        })
        guard let majority = majorityPlayers(from: huts) else { return nil }
        let points = feature.fish + feature.lakeCount
        let assignments = majority.map { ScoreAssignment(player: $0, points: points) }
        return FinalScoreOutcome(
            featureID: feature.id,
            featureType: feature.type,
            assignments: assignments
        )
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
