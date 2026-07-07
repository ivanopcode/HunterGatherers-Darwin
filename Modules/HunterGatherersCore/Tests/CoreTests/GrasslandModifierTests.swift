import Foundation
import Testing
@testable import HunterGatherersCore

/// End-game grassland modifiers from Docs/1 §4.2.B: WILDFIRE neutralizes tigers,
/// PIT_TRAP doubles the trap-zone points with zone-aware tiger order.
@Suite("Grassland modifiers")
struct GrasslandModifierTests {
    private let scorer = FinalScorer()

    private func grassland(
        animalsByCoordinate: [Coordinate: [AnimalType]],
        hasWildfire: Bool = false,
        pitTrapCoordinates: [Coordinate] = [],
        occupants: [PieceOccupant] = []
    ) -> Feature {
        Feature(
            id: .init(1),
            type: .grassland,
            memberTiles: Array(animalsByCoordinate.keys),
            openConnectors: 0,
            occupants: occupants,
            animals: animalsByCoordinate.values.flatMap { $0 },
            hasWildfire: hasWildfire,
            pitTrapCoordinates: pitTrapCoordinates,
            animalsByCoordinate: animalsByCoordinate
        )
    }

    // MARK: - Baseline (no modifier)

    @Test("Tiger eats one deer without a modifier")
    func baselineTigerEatsDeer() {
        let feature = grassland(animalsByCoordinate: [.init(x: 0, y: 0): [.deer, .deer, .deer, .tiger]])
        #expect(scorer.grasslandPoints(for: feature) == 2)
    }

    // MARK: - Wildfire

    @Test("Wildfire neutralizes the tiger so all deer score")
    func wildfireNeutralizesTiger() {
        let feature = grassland(
            animalsByCoordinate: [.init(x: 0, y: 0): [.deer, .deer, .deer, .tiger]],
            hasWildfire: true
        )
        #expect(scorer.grasslandPoints(for: feature) == 3)
    }

    @Test("Wildfire only cancels tigers, not scoring animals")
    func wildfireKeepsHerbivores() {
        let feature = grassland(
            animalsByCoordinate: [.init(x: 0, y: 0): [.mammoth, .aurochs, .tiger, .tiger]],
            hasWildfire: true
        )
        #expect(scorer.grasslandPoints(for: feature) == 3 + 2)
    }

    // MARK: - Pit trap

    @Test("Pit-trap zone A animals score double, zone B single")
    func pitTrapDoublesZoneA() {
        // Trap at (0,0); mammoth on a neighbor (zone A, 2x), aurochs far away (zone B, 1x).
        let feature = grassland(
            animalsByCoordinate: [
                .init(x: 1, y: 0): [.mammoth],
                .init(x: 5, y: 0): [.aurochs]
            ],
            pitTrapCoordinates: [.init(x: 0, y: 0)]
        )
        #expect(scorer.grasslandPoints(for: feature) == (3 * 2) + 2)
    }

    @Test("Diagonal neighbor of the trap is still zone A")
    func pitTrapDiagonalIsZoneA() {
        let feature = grassland(
            animalsByCoordinate: [.init(x: 1, y: 1): [.deer]],
            pitTrapCoordinates: [.init(x: 0, y: 0)]
        )
        #expect(scorer.grasslandPoints(for: feature) == 1 * 2)
    }

    @Test("Tigers eat the lower-value zone B deer before zone A deer")
    func pitTrapTigerEatsZoneBFirst() {
        // Zone A deer (2x) and zone B deer (1x) with one tiger. The tiger must eat the
        // zone B deer, leaving the doubled zone A deer: 0 (B) + 1*2 (A) = 2.
        let feature = grassland(
            animalsByCoordinate: [
                .init(x: 1, y: 0): [.deer],   // zone A
                .init(x: 5, y: 0): [.deer, .tiger]  // zone B
            ],
            pitTrapCoordinates: [.init(x: 0, y: 0)]
        )
        #expect(scorer.grasslandPoints(for: feature) == 2)
    }

    @Test("Extra tigers spill over to eat zone A deer after zone B is exhausted")
    func pitTrapTigerSpillsToZoneA() {
        // Two tigers, one zone B deer + one zone A deer: both eaten → 0 points.
        let feature = grassland(
            animalsByCoordinate: [
                .init(x: 1, y: 0): [.deer],
                .init(x: 5, y: 0): [.deer, .tiger, .tiger]
            ],
            pitTrapCoordinates: [.init(x: 0, y: 0)]
        )
        #expect(scorer.grasslandPoints(for: feature) == 0)
    }

    @Test("Wildfire and pit-trap compose: no deer eaten, zone A still doubled")
    func wildfireAndPitTrapCompose() {
        let feature = grassland(
            animalsByCoordinate: [
                .init(x: 1, y: 0): [.deer, .tiger],  // zone A
                .init(x: 5, y: 0): [.deer]           // zone B
            ],
            hasWildfire: true,
            pitTrapCoordinates: [.init(x: 0, y: 0)]
        )
        // Tiger neutralized: zone A deer 1*2 + zone B deer 1 = 3.
        #expect(scorer.grasslandPoints(for: feature) == 3)
    }

    // MARK: - End-to-end through score(topology:)

    @Test("Wildfire modifier reaches the hunter's final score")
    func wildfireScoresThroughFinalScorer() throws {
        let feature = grassland(
            animalsByCoordinate: [.init(x: 0, y: 0): [.deer, .deer, .tiger]],
            hasWildfire: true,
            occupants: [PieceOccupant(player: .yellow, piece: .tribeMember(.lying))]
        )
        let topology = TopologySnapshot(features: [feature.id: feature], tileFeatures: [:])
        let outcome = try #require(scorer.score(topology: topology).first { $0.featureType == .grassland })
        #expect(outcome.assignments.first?.player == .yellow)
        #expect(outcome.assignments.first?.points == 2)
    }

    // MARK: - Plumbing: TopologyManager.integrate must carry the modifiers into the feature

    private func grasslandTile(id: String, special: SpecialLogic, animals: [AnimalType]) -> TileDefinition {
        TileDefinition(
            id: id,
            deck: special == .none ? .regular : .menhir,
            edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
            connections: [
                TileConnection(
                    id: 0,
                    from: .west,
                    to: .east,
                    featureType: .grassland,
                    assets: TileAssets(fish: 0, animals: animals, mushrooms: 0, menhir: false)
                )
            ],
            special: special
        )
    }

    @Test("Integrating a wildfire tile marks the merged grassland and neutralizes its tiger")
    func integrateWildfirePlumbing() async throws {
        let manager = TopologyManager()
        var board = BoardSnapshot()

        let wildfire = TestTiles.boardTile(
            definition: grasslandTile(id: "WILDFIRE", special: .wildfire, animals: []),
            coordinate: .init(x: 0, y: 0)
        )
        _ = await manager.integrate(tile: wildfire, board: board)
        board.place(wildfire)

        let herd = TestTiles.boardTile(
            definition: grasslandTile(id: "HERD", special: .none, animals: [.deer, .deer, .tiger]),
            coordinate: .init(x: 1, y: 0)
        )
        let snapshot = await manager.integrate(tile: herd, board: board)
        board.place(herd)

        let grasslandFeature = try #require(snapshot.features.values.first { $0.type == .grassland })
        #expect(grasslandFeature.memberTiles.count == 2)
        #expect(grasslandFeature.hasWildfire)
        // Wildfire cancels the tiger, so both deer score.
        #expect(scorer.grasslandPoints(for: grasslandFeature) == 2)
    }

    @Test("Integrating a pit-trap tile records its coordinate for zone scoring")
    func integratePitTrapPlumbing() async throws {
        let manager = TopologyManager()
        var board = BoardSnapshot()

        let trap = TestTiles.boardTile(
            definition: grasslandTile(id: "PITTRAP", special: .pitTrap, animals: []),
            coordinate: .init(x: 0, y: 0)
        )
        _ = await manager.integrate(tile: trap, board: board)
        board.place(trap)

        let herd = TestTiles.boardTile(
            definition: grasslandTile(id: "HERD", special: .none, animals: [.mammoth]),
            coordinate: .init(x: 1, y: 0)
        )
        let snapshot = await manager.integrate(tile: herd, board: board)
        board.place(herd)

        let grasslandFeature = try #require(snapshot.features.values.first { $0.type == .grassland })
        #expect(grasslandFeature.pitTrapCoordinates == [.init(x: 0, y: 0)])
        // Mammoth on the trap's neighbor is zone A → doubled.
        #expect(scorer.grasslandPoints(for: grasslandFeature) == 6)
    }
}
