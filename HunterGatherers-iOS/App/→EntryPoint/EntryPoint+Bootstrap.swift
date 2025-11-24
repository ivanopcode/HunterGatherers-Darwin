import Foundation
import HunterGatherersCore
import HunterGatherersGameLoop
import Relux

extension EntryPoint {
    @MainActor
    static func bootstrapDemoGame() async {
        guard await DemoBootstrapper.shared.shouldBootstrap else { return }
        await restartGame()
    }
    
    @MainActor
    static func restartGame() async {
        do {
            let setup = try await DemoBootstrapper.shared.makeSetup()
            await actions {
                GameEffect.startGame(setup)
            }
        } catch {
            print("[DemoBootstrapper] failed: \(error)")
        }
    }
}

private actor DemoBootstrapper {
    static let shared = DemoBootstrapper()
    private var didStart = false

    var shouldBootstrap: Bool {
        get async {
            guard !didStart else { return false }
            didStart = true
            return true
        }
    }

    func makeSetup() async throws -> GameSetup {
        let savedMode = UserDefaults.standard.string(forKey: "tileDatabaseMode")
        let mode = savedMode.flatMap(TileDatabaseMode.init(rawValue:)) ?? .new
        let resourceName = mode.filename
        
        print("[DemoBootstrapper] Loading DB: \(resourceName)")
        
        let loader = TileDefinitionLoader(bundle: .main, resourceName: resourceName)
        let startTileID = "START_01"
        let definitions = try await loader.loadDefinitions()
        // logCountsIfMismatched(definitions) // Disabled for new DB
        guard let startTile = definitions.first(where: { $0.id == startTileID }) else {
            throw TileDataError.missingStartTile
        }

        let decks = try TileDeckBuilder().makeDecks(
            from: definitions,
            startTileID: startTile.id
        )

        let players = [
            Player(color: .yellow),
            Player(color: .red),
            Player(color: .blue)
        ]

        return GameSetup(
            tileDefinitions: definitions,
            decks: decks,
            players: players
        )
    }
}

private extension DemoBootstrapper {
    func logCountsIfMismatched(_ definitions: [TileDefinition]) {
        let expected = TileValidationCounts.standard
        let counts = Dictionary(grouping: definitions, by: \.deck).mapValues(\.count)
        let total = definitions.count
        let problems = [
            expected.total.map { ($0, total) },
        ].compactMap { pair -> String? in
            guard let (exp, act) = pair, exp != act else { return nil }
            return "total expected \(exp) got \(act)"
        }

        let start = counts[.start] ?? 0
        let regular = counts[.regular] ?? 0
        let menhir = counts[.menhir] ?? 0
        var deckIssues: [String] = []
        if let exp = expected.start, exp != start { deckIssues.append("start expected \(exp) got \(start)") }
        if let exp = expected.regular, exp != regular { deckIssues.append("regular expected \(exp) got \(regular)") }
        if let exp = expected.menhir, exp != menhir { deckIssues.append("menhir expected \(exp) got \(menhir)") }

        let allIssues = problems + deckIssues
        if !allIssues.isEmpty {
            print("[Tiles] Warning: counts differ from spec (95 total / start 1 / regular 78 / menhir 16). \(allIssues.joined(separator: "; "))")
        }
    }
}
