import Foundation
import MultiplayerCore

actor MultiplayerMatchStore: MultiplayerMatchPersisting {
    private enum Keys {
        static let match = "com.tundraclans.huntergatherers.multiplayer.match"
    }

    static let shared = MultiplayerMatchStore()

    private let defaults: UserDefaults
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        self.encoder = encoder

        self.decoder = JSONDecoder()
    }

    init(suiteName: String) {
        self.defaults = UserDefaults(suiteName: suiteName) ?? .standard

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        self.encoder = encoder

        self.decoder = JSONDecoder()
    }

    func load(sessionID: UUID) async -> MultiplayerMatchPersistedState? {
        guard let current = loadLatest(), current.manifest.sessionID == sessionID else { return nil }
        return current
    }

    func save(_ state: MultiplayerMatchPersistedState) async {
        guard let data = try? encoder.encode(state) else { return }
        defaults.set(data, forKey: Keys.match)
    }

    func clear(sessionID: UUID) async {
        guard let current = loadLatest(), current.manifest.sessionID == sessionID else { return }
        defaults.removeObject(forKey: Keys.match)
    }

    private func loadLatest() -> MultiplayerMatchPersistedState? {
        guard let data = defaults.data(forKey: Keys.match) else { return nil }
        return try? decoder.decode(MultiplayerMatchPersistedState.self, from: data)
    }
}
