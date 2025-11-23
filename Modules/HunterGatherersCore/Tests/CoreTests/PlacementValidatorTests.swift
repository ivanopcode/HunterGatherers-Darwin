import Testing
@testable import HunterGatherersCore

@Suite("Placement Validator")
struct PlacementValidatorTests {
    private let validator = PlacementValidator()

    @Test("Allows first tile with no neighbors")
    func allowsFirstTile() {
        let board = BoardSnapshot()
        let definition = TestTiles.forestStraight
        let result = validator.validate(
            definition: definition,
            at: .init(x: 0, y: 0),
            rotation: .degrees0,
            on: board
        )
        #expect(result.isValid)
        #expect(result.errors.isEmpty)
    }

    @Test("Rejects placement with no adjacent tile when board not empty")
    func rejectsDisconnectedPlacement() {
        let originTile = TestTiles.boardTile(definition: TestTiles.forestStraight, coordinate: .init(x: 0, y: 0))
        var board = BoardSnapshot()
        board.place(originTile)

        let result = validator.validate(
            definition: TestTiles.forestStraight,
            at: .init(x: 2, y: 0),
            rotation: .degrees0,
            on: board
        )

        #expect(!result.isValid)
        #expect(result.errors.contains(PlacementValidationError.noAdjacentTile))
    }

    @Test("Rejects mismatched edges")
    func rejectsEdgeMismatch() {
        let originTile = TestTiles.boardTile(definition: TestTiles.forestStraight, coordinate: .init(x: 0, y: 0))
        var board = BoardSnapshot()
        board.place(originTile)

        let result = validator.validate(
            definition: TestTiles.riverStraight,
            at: .init(x: 0, y: 1),
            rotation: .degrees0,
            on: board
        )

        #expect(!result.isValid)
        #expect(result.errors.contains(PlacementValidationError.edgeMismatch(.south)) || result.errors.contains(PlacementValidationError.edgeMismatch(.north)))
    }

    @Test("Rejects River-Grass mismatch (Scenario from Log)")
    func rejectsRiverGrassMismatch() {
        // Neighbor at (1,0): N=R, E=G, S=R, W=G
        let neighborDef = TileDefinition(
            id: "REG_RIVER_STRAIGHT_07",
            deck: .regular,
            edges: [.north: .river, .east: .grass, .south: .river, .west: .grass],
            connections: []
        )
        let neighbor = BoardTile(
            instance: TileInstance(definitionID: neighborDef.id, coordinate: .init(x: 1, y: 0), rotation: .degrees0),
            definition: neighborDef
        )
        
        var board = BoardSnapshot()
        board.place(neighbor)

        // Candidate at (2,0): N=R, E=R, S=G, W=G
        // Rotated 270: West Edge becomes North Edge (River)
        let candidateDef = TileDefinition(
            id: "REG_RIVER_CURVE_11",
            deck: .regular,
            edges: [.north: .river, .east: .river, .south: .grass, .west: .grass],
            connections: []
        )
        
        let result = validator.validate(
            definition: candidateDef,
            at: .init(x: 2, y: 0),
            rotation: .degrees270,
            on: board
        )

        #expect(!result.isValid)
        // Expect West edge mismatch (Direction from candidate to neighbor)
        #expect(result.errors.contains(PlacementValidationError.edgeMismatch(.west)))
    }

    @Test("Accepts matching edges")
    func acceptsMatchingEdges() {
        let originTile = TestTiles.boardTile(definition: TestTiles.forestStraight, coordinate: .init(x: 0, y: 0))
        var board = BoardSnapshot()
        board.place(originTile)

        let result = validator.validate(
            definition: TestTiles.forestStraight,
            at: .init(x: 0, y: 1),
            rotation: .degrees0,
            on: board
        )

        #expect(result.isValid)
    }
}
