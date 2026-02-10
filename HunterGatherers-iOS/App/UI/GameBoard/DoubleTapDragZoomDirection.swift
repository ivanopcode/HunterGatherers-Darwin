import Foundation
import CoreGraphics

extension UI.GameBoard {
    enum DoubleTapDragZoomDirection: Int, CaseIterable, Identifiable, Sendable {
        case appleMaps = 0
        case googleMaps = 1

        var id: Int { rawValue }

        var displayLabel: String {
            switch self {
            case .appleMaps:
                return "Apple Maps (Swipe up = Zoom in)"
            case .googleMaps:
                return "Google Maps (Swipe up = Zoom out)"
            }
        }

        var swipeUpZoomDeltaMultiplier: CGFloat {
            switch self {
            case .appleMaps:
                return 1
            case .googleMaps:
                return -1
            }
        }
    }
}
