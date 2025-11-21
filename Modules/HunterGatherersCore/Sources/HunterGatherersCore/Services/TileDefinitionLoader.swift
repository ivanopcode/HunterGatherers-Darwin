import Foundation

public struct TileDatabase: Codable, Sendable {
    public let tiles: [TileDefinition]
}

public enum TileDataError: Error, LocalizedError {
    case resourceMissing
    case invalidFormat(Error)
    case missingStartTile

    public var errorDescription: String? {
        switch self {
        case .resourceMissing: return "Tile database resource is missing"
        case let .invalidFormat(error): return "Tile database could not be decoded: \(error.localizedDescription)"
        case .missingStartTile: return "Tile database does not contain a start tile"
        }
    }
}

public struct TileDefinitionLoader: TileDefinitionDataSource {
    private let dataProvider: @Sendable () throws -> Data

    public init(bundle: Bundle = .main, resourceName: String, extension ext: String = "json") {
        self.dataProvider = {
            guard let url = bundle.url(forResource: resourceName, withExtension: ext) else {
                throw TileDataError.resourceMissing
            }
            return try Data(contentsOf: url)
        }
    }

    public init(data: @escaping @Sendable () throws -> Data) {
        self.dataProvider = data
    }

    public func loadDefinitions() async throws -> [TileDefinition] {
        let data = try dataProvider()
        let decoder = JSONDecoder()
        do {
            let database = try decoder.decode(TileDatabase.self, from: data)
            return database.tiles
        } catch {
            throw TileDataError.invalidFormat(error)
        }
    }

    public func loadDefinitions(
        validatingWith validator: TileDefinitionValidator = .init(),
        startTileID: TileDefinition.ID? = nil
    ) async throws -> [TileDefinition] {
        let definitions = try await loadDefinitions()
        if let startTileID {
            try validator.validate(definitions: definitions, startTileID: startTileID)
        }
        return definitions
    }
}

public enum TileDeckBuilderError: Error, LocalizedError {
    case startTileNotFound

    public var errorDescription: String? {
        switch self {
        case .startTileNotFound: return "Start tile ID could not be located in definitions"
        }
    }
}

public struct TileDeckBuilder: DeckBuildingService {
    private let randomizer: TileRandomizer

    public init(randomizer: TileRandomizer = DefaultTileRandomizer()) {
        self.randomizer = randomizer
    }

    public func makeDecks(
        from definitions: [TileDefinition],
        startTileID: TileDefinition.ID
    ) throws -> TileDeckSet {
        guard definitions.contains(where: { $0.id == startTileID }) else {
            throw TileDeckBuilderError.startTileNotFound
        }

        var regular = definitions
            .filter { $0.deck == .regular }
            .map { $0.id }
        randomizer.shuffle(&regular)

        var menhir = definitions
            .filter { $0.deck == .menhir }
            .map { $0.id }
        randomizer.shuffle(&menhir)

        return TileDeckSet(
            startTileID: startTileID,
            regularDeck: regular,
            menhirDeck: menhir
        )
    }
}
