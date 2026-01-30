import Foundation
import HunterGatherersCore

/// Persists the local user's preferred lobby identity (name/color) across app launches and sessions.
///
/// The multiplayer lobby is transport-scoped (it resets when leaving a session), but users expect their
/// name and preferred color to carry over between matches and reconnects.
actor LobbyIdentityStore {
    private enum Keys {
        static let displayName = "com.tundraclans.huntergatherers.multiplayer.lobby.displayName"
        static let preferredColor = "com.tundraclans.huntergatherers.multiplayer.lobby.preferredColor"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    init(suiteName: String) {
        self.defaults = UserDefaults(suiteName: suiteName) ?? .standard
    }

    func loadDisplayName() -> String? {
        defaults.string(forKey: Keys.displayName)
    }

    func loadPreferredColor() -> PlayerColor? {
        guard let raw = defaults.string(forKey: Keys.preferredColor) else { return nil }
        return PlayerColor(rawValue: raw)
    }

    func saveDisplayNameIfMeaningful(_ displayName: String) {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        defaults.set(trimmed, forKey: Keys.displayName)
    }

    func savePreferredColorIfPresent(_ color: PlayerColor?) {
        guard let color else { return }
        defaults.set(color.rawValue, forKey: Keys.preferredColor)
    }
}
