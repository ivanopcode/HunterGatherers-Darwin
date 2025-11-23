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
