import Foundation
import Testing
@testable import HunterGatherersCore

@Suite("Feature scoring")
struct FeatureScorerTests {
    private let scorer = FeatureScorer()

    @Test
    func scoresClosedForest() throws {
        let feature = Feature(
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

        let outcome = scorer.score(feature: feature, topology: topology(with: feature))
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

        let outcome = scorer.score(feature: feature, topology: topology(with: feature))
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

        let outcome = scorer.score(feature: feature, topology: topology(with: feature))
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

        #expect(scorer.score(feature: feature, topology: topology(with: feature)) == nil)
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

        #expect(scorer.score(feature: feature, topology: topology(with: feature)) == nil)
    }

    @Test
    func riverAddsLakeFish() throws {
        let lake = Feature(
            id: .init(99),
            type: .lake,
            memberTiles: [.init(x: 1, y: 1)],
            openConnectors: 0,
            occupants: [],
            fish: 3,
            mushrooms: 0,
            animals: [],
            hasMenhir: false,
            isLake: true
        )
        let feature = Feature(
            id: .init(7),
            type: .riverSegment,
            memberTiles: [.init(x: 0, y: 0)],
            openConnectors: 0,
            occupants: [PieceOccupant(player: .yellow, piece: .tribeMember(.standing))],
            fish: 1,
            mushrooms: 0,
            animals: [],
            hasMenhir: false,
            terminatingLakes: [lake.id]
        )
        let topology = topology(with: feature, extra: [lake])
        let outcome = scorer.score(feature: feature, topology: topology)
        let points = try #require(outcome?.totalPoints)
        #expect(points == 1 + feature.memberTiles.count + lake.fish)
    }

    private func topology(with feature: Feature, extra: [Feature] = []) -> TopologySnapshot {
        var all = extra
        all.append(feature)
        let mapping = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
        return TopologySnapshot(features: mapping, tileFeatures: [:])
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
    func huntingTrapTigersEatDeer() {
        let animals: [AnimalType] = [.deer, .deer, .tiger]
        let result = resolver.resolveHuntingTrap(animals: animals)
        // One tiger removes one deer before scoring.
        #expect(result.points == 1)
        #expect(result.scavengedAnimals[.deer] == 2)
        #expect(result.scavengedAnimals[.tiger] == 1)
    }

    @Test
    func huntingTrapCountsOnlyLocalConnectedTiles() async throws {
        let definitions = try TileDatabaseLoader.load().reduce(into: [TileDefinition.ID: TileDefinition]()) { lookup, def in
            lookup[def.id] = def
        }

        let farLeft = try #require(definitions["REG_GRASS_PURE_01"])
        let left = try #require(definitions["REG_GRASS_PURE_02"])
        let trap = try #require(definitions["MEN_HUNTING_TRAP"])
        let right = try #require(definitions["REG_GRASS_PURE_03"])
        let farRight = try #require(definitions["REG_GRASS_PURE_04"])

        var harness = LayoutHarness()
        _ = await harness.place(farLeft, at: .init(x: -2, y: 0))
        _ = await harness.place(left, at: .init(x: -1, y: 0))
        _ = await harness.place(trap, at: .init(x: 0, y: 0))
        _ = await harness.place(right, at: .init(x: 1, y: 0))
        let snapshot = await harness.place(farRight, at: .init(x: 2, y: 0))

        let featureID = try #require(snapshot.tileFeatures[.init(x: 0, y: 0)]?[0])
        let result = resolver.resolveHuntingTrap(
            center: .init(x: 0, y: 0),
            board: harness.board,
            topology: snapshot,
            targetFeatureID: featureID
        )

        #expect(result.points == 11)
        #expect(result.scavengedAnimals[.mammoth] == 1)
        #expect(result.scavengedAnimals[.aurochs] == 2)
        #expect(result.scavengedAnimals[.deer] == 4)
        #expect((result.scavengedAnimals[.tiger] ?? 0) == 0)
    }

    @Test
    func huntingTrapIgnoresDiagonalOnlyGrass() async throws {
        let definitions = try TileDatabaseLoader.load().reduce(into: [TileDefinition.ID: TileDefinition]()) { lookup, def in
            lookup[def.id] = def
        }

        let trap = try #require(definitions["MEN_HUNTING_TRAP"])
        let blockerNorth = try #require(definitions["MEN_FOREST_CATHEDRAL"])
        let blockerSouth = try #require(definitions["MEN_FOREST_CATHEDRAL"])
        let diagNE = try #require(definitions["REG_GRASS_PURE_01"])
        let diagSW = try #require(definitions["REG_GRASS_PURE_02"])

        var harness = LayoutHarness()
        _ = await harness.place(trap, at: .init(x: 0, y: 0))
        _ = await harness.place(blockerNorth, at: .init(x: 0, y: 1))
        _ = await harness.place(blockerSouth, at: .init(x: 0, y: -1))
        _ = await harness.place(diagNE, at: .init(x: 1, y: 1))
        let snapshot = await harness.place(diagSW, at: .init(x: -1, y: -1))

        let featureID = try #require(snapshot.tileFeatures[.init(x: 0, y: 0)]?[0])
        let result = resolver.resolveHuntingTrap(
            center: .init(x: 0, y: 0),
            board: harness.board,
            topology: snapshot,
            targetFeatureID: featureID
        )

        // Only animals on the trap tile should count; diagonals are disconnected.
        #expect(result.points == 3) // aurochs (2) + deer (1) on trap tile
        #expect(result.scavengedAnimals[.aurochs] == 1)
        #expect(result.scavengedAnimals[.deer] == 1)
        #expect((result.scavengedAnimals[.mammoth] ?? 0) == 0)
    }

    @Test
    func huntingTrapHandlesBoardEdges() async throws {
        let definitions = try TileDatabaseLoader.load().reduce(into: [TileDefinition.ID: TileDefinition]()) { lookup, def in
            lookup[def.id] = def
        }

        let trap = try #require(definitions["MEN_HUNTING_TRAP"])
        let neighbor = try #require(definitions["REG_GRASS_PURE_02"])

        var harness = LayoutHarness()
        _ = await harness.place(trap, at: .init(x: 0, y: 0))
        let snapshot = await harness.place(neighbor, at: .init(x: 1, y: 0))

        let featureID = try #require(snapshot.tileFeatures[.init(x: 0, y: 0)]?[0])
        let result = resolver.resolveHuntingTrap(
            center: .init(x: 0, y: 0),
            board: harness.board,
            topology: snapshot,
            targetFeatureID: featureID
        )

        // Only trap tile animals plus the single connected neighbor on the east.
        #expect(result.scavengedAnimals[.aurochs] == 2)
        #expect(result.scavengedAnimals[.deer] == 1)
        #expect(result.scavengedAnimals[.mammoth] == 1)
        #expect(result.points == (2 + 1) + (3 + 2))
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

@Suite("Final scoring")
struct FinalScorerTests {
    private let scorer = FinalScorer()

    @Test
    func hutsGainLakeFishOncePerSystem() throws {
        let systemID = UUID()
        let lake = Feature(
            id: .init(200),
            type: .lake,
            memberTiles: [.init(x: 1, y: 1)],
            openConnectors: 0,
            occupants: [],
            fish: 2,
            mushrooms: 0,
            animals: [],
            hasMenhir: false,
            isLake: true
        )
        let segmentA = Feature(
            id: .init(201),
            type: .riverSegment,
            memberTiles: [.init(x: 0, y: 0)],
            openConnectors: 0,
            occupants: [PieceOccupant(player: .blue, piece: .hut)],
            fish: 1,
            mushrooms: 0,
            animals: [],
            hasMenhir: false,
            lakeCount: 1,
            systemID: systemID,
            isLake: false,
            terminatingLakes: [lake.id]
        )
        let segmentB = Feature(
            id: .init(202),
            type: .riverSegment,
            memberTiles: [.init(x: 2, y: 0)],
            openConnectors: 0,
            occupants: [PieceOccupant(player: .blue, piece: .hut)],
            fish: 2,
            mushrooms: 0,
            animals: [],
            hasMenhir: false,
            lakeCount: 1,
            systemID: systemID,
            isLake: false,
            terminatingLakes: [lake.id]
        )

        let topology = TopologySnapshot(
            features: [
                lake.id: lake,
                segmentA.id: segmentA,
                segmentB.id: segmentB
            ],
            tileFeatures: [:]
        )

        let outcomes = scorer.score(topology: topology)
        let riverOutcome = try #require(outcomes.first { $0.featureType == .riverSystem })
        #expect(riverOutcome.assignments.first?.points == (segmentA.fish + segmentB.fish + lake.fish))
    }
}
