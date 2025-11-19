import Foundation

public protocol TileDefinitionDataSource: Sendable {
    func loadDefinitions() async throws -> [TileDefinition]
}

public protocol TileDefinitionRepository: Sendable {
    func refresh() async throws -> [TileDefinition]
    func definition(for id: TileDefinition.ID) async -> TileDefinition?
}

public protocol DeckBuildingService: Sendable {
    func makeDecks(
        from definitions: [TileDefinition],
        startTileID: TileDefinition.ID
    ) throws -> TileDeckSet
}

public protocol TileRandomizer: Sendable {
    func shuffle<T: MutableCollection & RandomAccessCollection>(_ collection: inout T) where T.Element: Sendable
}

public struct DefaultTileRandomizer: TileRandomizer {
    public init() {}
    public func shuffle<T>(_ collection: inout T) where T : MutableCollection & RandomAccessCollection {
        collection.shuffle()
    }
}
