import Foundation

public struct MenhirActionResolver {
    public init() {}

    public func resolveLogboat(lakeCount: Int) -> MenhirScoreResult {
        MenhirScoreResult(points: max(0, lakeCount) * 2)
    }

    public func resolveHuntingTrap(animals: [AnimalType]) -> HuntingTrapResult {
        var bucket: [AnimalType: Int] = [:]
        animals.forEach { bucket[$0, default: 0] += 1 }
        let total = bucket.reduce(into: 0) { result, entry in
            result += points(for: entry.key) * entry.value
        }
        return HuntingTrapResult(points: max(0, total), scavengedAnimals: bucket)
    }

    public func resolveShamanTargets(on feature: Feature) -> ShamanResult {
        let meeples = feature.occupants.filter { occupant in
            switch occupant.piece {
            case .tribeMember:
                return true
            case .hut:
                return false
            }
        }
        return ShamanResult(returnableMeeples: meeples)
    }

    private func points(for animal: AnimalType) -> Int {
        switch animal {
        case .mammoth:
            return 3
        case .aurochs:
            return 2
        case .deer:
            return 1
        case .tiger:
            return 0
        }
    }
}
