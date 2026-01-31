import Testing
@testable import TundraClans
import HunterGatherersCore

struct TileControlsEdgeTests {
    @Test
    func choosesFirstUnoccupiedEdgeByPriority() {
        let active = Coordinate(x: 0, y: 0)

        #expect(GameBoardLogic.tileControlsEdge(for: active, board: makeBoard(occupied: [active])) == .south)

        #expect(GameBoardLogic.tileControlsEdge(for: active, board: makeBoard(occupied: [active, active.neighbor(in: .south)])) == .east)

        #expect(GameBoardLogic.tileControlsEdge(
            for: active,
            board: makeBoard(occupied: [active, active.neighbor(in: .south), active.neighbor(in: .east)])
        ) == .west)

        #expect(GameBoardLogic.tileControlsEdge(
            for: active,
            board: makeBoard(occupied: [
                active,
                active.neighbor(in: .south),
                active.neighbor(in: .east),
                active.neighbor(in: .west),
            ])
        ) == .north)

        #expect(GameBoardLogic.tileControlsEdge(
            for: active,
            board: makeBoard(occupied: [
                active,
                active.neighbor(in: .north),
                active.neighbor(in: .east),
                active.neighbor(in: .west),
                active.neighbor(in: .south),
            ])
        ) == .south)
    }
}

private func makeBoard(occupied: [Coordinate]) -> BoardSnapshot {
    let definition = TileDefinition(
        id: "T",
        deck: .regular,
        edges: [.north: .grass, .east: .grass, .south: .grass, .west: .grass],
        connections: []
    )

    var board = BoardSnapshot()
    for coordinate in occupied {
        board.place(BoardTile(
            instance: TileInstance(definitionID: definition.id, coordinate: coordinate),
            definition: definition
        ))
    }
    return board
}
