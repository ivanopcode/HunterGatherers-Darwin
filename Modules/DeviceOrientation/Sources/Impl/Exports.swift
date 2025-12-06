// DeviceOrientation Implementation Module
// Concrete implementations of orientation functionality.
//
// This module contains:
// - OrientationState: Concrete HybridState implementing OrientationStateProtocol
// - CMMotionOrientationService: Accelerometer-based orientation detection
// - OrientationSaga: Effect handler for orientation monitoring
// - OrientationModule: Relux module for registration
//
// This module should only be imported at the composition root (App target).
// Feature modules should depend only on DeviceOrientationAPI.

// Re-export API module for convenience at composition root
@_exported import DeviceOrientationAPI
