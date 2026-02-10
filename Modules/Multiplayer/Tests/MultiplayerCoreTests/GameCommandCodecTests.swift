import Foundation
import Testing
import HunterGatherersCore
import MultiplayerAPI
@testable import MultiplayerCore

@Suite("Game command codec")
struct GameCommandCodecTests {
    @Test
    func encodesAndDecodesRotateCommittedTile() throws {
        let command: GameCommand = .rotateCommittedTile(coordinate: .init(x: 2, y: -3), rotation: .degrees270)

        let data = try JSONEncoder().encode(command)
        let decoded = try JSONDecoder().decode(GameCommand.self, from: data)

        #expect(decoded == command)
    }

    @Test
    func encodesAndDecodesUndoCommittedTilePlacement() throws {
        let command: GameCommand = .undoCommittedTilePlacement(coordinate: .init(x: -1, y: 5))

        let data = try JSONEncoder().encode(command)
        let decoded = try JSONDecoder().decode(GameCommand.self, from: data)

        #expect(decoded == command)
    }

    @Test
    func persistsAndRestoresCommittedCommandsWithRotateUndo() throws {
        let sessionID = UUID()
        let tileDB = TileDatabaseIdentity(resourceName: "tile_db_new.json", sha256: "TEST_SHA")
        let decks = TileDeckSetDTO(startTileID: "START_01", regularDeck: ["T1"], menhirDeck: [])
        let manifest = SessionManifest(
            sessionID: sessionID,
            hostClientID: "hostClient",
            rulesVersion: "TEST_RULES",
            tileDatabase: tileDB,
            startCoordinate: .init(x: 0, y: 0),
            decks: decks,
            players: [
                PlayerAssignment(clientID: "hostClient", playerColor: .yellow),
                PlayerAssignment(clientID: "clientClient", playerColor: .red)
            ]
        )

        let committed: [CommittedCommand] = [
            CommittedCommand(
                seq: 1,
                commandID: UUID(),
                command: .rotateCommittedTile(coordinate: .init(x: 0, y: 1), rotation: .degrees90)
            ),
            CommittedCommand(
                seq: 2,
                commandID: UUID(),
                command: .undoCommittedTilePlacement(coordinate: .init(x: 0, y: 1))
            )
        ]

        let persisted = MultiplayerMatchPersistedState(
            manifest: manifest,
            committed: committed,
            lastAppliedSeq: 0,
            lastCommittedSeq: 2
        )

        let data = try JSONEncoder().encode(persisted)
        let decoded = try JSONDecoder().decode(MultiplayerMatchPersistedState.self, from: data)

        #expect(decoded == persisted)
    }
}

