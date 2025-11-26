import Foundation

public struct FeatureScorer {
    public init() {}

    public func score(feature: Feature, topology: TopologySnapshot) -> FeatureScoreOutcome? {
        guard feature.openConnectors == 0 else { return nil }
        guard let basePoints = points(for: feature, topology: topology) else { return nil }

        let majority = majorityPlayers(in: feature)
        guard !majority.isEmpty else { return nil }

        let assignments = majority.map { ScoreAssignment(player: $0, points: basePoints) }

        return FeatureScoreOutcome(
            featureID: feature.id,
            featureType: feature.type,
            totalPoints: basePoints,
            winners: majority,
            assignments: assignments,
            shouldReturnMeeples: shouldReturnMeeples(for: feature.type)
        )
    }

    private func points(for feature: Feature, topology: TopologySnapshot) -> Int? {
        switch feature.type {
        case .forest:
            return (feature.memberTiles.count * 2) + (feature.mushrooms * 3)
        case .riverSegment, .riverSystem:
            return feature.memberTiles.count + feature.fish + lakeFish(for: feature, topology: topology)
        case .grassland, .lake:
            return nil
        }
    }

    private func lakeFish(for feature: Feature, topology: TopologySnapshot) -> Int {
        guard feature.type.isRiver else { return 0 }
        return feature.terminatingLakes.reduce(into: 0) { total, lakeID in
            if let lake = topology.features[lakeID], lake.type.isLake {
                total += lake.fish
            }
        }
    }

    private func majorityPlayers(in feature: Feature) -> [PlayerColor] {
        var counts: [PlayerColor: Int] = [:]
        for occupant in feature.occupants {
            guard case let .tribeMember(pose) = occupant.piece else { continue }
            switch feature.type {
            case .forest, .riverSegment, .riverSystem:
                guard pose == .standing else { continue }
            case .grassland, .lake:
                guard pose == .lying else { continue }
            }
            counts[occupant.player, default: 0] += 1
        }
        guard let maxCount = counts.values.max(), maxCount > 0 else { return [] }
        return counts.filter { $0.value == maxCount }.map { $0.key }.sorted { $0.rawValue < $1.rawValue }
    }

    private func shouldReturnMeeples(for type: FeatureType) -> Bool {
        switch type {
        case .forest, .riverSegment, .riverSystem:
            return true
        case .grassland, .lake:
            return false
        }
    }
}
