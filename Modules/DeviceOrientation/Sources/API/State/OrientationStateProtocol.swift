import Combine
import Foundation

/// Protocol defining the observable interface for orientation state.
/// Implementations provide the concrete state management while consumers
/// depend only on this protocol through the API module.
@MainActor
public protocol OrientationStateProtocol: AnyObject, Sendable {
    /// The current snapshot of orientation state.
    var current: OrientationSnapshot { get }

    /// Publisher that emits orientation snapshots when state changes.
    /// Provides Combine-based observation in addition to async streams.
    var publisher: AnyPublisher<OrientationSnapshot, Never> { get }

    /// Async stream of snapshots for async/await consumption.
    var snapshots: AsyncStream<OrientationSnapshot> { get }
}
