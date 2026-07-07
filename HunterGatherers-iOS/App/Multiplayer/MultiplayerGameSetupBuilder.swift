import CryptoKit
import Foundation
import HunterGatherersCore
import HunterGatherersGameLoop
import MultiplayerAPI

struct MultiplayerGameSetupBuilder {
    enum BuilderError: Error, LocalizedError {
        case tooManyParticipants(max: Int, actual: Int)
        case localPeerNotInManifest
        case tileDatabaseHashMismatch(expected: String, actual: String)

        var errorDescription: String? {
            switch self {
            case let .tooManyParticipants(max, actual):
                return "Too many participants (\(actual)). Max supported is \(max)."
            case .localPeerNotInManifest:
                return "Local peer is not present in the session manifest."
            case let .tileDatabaseHashMismatch(expected, actual):
                return "Tile database mismatch. Expected \(expected), got \(actual)."
            }
        }
    }

    let bundle: Bundle

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    func currentTileDatabaseResourceName() -> String {
        let savedMode = UserDefaults.standard.string(forKey: "tileDatabaseMode")
        let mode = savedMode.flatMap(TileDatabaseMode.init(rawValue:)) ?? .new
        return mode.filename
    }

    func rulesVersion() -> String {
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        return version ?? "0"
    }

    func makeManifest(
        sessionID: UUID,
        hostClientID: ClientID,
        assignments: [PlayerAssignment],
        tileDatabaseResourceName: String
    ) async throws -> SessionManifest {
        let identity = try tileDatabaseIdentity(resourceName: tileDatabaseResourceName)
        let definitions = try await TileDefinitionLoader(bundle: bundle, resourceName: tileDatabaseResourceName).loadDefinitions()

        let startTileID = "START_01"
        let decks = try TileDeckBuilder().makeDecks(from: definitions, startTileID: startTileID)

        let maxPlayers = PlayerColor.allCases.count
        guard assignments.count <= maxPlayers else {
            throw BuilderError.tooManyParticipants(max: maxPlayers, actual: assignments.count)
        }

        return SessionManifest(
            sessionID: sessionID,
            hostClientID: hostClientID,
            rulesVersion: rulesVersion(),
            tileDatabase: identity,
            startCoordinate: .init(x: 0, y: 0),
            decks: TileDeckSetDTO(
                startTileID: decks.startTileID,
                regularDeck: decks.regularDeck,
                menhirDeck: decks.menhirDeck
            ),
            players: assignments
        )
    }

    func makeSetup(from manifest: SessionManifest, localClientID: ClientID) async throws -> GameSetup {
        // Fail fast if the local client holds no seat in this match (e.g. joined the call after
        // it started). v1 does not support spectators, so the caller must not start a game loop
        // that can never accept input — it returns the player to setup instead.
        guard let localColor = manifest.players.first(where: { $0.clientID == localClientID })?.playerColor else {
            throw BuilderError.localPeerNotInManifest
        }

        let identity = try tileDatabaseIdentity(resourceName: manifest.tileDatabase.resourceName)
        guard identity.sha256 == manifest.tileDatabase.sha256 else {
            throw BuilderError.tileDatabaseHashMismatch(expected: manifest.tileDatabase.sha256, actual: identity.sha256)
        }

        let definitions = try await TileDefinitionLoader(bundle: bundle, resourceName: manifest.tileDatabase.resourceName).loadDefinitions()
        let decks = TileDeckSet(
            startTileID: manifest.decks.startTileID,
            regularDeck: manifest.decks.regularDeck,
            menhirDeck: manifest.decks.menhirDeck
        )

        let players = manifest.players.map { assignment -> Player in
            let controller: PlayerType = (assignment.playerColor == localColor) ? .localHuman : .remoteNetwork
            return Player(color: assignment.playerColor, controller: controller)
        }

        return GameSetup(
            tileDefinitions: definitions,
            decks: decks,
            players: players
        )
    }

    private func tileDatabaseIdentity(resourceName: String) throws -> TileDatabaseIdentity {
        guard let url = bundle.url(forResource: resourceName, withExtension: "json") else {
            throw TileDataError.resourceMissing
        }
        let data = try Data(contentsOf: url)
        let digest = SHA256.hash(data: data)
        let hex = digest.map { String(format: "%02x", $0) }.joined()
        return TileDatabaseIdentity(resourceName: resourceName, sha256: hex)
    }
}
