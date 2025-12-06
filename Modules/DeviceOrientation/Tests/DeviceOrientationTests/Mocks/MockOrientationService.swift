import DeviceOrientationAPI
import Foundation

/// Mock orientation service for testing.
public actor MockOrientationService: OrientationServiceProtocol {
    public var orientationsToEmit: [DeviceOrientation] = []
    public private(set) var startMonitoringCallCount = 0
    public private(set) var stopMonitoringCallCount = 0
    public private(set) var _currentOrientation: DeviceOrientation = .portrait

    private var continuation: AsyncStream<DeviceOrientation>.Continuation?

    public init() {}

    public func configure(orientations: [DeviceOrientation]) {
        self.orientationsToEmit = orientations
    }

    public func startMonitoring() -> AsyncStream<DeviceOrientation> {
        startMonitoringCallCount += 1

        return AsyncStream { continuation in
            self.continuation = continuation

            // Emit configured orientations
            for orientation in self.orientationsToEmit {
                self._currentOrientation = orientation
                continuation.yield(orientation)
            }
        }
    }

    public func stopMonitoring() {
        stopMonitoringCallCount += 1
        continuation?.finish()
        continuation = nil
    }

    public var currentOrientation: DeviceOrientation {
        _currentOrientation
    }

    /// Manually emit an orientation change for testing.
    public func emit(_ orientation: DeviceOrientation) {
        _currentOrientation = orientation
        continuation?.yield(orientation)
    }

    /// Finish the stream.
    public func finishStream() {
        continuation?.finish()
    }
}
