import DeviceOrientationAPI
import Foundation

#if os(iOS)
import CoreMotion

/// Device orientation service using CMMotionManager accelerometer data.
/// More reliable than UIDevice orientation, works even when device is flat.
public actor CMMotionOrientationService: OrientationServiceProtocol {
    private let motionManager: CMMotionManager
    private let updateInterval: TimeInterval
    private let queue: OperationQueue

    private var continuation: AsyncStream<DeviceOrientation>.Continuation?
    private var lastOrientation: DeviceOrientation = .unknown

    /// Creates a new CMMotionOrientationService.
    /// - Parameter updateInterval: How frequently to check orientation (default 0.2 seconds)
    public init(updateInterval: TimeInterval = 0.2) {
        self.motionManager = CMMotionManager()
        self.updateInterval = updateInterval
        self.queue = OperationQueue()
        self.queue.name = "com.tundraclans.orientation"
        self.queue.maxConcurrentOperationCount = 1
    }

    public func startMonitoring() -> AsyncStream<DeviceOrientation> {
        AsyncStream { [weak self] continuation in
            guard let self else {
                continuation.finish()
                return
            }

            Task {
                await self.setContinuation(continuation)
                await self.beginAccelerometerUpdates()
            }

            continuation.onTermination = { [weak self] _ in
                guard let self else { return }
                Task { await self.stopMonitoring() }
            }
        }
    }

    private func setContinuation(_ cont: AsyncStream<DeviceOrientation>.Continuation) {
        self.continuation = cont
    }

    private func beginAccelerometerUpdates() {
        guard motionManager.isAccelerometerAvailable else {
            continuation?.yield(.unknown)
            return
        }

        motionManager.accelerometerUpdateInterval = updateInterval
        motionManager.startAccelerometerUpdates(to: queue) { [weak self] data, error in
            guard let self, let data = data, error == nil else { return }

            // Calculate orientation synchronously in callback
            let x = data.acceleration.x
            let y = data.acceleration.y
            let z = data.acceleration.z
            let orientation = Self.calculateOrientationStatic(x: x, y: y, z: z)

            Task { [orientation] in
                await self.processOrientationChange(orientation)
            }
        }
    }

    private func processOrientationChange(_ orientation: DeviceOrientation) {
        if orientation != lastOrientation {
            lastOrientation = orientation
            continuation?.yield(orientation)
        }
    }

    public func stopMonitoring() {
        motionManager.stopAccelerometerUpdates()
        continuation?.finish()
        continuation = nil
    }

    public var currentOrientation: DeviceOrientation {
        lastOrientation
    }

    /// Calculates device orientation from accelerometer data.
    private static func calculateOrientationStatic(x: Double, y: Double, z: Double) -> DeviceOrientation {
        let threshold = 0.55

        if abs(z) > 0.85 {
            return z > 0 ? .faceDown : .faceUp
        }

        let absX = abs(x)
        let absY = abs(y)

        if absX > absY {
            if absX > threshold {
                return x > 0 ? .landscapeRight : .landscapeLeft
            }
        } else {
            if absY > threshold {
                return y > 0 ? .portraitUpsideDown : .portrait
            }
        }

        return .portrait
    }
}

#else

/// Stub implementation for macOS where CMMotionManager is unavailable.
public actor CMMotionOrientationService: OrientationServiceProtocol {
    public init(updateInterval: TimeInterval = 0.2) {}

    public func startMonitoring() -> AsyncStream<DeviceOrientation> {
        AsyncStream { continuation in
            continuation.yield(.portrait)
        }
    }

    public func stopMonitoring() {}

    public var currentOrientation: DeviceOrientation { .portrait }
}

#endif
