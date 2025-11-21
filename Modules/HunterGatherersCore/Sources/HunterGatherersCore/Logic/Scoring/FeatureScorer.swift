import Foundation

public struct FeatureScorer {
    public init() {}

    public func score(feature: Feature) -> FeatureScoreOutcome? {
        guard feature.openConnectors == 0 else { return nil }
        guard let basePoints = points(for: feature) else { return nil }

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

    private func points(for feature: Feature) -> Int? {
        switch feature.type {
        case .forest:
            return (feature.memberTiles.count * 2) + (feature.mushrooms * 3)
        case .riverSegment, .riverSystem:
            return feature.memberTiles.count + feature.fish
        case .grassland:
            return nil
        }
    }

    private func majorityPlayers(in feature: Feature) -> [PlayerColor] {
        var counts: [PlayerColor: Int] = [:]
        for occupant in feature.occupants {
            guard case let .tribeMember(pose) = occupant.piece else { continue }
            switch feature.type {
            case .forest, .riverSegment, .riverSystem:
                guard pose == .standing else { continue }
            case .grassland:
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
        case .grassland:
            return false
        }
    }
}
