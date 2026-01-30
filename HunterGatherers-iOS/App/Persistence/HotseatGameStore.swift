import Foundation
import HunterGatherersGameLoop

actor HotseatGameStore {
    private enum Keys {
        static let hotseatSave = "com.tundraclans.huntergatherers.hotseat.save"
    }

    static let shared = HotseatGameStore()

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

    func hasSave() -> Bool {
        defaults.data(forKey: Keys.hotseatSave) != nil
    }

    func load() -> HotseatSave? {
        guard let data = defaults.data(forKey: Keys.hotseatSave) else { return nil }
        return try? decoder.decode(HotseatSave.self, from: data)
    }

    func save(_ save: HotseatSave) {
        guard let data = try? encoder.encode(save) else { return }
        defaults.set(data, forKey: Keys.hotseatSave)
    }

    func clear() {
        defaults.removeObject(forKey: Keys.hotseatSave)
    }

    func startNewGame(setup: GameSetup) {
        save(.init(setup: setup, moves: []))
    }

    func appendMove(_ move: HotseatMove) {
        guard var current = load() else { return }
        current.moves.append(move)
        switch move {
        case .placeMeeple, .placeHut, .passMeepleAction:
            current.undoLowerBound = current.moves.count
        case .setDraftRotation, .placeTile, .returnMeeple:
            break
        }
        save(current)
    }

    @discardableResult
    func popLastMove() -> HotseatSave? {
        guard var current = load(), current.moves.count > current.undoLowerBound else { return nil }
        current.moves.removeLast()
        save(current)
        return current
    }
}
