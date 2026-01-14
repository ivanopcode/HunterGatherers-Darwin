import Foundation
import GroupActivities

public struct TundraClansSharePlayActivity: GroupActivity, Sendable {
    public static let activityIdentifier = "com.tundraclans.huntergatherers.shareplay"

    public let sessionID: UUID

    public init(sessionID: UUID = UUID()) {
        self.sessionID = sessionID
    }

    public var metadata: GroupActivityMetadata {
        var metadata = GroupActivityMetadata()
        metadata.title = "Tundra Clans"
        metadata.type = .generic
        return metadata
    }
}
