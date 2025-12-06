// DeviceOrientationAPI Module
// Public contract for orientation functionality.
//
// This module contains:
// - DeviceOrientation (enum): Physical orientation values
// - OrientationSnapshot: Immutable state snapshot (conforms to Relux.StateSnapshot)
// - OrientationStateProtocol: Observable state interface (extends SnapshotProviding)
// - OrientationServiceProtocol: Orientation detection service interface
// - OrientationAction: State mutation actions
// - OrientationEffect: Saga trigger effects
// - OrientationRelay: SwiftUI state relay (typealias to Relux.UI.StateRelay<OrientationSnapshot>)
//
// Consumers should depend on this module only.
// The Impl module should only be imported at the composition root.

@_exported import struct SwiftUI.Angle
