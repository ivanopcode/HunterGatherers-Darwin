import Foundation

public struct TileValidationCounts: Sendable, Equatable {
    public static let standard = TileValidationCounts(
        total: 95,
        start: 1,
        regular: 78,
        menhir: 16
    )

    public let total: Int?
    public let start: Int?
    public let regular: Int?
    public let menhir: Int?

    public init(
        total: Int? = nil,
        start: Int? = nil,
        regular: Int? = nil,
        menhir: Int? = nil
    ) {
        self.total = total
        self.start = start
        self.regular = regular
        self.menhir = menhir
    }
}

public enum TileValidationError: Error, LocalizedError, Sendable, Equatable {
    case missingStartTile(TileDefinition.ID)
    case deckCountMismatch(deck: TileDeck, expected: Int, actual: Int)
    case totalCountMismatch(expected: Int, actual: Int)
    case invalidSpecialLogic(TileDefinition.ID, SpecialLogic)

    public var errorDescription: String? {
        switch self {
        case let .missingStartTile(id):
            return "Start tile '\(id)' is missing from the tile definitions."
        case let .deckCountMismatch(deck, expected, actual):
            return "Deck \(deck.rawValue) expected \(expected) tiles but found \(actual)."
        case let .totalCountMismatch(expected, actual):
            return "Expected \(expected) total tiles but found \(actual)."
        case let .invalidSpecialLogic(id, logic):
            return "Tile \(id) has unsupported special logic '\(logic.rawValue)'."
        }
    }
}

public struct TileDefinitionValidator: Sendable {
    private let counts: TileValidationCounts

    public init(counts: TileValidationCounts = .standard) {
        self.counts = counts
    }

    public func validate(
        definitions: [TileDefinition],
        startTileID: TileDefinition.ID
    ) throws {
        if let expectedTotal = counts.total {
            guard definitions.count == expectedTotal else {
                throw TileValidationError.totalCountMismatch(
                    expected: expectedTotal,
                    actual: definitions.count
                )
            }
        }

        let countsByDeck = Dictionary(grouping: definitions, by: \.deck)
            .mapValues(\.count)

        if let expectedStart = counts.start {
            let actual = countsByDeck[.start] ?? 0
            if actual != expectedStart {
                throw TileValidationError.deckCountMismatch(
                    deck: .start,
                    expected: expectedStart,
                    actual: actual
                )
            }
        }

        if let expectedRegular = counts.regular {
            let actual = countsByDeck[.regular] ?? 0
            if actual != expectedRegular {
                throw TileValidationError.deckCountMismatch(
                    deck: .regular,
                    expected: expectedRegular,
                    actual: actual
                )
            }
        }

        if let expectedMenhir = counts.menhir {
            let actual = countsByDeck[.menhir] ?? 0
            if actual != expectedMenhir {
                throw TileValidationError.deckCountMismatch(
                    deck: .menhir,
                    expected: expectedMenhir,
                    actual: actual
                )
            }
        }

        guard definitions.contains(where: { $0.id == startTileID }) else {
            throw TileValidationError.missingStartTile(startTileID)
        }

        for definition in definitions {
            switch definition.special {
            case .none, .logboat, .huntingTrap, .shaman, .wildfire, .pitTrap, .raft, .mushrooms:
                continue
            }
        }
    }
}
