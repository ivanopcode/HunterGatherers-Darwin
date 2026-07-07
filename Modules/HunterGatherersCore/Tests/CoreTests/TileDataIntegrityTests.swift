import Testing
@testable import HunterGatherersCore

/// Data-integrity invariants for the tile database. These guard defects that placement
/// validation (which only compares edge terrain) cannot catch — e.g. an all-forest tile
/// whose forest connection omits some edges, so forests attaching there never merge or close.
@Suite("Tile data integrity")
struct TileDataIntegrityTests {
    @Test("Every non-center edge terrain is covered by a connection that can merge on it")
    func everyEdgeTerrainIsCoveredByAConnection() throws {
        let tiles = try TileDatabaseLoader.load()
        var defects: [String] = []

        for tile in tiles {
            for direction in Direction.cardinals {
                guard let terrain = tile.edges[direction] else { continue }
                let matchesTerrain: (TileConnection) -> Bool
                switch terrain {
                case .forest: matchesTerrain = { $0.featureType == .forest }
                case .river: matchesTerrain = { $0.featureType.isRiver }
                case .grass: matchesTerrain = { $0.featureType == .grassland }
                }

                let covered = tile.connections.contains { connection in
                    matchesTerrain(connection) && connection.connectionDirections.contains(direction)
                }
                if !covered {
                    defects.append("\(tile.id): \(direction) edge is \(terrain.rawValue) but no matching connection covers it")
                }
            }
        }

        #expect(defects.isEmpty, "Edge-coverage defects found: \(defects.joined(separator: " | "))")
    }
}
