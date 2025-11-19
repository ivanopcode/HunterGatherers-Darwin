import Testing
import Foundation
@testable import HunterGatherersCore

@Suite("Feature type decoding")
struct FeatureTypeDecodingTests {
    @Test
    func treatsGrassAliasAsGrassland() throws {
        let json = """
        {"id": 0, "from": "N", "to": "S", "type": "GRASS"}
        """
        let connection = try JSONDecoder().decode(TileConnection.self, from: Data(json.utf8))
        #expect(connection.featureType == FeatureType.grassland)
    }
}
