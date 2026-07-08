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

        let forestFeatures = snapshot.features.values.filter { $0.type == FeatureType.forest }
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

        let forestFeatures = snapshot.features.values.filter { $0.type == FeatureType.forest }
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

    @Test("River closes only when both ends are capped")
    func riverClosesWithCaps() async throws {
        let manager = TopologyManager()
        var board = BoardSnapshot()

        let origin = TestTiles.boardTile(definition: TestTiles.riverStraight, coordinate: .init(x: 0, y: 0))
        _ = await manager.integrate(tile: origin, board: board)
        board.place(origin)

        let middle = TestTiles.boardTile(definition: TestTiles.riverStraight, coordinate: .init(x: 0, y: 1))
        _ = await manager.integrate(tile: middle, board: board)
        board.place(middle)

        let northCap = TestTiles.boardTile(definition: TestTiles.riverCap, coordinate: .init(x: 0, y: 2), rotation: .degrees180)
        _ = await manager.integrate(tile: northCap, board: board)
        board.place(northCap)

        let southCap = TestTiles.boardTile(definition: TestTiles.riverCap, coordinate: .init(x: 0, y: -1))
        let snapshot = await manager.integrate(tile: southCap, board: board)

        let rivers = snapshot.features.values.filter { $0.type.isRiver }
        #expect(rivers.count == 1)

        let river = try #require(rivers.first)
        #expect(river.memberTiles.count == 4)
        #expect(river.openConnectors == 0)
    }

    @Test("River stays open when connected to a lake arm")
    func riverIntoLakeArmDoesNotClose() async throws {
        let definitions = try TileDatabaseLoader.load().reduce(into: [TileDefinition.ID: TileDefinition]()) { lookup, def in
            lookup[def.id] = def
        }
        let lake = try #require(definitions["REG_LAKE_3WAY_04"])
        let river = try #require(definitions["REG_FILL_078"])

        var harness = LayoutHarness()
        _ = await harness.place(lake, at: .init(x: 0, y: 1))

        let snapshot = await harness.place(river, at: .init(x: 1, y: 1), rotation: .degrees90)

        let riverFeatures = snapshot.features.values.filter { $0.type.isRiver }
        #expect(riverFeatures.count == 3)

        let systemIDs = Set(riverFeatures.compactMap { $0.systemID })
        #expect(systemIDs.count == 1)

        let leftTileFeature = try #require(snapshot.tileFeatures[.init(x: 0, y: 1)]?[0])
        let rightTileFeature = try #require(snapshot.tileFeatures[.init(x: 1, y: 1)]?[0])
        
        // Features should be distinct (meeple blocking)
        #expect(leftTileFeature != rightTileFeature)
        
        // But they should belong to the same system (hut scoring)
        let leftFeature = try #require(snapshot.features[leftTileFeature])
        let rightFeature = try #require(snapshot.features[rightTileFeature])
        #expect(leftFeature.systemID == rightFeature.systemID)
    }

    @Test("Feature IDs never reuse existing values when generator lags behind")
    func featureIDsStayUnique() async {
        let manager = TopologyManager()
        var board = BoardSnapshot()

        let origin = TestTiles.boardTile(definition: TestTiles.forestStraight, coordinate: .init(x: 0, y: 0))
        let firstSnapshot = await manager.integrate(tile: origin, board: board)
        board.place(origin)

        let existingIDs = Set(firstSnapshot.tileFeatures.values.flatMap { $0.values })
        let highestExisting = existingIDs.map { $0.rawValue }.max() ?? 0

        await manager.debugSetNextFeatureID(1)

        let distant = TestTiles.boardTile(definition: TestTiles.riverStraight, coordinate: .init(x: 5, y: 5))
        let secondSnapshot = await manager.integrate(tile: distant, board: board)
        board.place(distant)

        let distantMapping = secondSnapshot.tileFeatures[distant.instance.coordinate] ?? [:]
        let newIDs = Set(distantMapping.values)
        #expect(newIDs.allSatisfy { !existingIDs.contains($0) })
        #expect(newIDs.map { $0.rawValue }.min() ?? 0 > highestExisting)
    }

    @Test("Aggregates lake fish from center connection")
    func aggregatesLakeFishFromCenterConnection() async throws {
        let lakeDefinition = TileDefinition(
            id: "TEST_LAKE_CENTER_FISH",
            deck: .regular,
            edges: [
                .north: .river,
                .south: .river,
                .east: .grass,
                .west: .grass
            ],
            connections: [
                TileConnection(
                    id: 0,
                    from: .north,
                    to: .south,
                    featureType: .riverSegment,
                    slots: [.nCenter, .sCenter],
                    assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
                ),
                TileConnection(
                    id: 1,
                    from: .center,
                    to: .center,
                    featureType: .lake,
                    slots: [],
                    assets: TileAssets(fish: 4, animals: [], mushrooms: 0, menhir: false)
                )
            ],
            hasLake: true
        )

        let tile = BoardTile(
            instance: TileInstance(definitionID: lakeDefinition.id, coordinate: .init(x: 0, y: 0)),
            definition: lakeDefinition
        )

        let manager = TopologyManager()
        let snapshot = await manager.integrate(tile: tile, board: BoardSnapshot())

        let river = try #require(snapshot.features.values.first { $0.type.isRiver })
        let lakeID = try #require(river.terminatingLakes.first)
        let lake = try #require(snapshot.features[lakeID])
        #expect(lake.fish == 4)
    }

    @Test("Lake tile produces a single lake feature, not a duplicate")
    func lakeTileHasSingleLakeFeature() async throws {
        let lakeDefinition = TileDefinition(
            id: "TEST_LAKE_SINGLE",
            deck: .regular,
            edges: [.north: .river, .south: .grass, .east: .grass, .west: .grass],
            connections: [
                TileConnection(
                    id: 0,
                    from: .north,
                    to: .center,
                    featureType: .riverSegment,
                    slots: [.nCenter],
                    assets: TileAssets(fish: 0, animals: [], mushrooms: 0, menhir: false)
                ),
                TileConnection(
                    id: 1,
                    from: .center,
                    to: .center,
                    featureType: .lake,
                    slots: [],
                    assets: TileAssets(fish: 3, animals: [], mushrooms: 0, menhir: false)
                )
            ],
            hasLake: true
        )
        let tile = BoardTile(
            instance: TileInstance(definitionID: lakeDefinition.id, coordinate: .init(x: 0, y: 0)),
            definition: lakeDefinition
        )
        let manager = TopologyManager()
        let snapshot = await manager.integrate(tile: tile, board: BoardSnapshot())

        // Exactly one lake feature (previously two: synthesized + the explicit LAKE connection).
        let lakeFeatures = snapshot.features.values.filter { $0.type == .lake }
        #expect(lakeFeatures.count == 1)
        #expect(lakeFeatures.first?.fish == 3)

        // The LAKE connection resolves to that single lake feature — and it is the same one
        // the river arm terminates into (no orphan feature).
        let lakeConnFeatureID = try #require(snapshot.tileFeatures[.init(x: 0, y: 0)]?[1])
        #expect(snapshot.features[lakeConnFeatureID]?.type == .lake)
        let river = try #require(snapshot.features.values.first { $0.type.isRiver })
        #expect(river.terminatingLakes.first == lakeConnFeatureID)
    }
}
