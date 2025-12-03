import Foundation
import HunterGatherersCore
import HunterGatherersGameLoop
import Relux

extension EntryPoint {
    /// Called on launch - prepares tile data but does NOT start the game.
    /// The game starts when the user presses "Start Game" in the setup sheet.
    @MainActor
    static func prepareGameData() async {
        guard await GameDataLoader.shared.shouldLoad else { return }
        do {
            try await GameDataLoader.shared.loadTileData()
        } catch {
            print("[GameDataLoader] failed: \(error)")
        }
    }

    /// Starts a game with the given player configurations.
    @MainActor
    static func startGame(with playerConfigs: [UI.GameBoard.PlayerConfig]) async {
        do {
            let setup = try await GameDataLoader.shared.makeSetup(players: playerConfigs.map { $0.toPlayer() })
            await actions {
                GameEffect.startGame(setup)
            }
        } catch {
            print("[GameDataLoader] startGame failed: \(error)")
        }
    }

    /// Restarts the game with the current player setup (used for database mode changes).
    @MainActor
    static func restartGame() async {
        do {
            // Reload tile data in case database mode changed
            try await GameDataLoader.shared.reloadTileData()
            let setup = try await GameDataLoader.shared.makeSetup(players: [
                Player(color: .yellow),
                Player(color: .red),
                Player(color: .blue)
            ])
            await actions {
                GameEffect.startGame(setup)
            }
        } catch {
            print("[GameDataLoader] restartGame failed: \(error)")
        }
    }
}

private actor GameDataLoader {
    static let shared = GameDataLoader()

    private var didLoad = false
    private var cachedDefinitions: [TileDefinition]?
    private var cachedDecks: TileDeckSet?

    var shouldLoad: Bool {
        get async {
            guard !didLoad else { return false }
            didLoad = true
            return true
        }
    }

    func loadTileData() async throws {
        let savedMode = UserDefaults.standard.string(forKey: "tileDatabaseMode")
        let mode = savedMode.flatMap(TileDatabaseMode.init(rawValue:)) ?? .new
        let resourceName = mode.filename

        print("[GameDataLoader] Loading DB: \(resourceName)")

        let loader = TileDefinitionLoader(bundle: .main, resourceName: resourceName)
        let startTileID = "START_01"
        let definitions = try await loader.loadDefinitions()

        guard definitions.first(where: { $0.id == startTileID }) != nil else {
            throw TileDataError.missingStartTile
        }

        let decks = try TileDeckBuilder().makeDecks(
            from: definitions,
            startTileID: startTileID
        )

        cachedDefinitions = definitions
        cachedDecks = decks
    }

    func reloadTileData() async throws {
        cachedDefinitions = nil
        cachedDecks = nil
        try await loadTileData()
    }

    func makeSetup(players: [Player]) async throws -> GameSetup {
        guard let definitions = cachedDefinitions, let decks = cachedDecks else {
            try await loadTileData()
            guard let definitions = cachedDefinitions, let decks = cachedDecks else {
                throw TileDataError.missingStartTile
            }
            return GameSetup(
                tileDefinitions: definitions,
                decks: decks,
                players: players
            )
        }

        return GameSetup(
            tileDefinitions: definitions,
            decks: decks,
            players: players
        )
    }
}
