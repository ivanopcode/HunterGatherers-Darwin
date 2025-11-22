import Testing
@testable import HunterGatherersCore

@Suite("Topology Manager")
struct TopologyManagerTests {
    @Test("Creates independent features for first tile")
    func createsFeaturesForSingleTile() async {
        let manager = TopologyManager()
        let tile = TestTiles.boardTile(definition: TestTiles.forestStraight, coordinate: .init(x: 0, y: 0))
        var board = BoardSnapshot()
        let snapshot = await manager.integrate(tile: tile, board: board)
        board.place(tile)

        let forestFeatures = snapshot.features.values.filter { $0.type == .forest }
        #expect(forestFeatures.count == 1)
        #expect(forestFeatures.first?.memberTiles.count == 1)
        #expect(forestFeatures.first?.openConnectors == 2)
    }

    @Test("Merges matching features across neighbors")
    func mergesNeighborFeatures() async throws {
        let manager = TopologyManager()
        var board = BoardSnapshot()
        let origin = TestTiles.boardTile(definition: TestTiles.forestStraight, coordinate: .init(x: 0, y: 0))
        _ = await manager.integrate(tile: origin, board: board)
        board.place(origin)

        let neighbor = TestTiles.boardTile(definition: TestTiles.forestStraight, coordinate: .init(x: 0, y: 1))
        let snapshot = await manager.integrate(tile: neighbor, board: board)
        board.place(neighbor)

        let forestFeatures = snapshot.features.values.filter { $0.type == .forest }
        #expect(forestFeatures.count == 1)
        let feature = try #require(forestFeatures.first)
        #expect(feature.memberTiles.count == 2)
        #expect(feature.openConnectors == 2)

        let tileFeatureMap = snapshot.tileFeatures[neighbor.instance.coordinate]
        let originMap = snapshot.tileFeatures[origin.instance.coordinate]
        #expect(originMap?[0] == tileFeatureMap?[0])
    }

    @Test("River connectors stay per-edge after merge")
    func riverConnectorsPerEdge() async {
        let manager = TopologyManager()
        var board = BoardSnapshot()

        let origin = TestTiles.boardTile(definition: TestTiles.riverStraight, coordinate: .init(x: 0, y: 0))
        var snapshot = await manager.integrate(tile: origin, board: board)
        board.place(origin)

        let firstRiver = snapshot.features.values.first { $0.type.isRiver }
        #expect(firstRiver?.openConnectors == 2)

        let neighbor = TestTiles.boardTile(definition: TestTiles.riverStraight, coordinate: .init(x: 0, y: 1))
        snapshot = await manager.integrate(tile: neighbor, board: board)
        board.place(neighbor)

        let mergedRiver = snapshot.features.values.first { $0.type.isRiver }
        #expect(mergedRiver?.openConnectors == 2)
    }
}
