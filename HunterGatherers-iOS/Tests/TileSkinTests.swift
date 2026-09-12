import Foundation
import Testing
import UIKit
@testable import TundraClans

/// Guards the one failure mode a skin can have: an imageset that is missing or misnamed
/// renders as an empty tile at runtime with no error anywhere.
struct TileSkinTests {
    @Test
    func rasterIsTheDefaultSkin() {
        #expect(TileSkin.fallback == .raster)
        #expect(TileSkin.allCases.first == .raster)
    }

    @Test
    func skinNamespacesAreDistinct() {
        let namespaces = Set(TileSkin.allCases.map(\.assetNamespace))
        #expect(namespaces.count == TileSkin.allCases.count)
    }

    @Test
    func imageNameIsNamespaced() {
        #expect(TileSkin.illustrated.imageName(for: "START_01") == "TILES_ILLUSTRATED/START_01")
        #expect(TileSkin.schematic.imageName(for: "START_01") == "TILES_DEBUG_SVG1/START_01")
    }

    @Test
    func rasterResolutionCoversDisplayedPixels() {
        for (pixels, resolution) in [(72.0, 384), (384, 384), (385, 768), (768, 768), (769, 1152), (1152, 1152)] {
            #expect(TileSkin.raster.imageName(for: "START_01", pixelSize: pixels) == "TILES_RASTER/START_01_\(resolution)")
        }
    }

    @Test(arguments: [384, 768, 1152])
    func rasterImagesHaveExpectedPixelDimensions(resolution: Int) throws {
        for id in try Self.tileDefinitionIDs() {
            let name = TileSkin.raster.imageName(for: id, pixelSize: Double(resolution))
            let image = try #require(UIImage(named: name), "Missing raster asset: \(name)")
            let bitmap = try #require(image.cgImage, "Raster asset must be a bitmap: \(name)")
            #expect(bitmap.width == resolution)
            #expect(bitmap.height == resolution)
        }
    }

    @Test(arguments: TileSkin.allCases)
    func skinShipsAnImageForEveryTileDefinition(skin: TileSkin) throws {
        let definitionIDs = try Self.tileDefinitionIDs()
        #expect(definitionIDs.count == 97)

        let missing = definitionIDs
            .filter { UIImage(named: skin.imageName(for: $0)) == nil }
            .sorted()

        #expect(missing.isEmpty, "\(skin.rawValue) is missing artwork for: \(missing.joined(separator: ", "))")
    }

    /// Reads the shipped tile database rather than the asset catalog, so a skin that is
    /// merely *consistent with itself* still fails when the database gains a tile.
    private static func tileDefinitionIDs() throws -> [String] {
        let url = try #require(
            Bundle.main.url(forResource: TileDatabaseMode.new.filename, withExtension: "json"),
            "tile database resource is missing from the app bundle"
        )
        let payload = try JSONDecoder().decode(TileDatabasePayload.self, from: Data(contentsOf: url))
        return payload.tiles.map(\.id)
    }

    private struct TileDatabasePayload: Decodable {
        struct Entry: Decodable { let id: String }
        let tiles: [Entry]
    }
}
