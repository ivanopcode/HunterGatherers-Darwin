# Progress — Phase 1 compile-clean on macOS

- Status: done
- Most app-layer sites were already #if canImport(UIKit)-guarded by prior work.
- Fixed: navigationBar modifiers (#if os(iOS)); TurnFeedbackService.openNotificationSettings AppKit/NSWorkspace branch; Color+Platform.swift (14 sites); View+Platform.swift (title-display 4 sites, bottomBar 1 site).
- Result: app-macos BUILD SUCCEEDED; app-ios not regressed.
