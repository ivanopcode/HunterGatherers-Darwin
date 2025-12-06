import Relux

/// Effects that trigger orientation-related side effects in the saga.
/// Dispatch these to start/stop orientation monitoring.
public enum OrientationEffect: Relux.Effect {
    /// Start monitoring device orientation.
    case startMonitoring

    /// Stop monitoring device orientation.
    case stopMonitoring
}
