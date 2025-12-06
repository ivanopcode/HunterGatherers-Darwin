import DeviceOrientationAPI
import Foundation
import Relux
import SwiftUIRelux

/// Relux module for device orientation tracking.
/// Register the service separately in IoC and resolve when creating this module.
///
/// Conforms to ObservableProvidingModule to automatically inject the orientation
/// observer into the SwiftUI environment.
public struct OrientationModule: Relux.Module, Relux.ObservableProvidingModule {
    public let states: [any Relux.AnyState]
    public let sagas: [any Relux.Saga]
    private let observer: OrientationObserver

    @MainActor
    public init(
        state: OrientationState,
        saga: OrientationSaga
    ) {
        self.states = [state]
        self.sagas = [saga]
        self.observer = OrientationObserver(state)
    }

    // MARK: - ObservableProvidingModule

    public func makeObservers() -> [AnyObject] {
        [observer]
    }
}
