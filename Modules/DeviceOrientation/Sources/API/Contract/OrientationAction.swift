import Relux

/// Actions that mutate the orientation state.
/// These are the only way to change orientation state through the reducer.
public enum OrientationAction: Relux.Action {
    /// Update the current device orientation.
    case orientationChanged(DeviceOrientation)

    /// Set monitoring active state.
    case setMonitoringActive(Bool)
}
