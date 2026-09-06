import Foundation

/// A visual style for the tile artwork.
///
/// Skins are purely cosmetic: rules, topology, and tile definition IDs are identical
/// across them, so every skin ships one imageset per definition ID under its own
/// asset-catalog namespace. Switching skins never affects gameplay or persisted matches.
///
/// Note: this is deliberately *not* called a "deck" — in this codebase `TileDeckSet`
/// and `TileDefinition.deck` already mean the regular/menhir draw piles.
public enum TileSkin: String, CaseIterable, Identifiable, Sendable {
    case illustrated = "Illustrated"
    case schematic = "Schematic"

    public static let fallback: TileSkin = .illustrated

    public var id: String { rawValue }

    /// Asset-catalog namespace group holding this skin's imagesets.
    public var assetNamespace: String {
        switch self {
        case .illustrated: return "TILES_ILLUSTRATED"
        case .schematic: return "TILES_DEBUG_SVG1"
        }
    }

    /// Asset name for a tile definition rendered in this skin.
    public func imageName(for definitionID: String) -> String {
        "\(assetNamespace)/\(definitionID)"
    }
}
