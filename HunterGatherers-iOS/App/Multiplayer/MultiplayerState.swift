import Foundation
import Relux
import SwiftUI
import MultiplayerCore
import HunterGatherersCore

@MainActor
final class MultiplayerState: Relux.HybridState, ObservableObject {
    @Published private(set) var snapshot: MultiplayerSnapshot = .init(
        role: .client,
        connection: .idle,
        sync: .awaitingManifest,
        manifest: nil,
        lobby: nil,
        peers: [],
        localPeerID: nil,
        hostPeerID: nil,
        lastCommittedSeq: 0,
        lastAppliedSeq: 0
    )

    @Published private(set) var lastError: String?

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
        guard let manifest = snapshot.manifest, let localPeerID = snapshot.localPeerID else { return nil }
        return manifest.players.first(where: { $0.peerID == localPeerID })?.playerColor
    }

    func reduce(with action: any Relux.Action) async {
        switch action as? MultiplayerAction {
        case let .setSnapshot(snapshot):
            self.snapshot = snapshot
        case let .setLastError(message):
            lastError = message
        case .none:
            break
        }
    }

    func cleanup() async {
        snapshot = .init(
            role: .client,
            connection: .idle,
            sync: .awaitingManifest,
            manifest: nil,
            lobby: nil,
            peers: [],
            localPeerID: nil,
            hostPeerID: nil,
            lastCommittedSeq: 0,
            lastAppliedSeq: 0
        )
        lastError = nil
    }
}
