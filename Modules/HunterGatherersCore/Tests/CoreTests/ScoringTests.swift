import Testing
@testable import HunterGatherersCore

@Suite("Feature scoring")
struct FeatureScorerTests {
    private let scorer = FeatureScorer()

    @Test
    func scoresClosedForest() throws {
        var feature = Feature(
            id: .init(1),
            type: .forest,
            memberTiles: [.init(x: 0, y: 0), .init(x: 1, y: 0)],
            openConnectors: 0,
            occupants: [
                PieceOccupant(player: .yellow, piece: .tribeMember(.standing)),
                PieceOccupant(player: .yellow, piece: .tribeMember(.standing))
            ],
            fish: 0,
            mushrooms: 1,
            animals: [],
            hasMenhir: false
        )
        feature.mushrooms = 1

        let outcome = scorer.score(feature: feature)
        let points = try #require(outcome?.totalPoints)
        #expect(points == (2 * 2) + 3)
        #expect(outcome?.winners == [.yellow])
    }

    @Test
    func scoresRiverWithTie() throws {
        let occupants: [PieceOccupant] = [
            PieceOccupant(player: .yellow, piece: .tribeMember(.standing)),
            PieceOccupant(player: .red, piece: .tribeMember(.standing))
        ]
        let feature = Feature(
            id: .init(2),
            type: .riverSystem,
            memberTiles: [.init(x: 0, y: 0), .init(x: 1, y: 0), .init(x: 2, y: 0)],
            openConnectors: 0,
            occupants: occupants,
            fish: 2,
            mushrooms: 0,
            animals: [],
            hasMenhir: false
        )

        let outcome = scorer.score(feature: feature)
        let points = try #require(outcome?.totalPoints)
        #expect(points == 5)
        let winners = try #require(outcome?.winners)
        #expect(winners.sorted { $0.rawValue < $1.rawValue } == [.red, .yellow])
        let assignmentPoints = outcome?.assignments.map { $0.points } ?? []
        #expect(assignmentPoints.allSatisfy { $0 == 5 })
    }

    @Test
    func scoresClosedRiverWithFish() throws {
        let occupant = PieceOccupant(player: .blue, piece: .tribeMember(.standing))
        let feature = Feature(
            id: .init(5),
            type: .riverSegment,
            memberTiles: [.init(x: 0, y: 0), .init(x: 0, y: 1), .init(x: 0, y: 2), .init(x: 0, y: 3)],
            openConnectors: 0,
            occupants: [occupant],
            fish: 2,
            mushrooms: 0,
            animals: [],
            hasMenhir: false
        )

        let outcome = scorer.score(feature: feature)
        let points = try #require(outcome?.totalPoints)
        #expect(points == 6)
        #expect(outcome?.winners == [.blue])
    }

    @Test
    func ignoresOpenRiver() {
        let occupant = PieceOccupant(player: .yellow, piece: .tribeMember(.standing))
        let feature = Feature(
            id: .init(6),
            type: .riverSystem,
            memberTiles: [.init(x: 0, y: 0), .init(x: 0, y: 1)],
            openConnectors: 1,
            occupants: [occupant],
            fish: 1,
            mushrooms: 0,
            animals: [],
            hasMenhir: false
        )

        #expect(scorer.score(feature: feature) == nil)
    }

    @Test
    func ignoresOpenFeature() {
        let feature = Feature(
            id: .init(3),
            type: .forest,
            memberTiles: [.init(x: 0, y: 0)],
            openConnectors: 1,
            occupants: [PieceOccupant(player: .yellow, piece: .tribeMember(.standing))],
            fish: 0,
            mushrooms: 0,
            animals: [],
            hasMenhir: false
        )

        #expect(scorer.score(feature: feature) == nil)
    }
}

@Suite("Menhir actions")
struct MenhirActionResolverTests {
    private let resolver = MenhirActionResolver()

    @Test
    func logboatScoresTwoPointsPerLake() {
        let result = resolver.resolveLogboat(lakeCount: 2)
        #expect(result.points == 4)
    }

    @Test
    func huntingTrapScoresAnimals() {
        let animals: [AnimalType] = [.mammoth, .aurochs, .deer, .deer]
        let result = resolver.resolveHuntingTrap(animals: animals)
        #expect(result.points == 3 + 2 + 1 + 1)
        #expect(result.scavengedAnimals[.deer] == 2)
    }

    @Test
    func shamanReturnsMeeplesOnly() {
        let feature = Feature(
            id: .init(4),
            type: .forest,
            memberTiles: [.init(x: 0, y: 0)],
            openConnectors: 0,
            occupants: [
                PieceOccupant(player: .yellow, piece: .tribeMember(.standing)),
                PieceOccupant(player: .red, piece: .hut)
            ],
            fish: 0,
            mushrooms: 0,
            animals: [],
            hasMenhir: false
        )
        let result = resolver.resolveShamanTargets(on: feature)
        #expect(result.returnableMeeples.count == 1)
        #expect(result.returnableMeeples.first?.player == .yellow)
    }
}
