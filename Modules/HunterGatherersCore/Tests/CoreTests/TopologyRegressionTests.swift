import Testing
import Foundation
@testable import HunterGatherersCore

@Suite("Topology regressions")
struct TopologyRegressionTests {

    /// Regression: mushrooms must sum across merged forest features.
    @Test
    func mushroomsAggregateWhenForestsMerge() async throws {
        // Two forest tiles with mushrooms that merge across an edge.
        let forestA = TileDefinition(
            id: "FOREST_A",
            deck: .regular,
            edges: [.north: .forest, .east: .forest, .south: .forest, .west: .forest],
            connections: [
                TileConnection(
                    id: 0,
                    from: .center,
                    to: .center,
                    featureType: .forest,
                    slots: Direction.cardinals.flatMap { $0.fullSlots },
                    assets: TileAssets(fish: 0, animals: [], mushrooms: 2, menhir: false)
                )
            ]
        )

        let forestB = TileDefinition(
            id: "FOREST_B",
            deck: .regular,
            edges: [.north: .forest, .east: .forest, .south: .forest, .west: .forest],
            connections: [
                TileConnection(
                    id: 0,
                    from: .center,
                    to: .center,
                    featureType: .forest,
                    slots: Direction.cardinals.flatMap { $0.fullSlots },
                    assets: TileAssets(fish: 0, animals: [], mushrooms: 3, menhir: false)
                )
            ]
        )

        var harness = LayoutHarness()
        _ = await harness.place(forestA, at: .init(x: 0, y: 0))
        let snapshot = await harness.place(forestB, at: .init(x: 1, y: 0))

        let mergedForest = snapshot.features.values.first { feature in
            feature.type == .forest && feature.memberTiles.contains(.init(x: 0, y: 0)) && feature.memberTiles.contains(.init(x: 1, y: 0))
        }

        let mushrooms = try #require(mergedForest?.mushrooms)
        #expect(mushrooms == 5)
    }

    /// Smoke check: we can load the real tile DB for future layout-driven tests.
    @Test
    func loadsTileDatabase() throws {
        let tiles = try TileDatabaseLoader.load()
        #expect(!tiles.isEmpty)
    }
}

