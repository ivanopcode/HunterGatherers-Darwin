import Foundation
import MultiplayerAPI

public struct MultiplayerMatchPersistedState: Codable, Sendable, Equatable {
    public let manifest: SessionManifest
    public var committed: [CommittedCommand]
    public var lastAppliedSeq: Int
    public var lastCommittedSeq: Int

    public init(
        manifest: SessionManifest,
        committed: [CommittedCommand],
        lastAppliedSeq: Int,
        lastCommittedSeq: Int
    ) {
        self.manifest = manifest
        self.committed = committed
        self.lastAppliedSeq = lastAppliedSeq
        self.lastCommittedSeq = lastCommittedSeq
    }
}

public protocol MultiplayerMatchPersisting: Sendable {
    func load(sessionID: UUID) async -> MultiplayerMatchPersistedState?
    func save(_ state: MultiplayerMatchPersistedState) async
    func clear(sessionID: UUID) async
}

