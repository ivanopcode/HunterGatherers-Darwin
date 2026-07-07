import Foundation

public struct MenhirActionResolver {
    public init() {}

    public func resolveLogboat(lakeCount: Int) -> MenhirScoreResult {
        MenhirScoreResult(points: max(0, lakeCount) * 2)
    }

    public func resolveHuntingTrap(animals: [AnimalType]) -> HuntingTrapResult {
        var bucket: [AnimalType: Int] = [:]
        animals.forEach { bucket[$0, default: 0] += 1 }
        let tigers = bucket[.tiger] ?? 0
        let deer = bucket[.deer] ?? 0
        let remainingDeer = max(0, deer - tigers)

        let mammothPoints = (bucket[.mammoth] ?? 0) * points(for: .mammoth)
        let aurochsPoints = (bucket[.aurochs] ?? 0) * points(for: .aurochs)
        let deerPoints = remainingDeer * points(for: .deer)

        let total = mammothPoints + aurochsPoints + deerPoints
        return HuntingTrapResult(points: max(0, total), scavengedAnimals: bucket)
    }

    public func resolveHuntingTrap(
        center: Coordinate,
        board: BoardSnapshot,
        topology: TopologySnapshot,
        targetFeatureID: FeatureID
    ) -> HuntingTrapResult {
        let xRange = (center.x - 1)...(center.x + 1)
        let yRange = (center.y - 1)...(center.y + 1)
        var animals: [AnimalType] = []
        var contributions: [HuntingTrapResult.Contribution] = []

        for x in xRange {
            for y in yRange {
                let coordinate = Coordinate(x: x, y: y)
                guard let tile = board.tile(at: coordinate),
                      let mapping = topology.tileFeatures[coordinate]
                else { continue }

                // Only include animals from connections that are part of the target grassland feature.
                for connection in tile.definition.connections {
                    if mapping[connection.id] == targetFeatureID, !connection.assets.animals.isEmpty {
                        animals.append(contentsOf: connection.assets.animals)
                        contributions.append(.init(
                            coordinate: coordinate,
                            connectionID: connection.id,
                            animals: connection.assets.animals
                        ))
                    }
                }
            }
        }

        let scored = resolveHuntingTrap(animals: animals)
        return HuntingTrapResult(
            points: scored.points,
            scavengedAnimals: scored.scavengedAnimals,
            contributions: contributions
        )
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
