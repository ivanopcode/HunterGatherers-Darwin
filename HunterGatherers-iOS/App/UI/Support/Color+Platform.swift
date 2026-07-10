import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Cross-platform equivalents of the UIKit semantic backdrop colors used throughout the UI.
///
/// `UIColor.systemBackground` / `.secondarySystemBackground` don't exist on macOS, so these map to
/// the closest AppKit system colors. Call sites use these (e.g. `Color.appSystemBackground`) instead
/// of the UIKit-only `Color(.systemBackground)` so the same view code compiles on both platforms.
extension Color {
    /// Primary window/content backdrop (`UIColor.systemBackground` / `NSColor.windowBackgroundColor`).
    static var appSystemBackground: Color {
        #if canImport(UIKit)
        Color(UIColor.systemBackground)
        #elseif canImport(AppKit)
        Color(NSColor.windowBackgroundColor)
        #else
        Color.clear
        #endif
    }

    /// Slightly inset secondary backdrop, e.g. behind cards/rows
    /// (`UIColor.secondarySystemBackground` / `NSColor.underPageBackgroundColor`).
    static var appSecondarySystemBackground: Color {
        #if canImport(UIKit)
        Color(UIColor.secondarySystemBackground)
        #elseif canImport(AppKit)
        Color(NSColor.underPageBackgroundColor)
        #else
        Color.gray.opacity(0.12)
        #endif
    }
}
