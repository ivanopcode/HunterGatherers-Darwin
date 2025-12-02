import Testing
@testable import HunterGatherers
import HunterGatherersCore
import HunterGatherersGameLoop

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

        let ordered = GameBoardOrdering.sortedRenderableTiles(from: map)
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
        let ordered = GameBoardOrdering.sortedRenderableTiles(from: map)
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

    @Test
    func tileMapPopulatedOnRebuild() async throws {
        let tileA = makeTile(id: "A", x: 0, y: 0)
        let map: [Coordinate: BoardTile] = [tileA.instance.coordinate: tileA]
        let sorter = FakeSorter(result: [RenderableTile(tile: tileA)])
        let state = await UI.GameBoard.GameBoardState(sorter: sorter)
        await state.reduce(with: GameAction.updateBoard(map.toBoardSnapshot()))
        let lookup = await state.tile(for: tileA.instance.coordinate)?.definition.id
        #expect(lookup == "A")
    }

    @Test
    func reducerUsesSorterResult() async throws {
        let tileA = makeTile(id: "A", x: 0, y: 0)
        let tileB = makeTile(id: "B", x: 1, y: 1)
        let map: [Coordinate: BoardTile] = [
            tileA.instance.coordinate: tileA,
            tileB.instance.coordinate: tileB
        ]

        let fake = FakeSorter(result: [RenderableTile(tile: tileB), RenderableTile(tile: tileA)])
        let state = await UI.GameBoard.GameBoardState(sorter: fake)

        await state.reduce(with: GameAction.updateBoard(map.toBoardSnapshot()))

        let tiles = await state.tiles.elements.map(\.tile.definition.id)
        #expect(tiles == ["B", "A"])
        let called = await fake.calledWith
        #expect(called?.count == 2)
    }

    @Test
    func actorSorterOrdersByYThenX() async throws {
        let tileA = makeTile(id: "A", x: 0, y: 0)
        let tileB = makeTile(id: "B", x: 1, y: 0)
        let tileC = makeTile(id: "C", x: 0, y: 1) // higher Y should come first
        let map: [Coordinate: BoardTile] = [
            tileA.instance.coordinate: tileA,
            tileB.instance.coordinate: tileB,
            tileC.instance.coordinate: tileC
        ]

        let sorter = GameBoardTileSorter()
        let ordered = await sorter.sorted(from: map)
        #expect(ordered.map { $0.tile.definition.id } == ["C", "A", "B"])
    }

    @Test
    func renderableTileCachesConnectionLookup() {
        let connection = TileConnection(id: 7, from: .north, to: .south, featureType: .grassland, slots: [.nCenter, .sCenter])
        let tileDef = TileDefinition(
            id: "T",
            deck: .regular,
            edges: [:],
            connections: [connection]
        )
        let tile = BoardTile(instance: TileInstance(definitionID: "T", coordinate: .init(x: 0, y: 0), rotation: .degrees0), definition: tileDef)
        let renderable = RenderableTile(tile: tile)
        #expect(renderable.connectionLookup[7]?.featureType == .grassland)
        // Rotation changes should reflect in equality/hash but lookup remains cached from init
        let sameCoord = BoardTile(instance: TileInstance(definitionID: "T", coordinate: .init(x: 0, y: 0), rotation: .degrees90), definition: tileDef)
        let renderable2 = RenderableTile(tile: sameCoord)
        #expect(renderable != renderable2) // rotation differs
        #expect(renderable2.connectionLookup[7]?.featureType == .grassland)
    }
}

private actor FakeSorter: GameBoardTileSorting {
    var calledWith: [Coordinate: BoardTile]?
    let result: [RenderableTile]

    init(result: [RenderableTile]) {
        self.result = result
    }

    func sorted(from map: [Coordinate: BoardTile]) async -> [RenderableTile] {
        calledWith = map
        return result
    }
}

private extension Dictionary where Key == Coordinate, Value == BoardTile {
    func toBoardSnapshot() -> BoardSnapshot {
        var snapshot = BoardSnapshot()
        for tile in values {
            snapshot.place(tile)
        }
        return snapshot
    }
}
