import Foundation
import SwiftUI

/// Represents the physical orientation of the device based on accelerometer data.
/// This is independent of the app's interface orientation.
public enum DeviceOrientation: String, Sendable, Equatable, Hashable, CaseIterable {
    case portrait
    case portraitUpsideDown
    case landscapeLeft
    case landscapeRight
    case faceUp
    case faceDown
    case unknown

    /// The rotation angle needed to rotate UI elements to match device orientation.
    /// When the app is locked to portrait, use this to rotate elements.
    public var rotationAngle: Angle {
        switch self {
        case .portrait, .faceUp, .faceDown, .unknown:
            return .zero
        case .portraitUpsideDown:
            return .degrees(180)
        case .landscapeLeft:
            return .degrees(90)
        case .landscapeRight:
            return .degrees(-90)
        }
    }

    /// Whether the device is in a landscape orientation.
    public var isLandscape: Bool {
        self == .landscapeLeft || self == .landscapeRight
    }

    /// Whether the device is in a portrait orientation.
    public var isPortrait: Bool {
        self == .portrait || self == .portraitUpsideDown
    }

    /// Whether the device is flat (face up or face down).
    public var isFlat: Bool {
        self == .faceUp || self == .faceDown
    }
}
