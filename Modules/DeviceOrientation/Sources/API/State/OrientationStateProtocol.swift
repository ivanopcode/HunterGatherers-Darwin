import Combine
import Foundation
import Relux

/// Protocol defining the observable interface for orientation state.
/// Implementations provide the concrete state management while consumers
/// depend only on this protocol through the API module.
///
/// Extends SnapshotProviding to enable generic observer infrastructure.
@MainActor
public protocol OrientationStateProtocol: AnyObject, SnapshotProviding, Sendable where Snapshot == OrientationSnapshot {
    /// Publisher that emits orientation snapshots when state changes.
    /// Provides Combine-based observation in addition to async streams.
    var publisher: AnyPublisher<OrientationSnapshot, Never> { get }
}
