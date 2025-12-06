import DeviceOrientationAPI
import Foundation
import Relux

/// Saga that manages device orientation monitoring.
/// Subscribes to orientation service events and dispatches state updates.
public actor OrientationSaga: Relux.Saga {
    private let service: any OrientationServiceProtocol
    private var monitoringTask: Task<Void, Never>?
    private var _injectedDispatcher: Relux.Dispatcher?

    /// Creates an OrientationSaga with the specified orientation service.
    /// - Parameter service: The orientation service to use for monitoring.
    public init(service: any OrientationServiceProtocol) {
        self.service = service
    }

    /// Inject a dispatcher for testing purposes.
    public func injectDispatcher(_ dispatcher: Relux.Dispatcher) {
        self._injectedDispatcher = dispatcher
    }

    public var dispatcher: Relux.Dispatcher {
        get async {
            if let d = _injectedDispatcher { return d }
            return await Relux.shared.dispatcher
        }
    }

    public func apply(_ effect: any Relux.Effect) async {
        guard let effect = effect as? OrientationEffect else { return }
        switch effect {
        case .startMonitoring:
            await startMonitoring()
        case .stopMonitoring:
            await stopMonitoring()
        }
    }

    private func startMonitoring() async {
        monitoringTask?.cancel()

        let dispatcher = await self.dispatcher

        await dispatcher.actions {
            OrientationAction.setMonitoringActive(true)
        }

        let stream = await service.startMonitoring()

        monitoringTask = Task {
            for await orientation in stream {
                guard !Task.isCancelled else { break }
                await dispatcher.actions {
                    OrientationAction.orientationChanged(orientation)
                }
            }
        }
    }

    private func stopMonitoring() async {
        monitoringTask?.cancel()
        monitoringTask = nil
        await service.stopMonitoring()

        let dispatcher = await self.dispatcher
        await dispatcher.actions {
            OrientationAction.setMonitoringActive(false)
        }
    }
}
