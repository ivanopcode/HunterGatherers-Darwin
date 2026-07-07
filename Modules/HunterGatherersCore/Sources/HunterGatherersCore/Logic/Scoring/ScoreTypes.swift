import Foundation

public struct ScoreAssignment: Equatable, Sendable {
    public let player: PlayerColor
    public let points: Int

    public init(player: PlayerColor, points: Int) {
        self.player = player
        self.points = points
    }
}

public struct FeatureScoreOutcome: Sendable {
    public let featureID: FeatureID
    public let featureType: FeatureType
    public let totalPoints: Int
    public let winners: [PlayerColor]
    public let assignments: [ScoreAssignment]
    public let shouldReturnMeeples: Bool

    public init(
        featureID: FeatureID,
        featureType: FeatureType,
        totalPoints: Int,
        winners: [PlayerColor],
        assignments: [ScoreAssignment],
        shouldReturnMeeples: Bool
    ) {
        self.featureID = featureID
        self.featureType = featureType
        self.totalPoints = totalPoints
        self.winners = winners
        self.assignments = assignments
        self.shouldReturnMeeples = shouldReturnMeeples
    }
}

public struct ScoreEvent: Sendable {
    public let featureID: FeatureID
    public let featureType: FeatureType
    public let totalPoints: Int
    public let winners: [PlayerColor]

    public init(featureID: FeatureID, featureType: FeatureType, totalPoints: Int, winners: [PlayerColor]) {
        self.featureID = featureID
        self.featureType = featureType
        self.totalPoints = totalPoints
        self.winners = winners
    }
}

public struct MenhirScoreResult: Equatable, Sendable {
    public let points: Int

    public init(points: Int) {
        self.points = points
    }
}

public struct HuntingTrapResult: Equatable, Sendable {
    /// The exact tile connections whose animals were scavenged by the trap.
    /// Stable across topology rebuilds (coordinate + connection ID survive feature renumbering),
    /// so the scavenge can be re-applied after rotate/undo rebuilds.
    public struct Contribution: Equatable, Sendable {
        public let coordinate: Coordinate
        public let connectionID: Int
        public let animals: [AnimalType]

        public init(coordinate: Coordinate, connectionID: Int, animals: [AnimalType]) {
            self.coordinate = coordinate
            self.connectionID = connectionID
            self.animals = animals
        }
    }

    public let points: Int
    public let scavengedAnimals: [AnimalType: Int]
    public let contributions: [Contribution]

    public init(points: Int, scavengedAnimals: [AnimalType: Int], contributions: [Contribution] = []) {
        self.points = points
        self.scavengedAnimals = scavengedAnimals
        self.contributions = contributions
    }
}

public struct ShamanResult: Sendable {
    public let returnableMeeples: [PieceOccupant]

    public init(returnableMeeples: [PieceOccupant]) {
        self.returnableMeeples = returnableMeeples
    }
}
