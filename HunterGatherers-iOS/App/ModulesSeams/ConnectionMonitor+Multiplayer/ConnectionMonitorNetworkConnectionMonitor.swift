import Combine
import ConnectionMonitor
import Foundation

actor ConnectionMonitorNetworkConnectionMonitor: NetworkConnectionMonitoring {
    private let state: ConnectionMonitor.State

    init(state: ConnectionMonitor.State) {
        self.state = state
    }

    func statusUpdates() async -> AsyncStream<NetworkConnectionStatus> {
        AsyncStream { continuation in
            let task = Task { @MainActor in
                var didSkipInitialValue = false
                for await status in state.$status.values {
                    // Skip the initial placeholder value emitted immediately on subscription.
                    if !didSkipInitialValue {
                        didSkipInitialValue = true
                        continue
                    }
                    continuation.yield(.init(isConnected: status.connected, isExpensive: status.expensive))
                }
                continuation.finish()
            }

            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }
}
