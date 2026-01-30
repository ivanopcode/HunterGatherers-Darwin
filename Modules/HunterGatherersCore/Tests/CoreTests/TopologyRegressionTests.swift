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

    @Test
    func cathedralForestDoesNotPrematurelyCloseWhenSouthAndWestAreOpen() async throws {
        let definitions = try TileDatabaseLoader.load().reduce(into: [TileDefinition.ID: TileDefinition]()) { lookup, def in
            lookup[def.id] = def
        }

        let cathedral = try #require(definitions["MEN_FOREST_CATHEDRAL"])
        let cap = try #require(definitions["REG_FOREST_CAP_01"])

        var harness = LayoutHarness()
        _ = await harness.place(cathedral, at: .init(x: 0, y: 0))
        _ = await harness.place(cap, at: .init(x: 0, y: 1), rotation: .degrees180)
        let snapshot = await harness.place(cap, at: .init(x: 1, y: 0), rotation: .degrees270)

        let forest = try #require(snapshot.features.values.first(where: { feature in
            feature.type == .forest && feature.memberTiles.contains(.init(x: 0, y: 0))
        }))

        // The cathedral tile is all-forest on all 4 edges, so after connecting N+E it must still be open on S+W.
        #expect(forest.openConnectors == 6)
    }

    /// Smoke check: we can load the real tile DB for future layout-driven tests.
    @Test
    func loadsTileDatabase() throws {
        let tiles = try TileDatabaseLoader.load()
        #expect(!tiles.isEmpty)
    }
}
