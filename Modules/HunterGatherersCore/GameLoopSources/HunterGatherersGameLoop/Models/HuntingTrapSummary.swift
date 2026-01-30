import Foundation
import HunterGatherersCore

public struct HuntingTrapSummary: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let timestamp: Date
    public let center: Coordinate
    public let points: Int
    public let animals: [AnimalType: Int]
    public let eatenDeer: Int

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        center: Coordinate,
        points: Int,
        animals: [AnimalType: Int],
        eatenDeer: Int
    ) {
        self.id = id
        self.timestamp = timestamp
        self.center = center
        self.points = points
        self.animals = animals
        self.eatenDeer = eatenDeer
    }
}
