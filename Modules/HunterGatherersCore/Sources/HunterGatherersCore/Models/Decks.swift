import Foundation

public struct TileDeckSet: Codable, Sendable {
    public let startTileID: TileDefinition.ID
    public var regularDeck: [TileDefinition.ID]
    public var menhirDeck: [TileDefinition.ID]

    public init(startTileID: TileDefinition.ID, regularDeck: [TileDefinition.ID], menhirDeck: [TileDefinition.ID]) {
        self.startTileID = startTileID
        self.regularDeck = regularDeck
        self.menhirDeck = menhirDeck
    }
}
