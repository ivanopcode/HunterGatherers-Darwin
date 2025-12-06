@preconcurrency import Combine
import DeviceOrientationAPI
import Foundation
import Relux
import SwiftUI

/// Concrete implementation of orientation state.
/// Manages orientation data and conforms to both Relux.HybridState and OrientationStateProtocol.
@MainActor
public final class OrientationState: Relux.HybridState, OrientationStateProtocol, ObservableObject {
    /// The current physical device orientation.
    @Published private var _orientation: DeviceOrientation = .portrait

    /// Whether orientation monitoring is currently active.
    @Published private var _isMonitoring: Bool = false

    // MARK: - OrientationStateProtocol

    /// The current snapshot of orientation state.
    public var current: OrientationSnapshot {
        OrientationSnapshot(orientation: _orientation, isMonitoring: _isMonitoring)
    }

    /// Publisher that emits orientation snapshots when state changes.
    public var publisher: AnyPublisher<OrientationSnapshot, Never> {
        $_orientation
            .combineLatest($_isMonitoring)
            .map { OrientationSnapshot(orientation: $0, isMonitoring: $1) }
            .removeDuplicates()
            .eraseToAnyPublisher()
    }

    /// Async stream of orientation snapshots for async/await consumption.
    public var snapshots: AsyncStream<OrientationSnapshot> {
        AsyncStream { continuation in
            let cancellable = self.publisher.sink { snapshot in
                continuation.yield(snapshot)
            }

            continuation.onTermination = { _ in
                cancellable.cancel()
            }
        }
    }

    // MARK: - Lifecycle

    public init() {}

    // MARK: - Relux.HybridState

    public func reduce(with action: any Relux.Action) async {
        switch action as? OrientationAction {
        case let .orientationChanged(newOrientation):
            _orientation = newOrientation
        case let .setMonitoringActive(active):
            _isMonitoring = active
        case .none:
            break
        }
    }

    public func cleanup() async {
        _orientation = .portrait
        _isMonitoring = false
    }
}
