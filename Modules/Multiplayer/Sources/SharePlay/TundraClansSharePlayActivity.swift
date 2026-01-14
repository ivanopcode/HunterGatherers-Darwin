import Foundation
import GroupActivities

/// SharePlay `GroupActivity` for Tundra Clans.
///
/// This activity is used only to create/join a SharePlay `GroupSession` via FaceTime (or the system share sheet).
/// It is **not** the same as the multiplayer match session ID used by `SessionManifest.sessionID`.
public struct TundraClansSharePlayActivity: GroupActivity, Sendable {
    /// Unique identifier for the SharePlay activity type.
    public static let activityIdentifier = "com.tundraclans.huntergatherers.shareplay"

    /// Identifier carried in the SharePlay activity.
    ///
    /// This value may be used by the app to keep the system share sheet/activation flow stable across UI lifecycles.
    public let sessionID: UUID

    /// Creates a SharePlay activity.
    public init(sessionID: UUID = UUID()) {
        self.sessionID = sessionID
    }

    /// User-visible metadata shown by the system in SharePlay UI.
    public var metadata: GroupActivityMetadata {
        var metadata = GroupActivityMetadata()
        metadata.title = "Tundra Clans"
        metadata.type = .generic
        return metadata
    }
}
