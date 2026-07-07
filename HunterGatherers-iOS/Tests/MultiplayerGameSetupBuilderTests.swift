import Foundation
import Testing
import MultiplayerAPI
import HunterGatherersCore
@testable import TundraClans

@Suite("Multiplayer game setup builder")
struct MultiplayerGameSetupBuilderTests {
    private func manifest(players: [PlayerAssignment]) -> SessionManifest {
        SessionManifest(
            sessionID: UUID(),
            hostClientID: "host",
            rulesVersion: "test",
            tileDatabase: TileDatabaseIdentity(resourceName: "tile_db_new.json", sha256: "TEST"),
            startCoordinate: .init(x: 0, y: 0),
            decks: TileDeckSetDTO(startTileID: "START_01", regularDeck: [], menhirDeck: []),
            players: players
        )
    }

    @Test("makeSetup throws when the local client holds no seat (late joiner)")
    func throwsForUnseatedLocalClient() async {
        let builder = MultiplayerGameSetupBuilder()
        let manifest = manifest(players: [
            PlayerAssignment(clientID: "host", playerColor: .yellow),
            PlayerAssignment(clientID: "guest", playerColor: .red)
        ])

        do {
            _ = try await builder.makeSetup(from: manifest, localClientID: "stranger")
            Issue.record("Expected makeSetup to throw for an unseated local client.")
        } catch MultiplayerGameSetupBuilder.BuilderError.localPeerNotInManifest {
            // expected
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }
}
