import Testing
@testable import HunterGatherersCore

/// Regression tests for connections that touch more than one neighbor connection on a
/// shared edge (e.g. a grassland wrapping around a river spring owning both flanking
/// slots). The merge step must join every physically-contacting pair, not just the first.
@Suite("Topology wrap connections")
struct TopologyWrapConnectionTests {
    /// Spring tile: river cap on N_CENTER, grassland wraps around it via N_LEFT + N_RIGHT.
    private let springTile = TileDefinition(
        id: "SPRING",
        deck: .start,
        edges: [.north: .river, .east: .grass, .south: .grass, .west: .grass],
        connections: [
            TileConnection(id: 0, from: .north, to: .north, featureType: .riverSegment, slots: [.nCenter]),
            TileConnection(
                id: 1,
                from: .north,
                to: .north,
                featureType: .grassland,
                slots: [.nLeft, .nRight, .eCenter, .sCenter, .wCenter],
                assets: TileAssets(fish: 0, animals: [.mammoth, .aurochs], mushrooms: 0, menhir: false)
            )
        ]
    )

    /// Straight river: separate grass banks flanking the river on both edges.
    private let riverStraight = TileDefinition(
        id: "RIVER_BANKS",
        deck: .regular,
        edges: [.north: .river, .east: .grass, .south: .river, .west: .grass],
        connections: [
            TileConnection(id: 0, from: .north, to: .south, featureType: .riverSegment, slots: [.nCenter, .sCenter]),
            TileConnection(
                id: 1,
                from: .west,
                to: .west,
                featureType: .grassland,
                slots: [.nLeft, .wCenter, .sRight],
                assets: TileAssets(fish: 0, animals: [.mammoth], mushrooms: 0, menhir: false)
            ),
            TileConnection(
                id: 2,
                from: .east,
                to: .east,
                featureType: .grassland,
                slots: [.nRight, .eCenter, .sLeft]
            )
        ]
    )

    @Test("Both river banks merge into a wrap connection on the existing tile")
    func banksMergeIntoExistingWrap() async throws {
        let manager = TopologyManager()
        var board = BoardSnapshot()

        let spring = TestTiles.boardTile(definition: springTile, coordinate: .init(x: 0, y: 0))
        _ = await manager.integrate(tile: spring, board: board)
        board.place(spring)

        let river = TestTiles.boardTile(definition: riverStraight, coordinate: .init(x: 0, y: 1))
        let snapshot = await manager.integrate(tile: river, board: board)
        board.place(river)

        let grasslands = snapshot.features.values.filter { $0.type == .grassland }
        #expect(grasslands.count == 1)

        let meadow = try #require(grasslands.first)
        #expect(meadow.memberTiles.count == 2)
        // Spring wrap contributes nLeft+nRight (consumed) + eCenter/sCenter/wCenter (open);
        // each bank contributes its south slot (consumed) + nLeft-or-nRight + wCenter/eCenter (open).
        #expect(meadow.openConnectors == 7)
        #expect(meadow.animals.sorted { $0.rawValue < $1.rawValue } == [.aurochs, .mammoth, .mammoth])

        let rivers = snapshot.features.values.filter { $0.type.isRiver }
        #expect(rivers.count == 1)
        #expect(rivers.first?.openConnectors == 1)
    }

    @Test("A wrap connection on the new tile merges with both existing banks")
    func newWrapMergesWithBothBanks() async throws {
        let manager = TopologyManager()
        var board = BoardSnapshot()

        let river = TestTiles.boardTile(definition: riverStraight, coordinate: .init(x: 0, y: 1))
        _ = await manager.integrate(tile: river, board: board)
        board.place(river)

        let spring = TestTiles.boardTile(definition: springTile, coordinate: .init(x: 0, y: 0))
        let snapshot = await manager.integrate(tile: spring, board: board)
        board.place(spring)

        let grasslands = snapshot.features.values.filter { $0.type == .grassland }
        #expect(grasslands.count == 1)

        let meadow = try #require(grasslands.first)
        #expect(meadow.memberTiles.count == 2)
        #expect(meadow.openConnectors == 7)
    }
}
