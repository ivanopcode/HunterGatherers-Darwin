import Foundation

struct NetworkConnectionStatus: Sendable, Equatable {
    let isConnected: Bool
    let isExpensive: Bool
}

protocol NetworkConnectionMonitoring: Sendable {
    func statusUpdates() async -> AsyncStream<NetworkConnectionStatus>
}
