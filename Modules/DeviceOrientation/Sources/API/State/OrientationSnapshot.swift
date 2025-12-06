import Foundation
import SwiftUI
import SwiftUIRelux

/// Immutable snapshot of the orientation state at a point in time.
/// This is the public contract for what orientation data is available.
public struct OrientationSnapshot: Equatable, Sendable {
    /// The current physical device orientation.
    public let orientation: DeviceOrientation

    /// Whether orientation monitoring is currently active.
    public let isMonitoring: Bool

    /// The rotation angle to apply to UI elements to match device orientation.
    public var rotationAngle: Angle {
        orientation.rotationAngle
    }

    /// Whether the device is currently in a landscape orientation.
    public var isLandscape: Bool {
        orientation.isLandscape
    }

    /// Whether the device is currently in a portrait orientation.
    public var isPortrait: Bool {
        orientation.isPortrait
    }

    /// Whether the device is currently flat.
    public var isFlat: Bool {
        orientation.isFlat
    }

    /// Creates a new orientation snapshot.
    /// - Parameters:
    ///   - orientation: The current device orientation.
    ///   - isMonitoring: Whether monitoring is active.
    public init(orientation: DeviceOrientation, isMonitoring: Bool) {
        self.orientation = orientation
        self.isMonitoring = isMonitoring
    }

    /// Default snapshot with portrait orientation and monitoring disabled.
    public static let initial = OrientationSnapshot(orientation: .portrait, isMonitoring: false)
}

/// Type alias for orientation-specific snapshot observer.
/// Uses the generic SnapshotObserver from swiftui-relux infrastructure.
public typealias OrientationObserver = SnapshotObserver<OrientationSnapshot>
