import Foundation
import Relux
import SwiftUI
import MultiplayerCore
import MultiplayerAPI
import HunterGatherersCore

enum MultiplayerTransportSelection: Sendable, Equatable {
    case sharePlay
    case online(roomCode: String)

    var onlineRoomCode: String? {
        guard case let .online(roomCode) = self else { return nil }
        return roomCode
    }
}

@MainActor
final class MultiplayerState: Relux.HybridState, ObservableObject {
    private let localClientID: ClientID

    @Published private(set) var snapshot: MultiplayerSnapshot = .init(
        role: .client,
        connection: .idle,
        sync: .awaitingManifest,
        matchState: .lobby,
        manifest: nil,
        lobby: nil,
        peers: [],
        localPeerID: nil,
        localClientID: "unknown",
        hostClientID: nil,
        lastCommittedSeq: 0,
        lastAppliedSeq: 0
    )

    @Published private(set) var lastError: String?
    @Published private(set) var activeTransport: MultiplayerTransportSelection = .sharePlay

    var isInSession: Bool {
        if case .connected = snapshot.connection { return true }
        return false
    }

    var participantCount: Int {
        switch snapshot.connection {
        case .connected(_, let peers):
            return 1 + peers.count
        case .idle, .connecting, .disconnected:
            return 0
        }
    }

    var localPlayerColor: PlayerColor? {
        guard let manifest = snapshot.manifest else { return nil }
        return manifest.players.first(where: { $0.clientID == snapshot.localClientID })?.playerColor
    }

    init(localClientID: ClientID) {
        self.localClientID = localClientID
        snapshot = .init(
            role: .client,
            connection: .idle,
            sync: .awaitingManifest,
            matchState: .lobby,
            manifest: nil,
            lobby: nil,
            peers: [],
            localPeerID: nil,
            localClientID: localClientID,
            hostClientID: nil,
            lastCommittedSeq: 0,
            lastAppliedSeq: 0
        )
    }

    func reduce(with action: any Relux.Action) async {
        switch action as? MultiplayerAction {
        case let .setSnapshot(snapshot):
            self.snapshot = snapshot
        case let .setLastError(message):
            lastError = message
        case let .setActiveTransport(transport):
            activeTransport = transport
        case .none:
            break
        }
    }

    func cleanup() async {
        snapshot = .init(
            role: .client,
            connection: .idle,
            sync: .awaitingManifest,
            matchState: .lobby,
            manifest: nil,
            lobby: nil,
            peers: [],
            localPeerID: nil,
            localClientID: localClientID,
            hostClientID: nil,
            lastCommittedSeq: 0,
            lastAppliedSeq: 0
        )
        lastError = nil
        activeTransport = .sharePlay
    }
}
