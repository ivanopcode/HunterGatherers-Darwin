import Foundation

/// Protocol for device orientation detection services.
/// Implementations can use different mechanisms (CMMotionManager, UIDevice, etc.)
public protocol OrientationServiceProtocol: Actor {
    /// Start monitoring device orientation changes.
    /// Returns an AsyncStream of orientation updates.
    func startMonitoring() -> AsyncStream<DeviceOrientation>

    /// Stop monitoring device orientation changes.
    func stopMonitoring()

    /// The current device orientation.
    var currentOrientation: DeviceOrientation { get }
}
