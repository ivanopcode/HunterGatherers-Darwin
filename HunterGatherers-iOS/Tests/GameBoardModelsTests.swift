import Testing
@testable import HunterGatherers
import HunterGatherersCore

struct GameBoardModelsTests {
    @Test
    func renderableTileEqualityAndHash() {
        let tileA = makeTile(id: "A", x: 0, y: 0, rotation: .degrees0)
        let tileArot = makeTile(id: "A", x: 0, y: 0, rotation: .degrees90)
        let tileB = makeTile(id: "B", x: 0, y: 0, rotation: .degrees0)

        let r1 = RenderableTile(tile: tileA)
        let r2 = RenderableTile(tile: tileA)
        let rRot = RenderableTile(tile: tileArot)
        let rB = RenderableTile(tile: tileB)

        #expect(r1 == r2)
        #expect(r1.hashValue == r2.hashValue)
        #expect(r1 != rRot)
        #expect(r1 != rB)
    }

    @Test
    func renderOrderMatchesYDescXAsc() {
        let top = RenderableTile(tile: makeTile(id: "T", x: 1, y: 2, rotation: .degrees0))
        let lower = RenderableTile(tile: makeTile(id: "B", x: 0, y: 1, rotation: .degrees0))
        #expect(RenderableTile.renderOrder(top, lower))
        #expect(!RenderableTile.renderOrder(lower, top))

        let sameYLeft = RenderableTile(tile: makeTile(id: "L", x: 0, y: 1, rotation: .degrees0))
        let sameYRight = RenderableTile(tile: makeTile(id: "R", x: 1, y: 1, rotation: .degrees0))
        #expect(RenderableTile.renderOrder(sameYLeft, sameYRight))
        #expect(!RenderableTile.renderOrder(sameYRight, sameYLeft))
    }

    @Test
    func connectionLookupCachesDefinitions() {
        let connection = TileConnection(id: 42, from: .north, to: .south, featureType: .grassland, slots: [.nCenter, .sCenter])
        let tile = makeTile(id: "A", x: 0, y: 0, rotation: .degrees0, connections: [connection])
        let renderable = RenderableTile(tile: tile)
        #expect(renderable.connectionLookup[42]?.featureType == .grassland)
        #expect(renderable.connectionLookup[42]?.slots == [.nCenter, .sCenter])
    }

    private func makeTile(id: String, x: Int, y: Int, rotation: Rotation, connections: [TileConnection] = []) -> BoardTile {
        let definition = TileDefinition(
            id: id,
            deck: .regular,
            edges: [:],
            connections: connections
        )
        let instance = TileInstance(definitionID: id, coordinate: Coordinate(x: x, y: y), rotation: rotation)
        return BoardTile(instance: instance, definition: definition)
    }
}
