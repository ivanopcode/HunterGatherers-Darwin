import Testing
@testable import HunterGatherersCore

@Suite("Tile definition validation")
struct TileDefinitionValidatorTests {
    private let startTileID = "START_TILE"

    private var sampleDefinitions: [TileDefinition] {
        [
            TileDefinition(
                id: startTileID,
                deck: .start,
                edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
                connections: []
            ),
            TileDefinition(
                id: "REG_1",
                deck: .regular,
                edges: [.north: .forest, .east: .grass, .south: .forest, .west: .grass],
                connections: [TileConnection(id: 0, from: .north, to: .south, featureType: .forest)]
            ),
            TileDefinition(
                id: "REG_2",
                deck: .regular,
                edges: [.north: .river, .east: .grass, .south: .river, .west: .grass],
                connections: [
                    TileConnection(
                        id: 0,
                        from: .north,
                        to: .south,
                        featureType: .riverSegment,
                        assets: TileAssets(fish: 1, animals: [], mushrooms: 0, menhir: false)
                    )
                ]
            ),
            TileDefinition(
                id: "MEN_1",
                deck: .menhir,
                edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
                connections: [
                    TileConnection(
                        id: 0,
                        from: .center,
                        to: .center,
                        featureType: .forest,
                        assets: TileAssets(fish: 0, animals: [.mammoth], mushrooms: 0, menhir: false)
                    )
                ],
                special: .huntingTrap
            )
        ]
    }

    @Test("passes when counts match expectations")
    func validatesHappyPath() throws {
        let validator = TileDefinitionValidator(
            counts: .init(total: 4, start: 1, regular: 2, menhir: 1)
        )
        do {
            try validator.validate(definitions: sampleDefinitions, startTileID: startTileID)
        } catch {
            Issue.record("Validation should succeed but threw \(error)")
        }
    }

    @Test("fails when start tile is missing")
    func missingStartTileThrows() {
        let validator = TileDefinitionValidator(
            counts: .init(total: 4, start: 1, regular: 2, menhir: 1)
        )
        let badID = "UNKNOWN_START"
        #expect(throws: TileValidationError.missingStartTile(badID)) {
            try validator.validate(definitions: sampleDefinitions, startTileID: badID)
        }
    }

    @Test("fails when deck counts mismatch")
    func deckCountMismatchThrows() {
        let validator = TileDefinitionValidator(
            counts: .init(total: 4, start: 1, regular: 3, menhir: 1)
        )
        #expect(throws: TileValidationError.deckCountMismatch(deck: .regular, expected: 3, actual: 2)) {
            try validator.validate(definitions: sampleDefinitions, startTileID: startTileID)
        }
    }

    @Test("fails when total count mismatch")
    func totalCountMismatchThrows() {
        let validator = TileDefinitionValidator(
            counts: .init(total: 5, start: 1, regular: 2, menhir: 1)
        )
        #expect(throws: TileValidationError.totalCountMismatch(expected: 5, actual: 4)) {
            try validator.validate(definitions: sampleDefinitions, startTileID: startTileID)
        }
    }
}
