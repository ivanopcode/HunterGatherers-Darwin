import Foundation
import HunterGatherersCore
import HunterGatherersGameLoop
import Relux

extension EntryPoint {
    @MainActor
    static func bootstrapDemoGame() async {
        guard await DemoBootstrapper.shared.shouldBootstrap else { return }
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
        let loader = TileDefinitionLoader(bundle: .main, resourceName: "tile_db")
        let definitions = try await loader.loadDefinitions()
        guard let startTile = definitions.first(where: { $0.deck == .start }) else {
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
