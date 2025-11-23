import XCTest
@testable import HunterGatherersCore

final class AssetLocalityTests: XCTestCase {
    func testAssetDuplicationBug() async {
        // This test demonstrates the bug where assets defined at the tile level
        // are copied to all connections of the matching type.
        
        // 1. Define a tile with split grasslands (North and South) and 1 Deer.
        let splitGrasslandTile = TileDefinition(
            id: "BUG_SPLIT_01",
            deck: .regular,
            edges: [
                .north: .grass,
                .east: .forest,
                .south: .grass,
                .west: .forest
            ],
            connections: [
                // North Grassland (HAS DEER)
                TileConnection(
                    id: 0,
                    from: .north,
                    to: .north,
                    featureType: .grassland,
                    assets: TileAssets(fish: 0, animals: [.deer], mushrooms: 0, menhir: false)
                ),
                // South Grassland (NO DEER)
                TileConnection(
                    id: 1,
                    from: .south,
                    to: .south,
                    featureType: .grassland,
                    assets: .empty
                ),
                // Forest separating them
                TileConnection(
                    id: 2,
                    from: .east,
                    to: .west,
                    featureType: .forest,
                    assets: .empty
                )
            ]
        )
        
        // 2. Place the tile
        let board = BoardSnapshot()
        let topology = TopologyManager()
        let placedTile = TileInstance(
            definitionID: splitGrasslandTile.id,
            coordinate: Coordinate(x: 0, y: 0),
            rotation: .degrees0
        )
        let boardTile = BoardTile(instance: placedTile, definition: splitGrasslandTile)
        
        await topology.integrate(tile: boardTile, board: board)
        let snapshot = await topology.snapshot()
        
        // 3. Inspect generated features
        let features = snapshot.features.values
        let grasslands = features.filter { $0.type == .grassland }
        
        // There should be 2 grassland features
        XCTAssertEqual(grasslands.count, 2)
        
        // Calculate total animals
        let totalAnimals = grasslands.reduce(0) { $0 + $1.animals.count }
        
        // FIXED: Only 1 deer total (on the North connection).
        XCTAssertEqual(totalAnimals, 1, "Bug fixed: Assets are correctly localized to connections")
    }
}