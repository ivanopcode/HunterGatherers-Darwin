import DeviceOrientationAPI
import Foundation
import Relux

/// Relux module for device orientation tracking.
/// Register the service separately in IoC and resolve when creating this module.
public struct OrientationModule: Relux.Module {
    public let states: [any Relux.AnyState]
    public let sagas: [any Relux.Saga]

    @MainActor
    public init(
        state: OrientationState,
        saga: OrientationSaga
    ) {
        self.states = [state, OrientationRelay(state)]
        self.sagas = [saga]
    }
}
