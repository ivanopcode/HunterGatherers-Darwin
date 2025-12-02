import Testing
@testable import HunterGatherers
import HunterGatherersCore

struct GameBoardStateTests {
    @Test
    func sortedRenderableTilesOrdersByYThenX() {
        let tileA = makeTile(id: "A", x: 0, y: 0)
        let tileB = makeTile(id: "B", x: 1, y: 0)
        let tileC = makeTile(id: "C", x: 0, y: 1) // higher Y should come first

        let map: [Coordinate: BoardTile] = [
            tileA.instance.coordinate: tileA,
            tileB.instance.coordinate: tileB,
            tileC.instance.coordinate: tileC
        ]

        let ordered = UI.GameBoard.GameBoardState.sortedRenderableTiles(from: map)
        #expect(ordered.count == 3)
        #expect(ordered[0].tile.definition.id == "C")
        #expect(ordered[1].tile.definition.id == "A")
        #expect(ordered[2].tile.definition.id == "B")
    }

    @Test
    func sortedRenderableTilesStableWhenSameCoordinateReplaced() {
        let tileA1 = makeTile(id: "A1", x: 0, y: 0)
        let tileA2 = makeTile(id: "A2", x: 0, y: 0) // replace same coord
        let map: [Coordinate: BoardTile] = [
            tileA1.instance.coordinate: tileA2 // only latest kept
        ]
        let ordered = UI.GameBoard.GameBoardState.sortedRenderableTiles(from: map)
        #expect(ordered.count == 1)
        #expect(ordered[0].tile.definition.id == "A2")
    }

    private func makeTile(id: String, x: Int, y: Int) -> BoardTile {
        let definition = TileDefinition(
            id: id,
            deck: .regular,
            edges: [:],
            connections: []
        )
        let instance = TileInstance(definitionID: id, coordinate: Coordinate(x: x, y: y), rotation: .degrees0)
        return BoardTile(instance: instance, definition: definition)
    }
}
