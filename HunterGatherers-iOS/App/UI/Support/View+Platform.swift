import SwiftUI

/// Platform-neutral navigation-title display mode. Mirrors the iOS
/// `NavigationBarItem.TitleDisplayMode` cases (that type is unavailable on macOS).
enum PlatformTitleDisplayMode {
    case automatic
    case inline
    case large
}

extension View {
    /// Applies `navigationBarTitleDisplayMode` on iOS; a no-op on macOS, where there is no
    /// navigation bar and titles are rendered in the window chrome instead.
    @ViewBuilder
    func platformNavigationBarTitleDisplayMode(_ mode: PlatformTitleDisplayMode) -> some View {
        #if os(iOS)
        switch mode {
        case .automatic:
            self.navigationBarTitleDisplayMode(.automatic)
        case .inline:
            self.navigationBarTitleDisplayMode(.inline)
        case .large:
            self.navigationBarTitleDisplayMode(.large)
        }
        #else
        self
        #endif
    }
}
