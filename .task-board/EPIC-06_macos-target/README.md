> **Superseded — do not edit.** This epic now lives on the remote board as `EPIC-260907-3fflz8`
> (`macos-target`). The board runs in remote mode against `board.relux.works`, which does not
> read or write these files, so edits here are invisible to `task-board` and to everyone
> else. Read and update it with `task-board q 'get(EPIC-260907-3fflz8)'` and `task-board m`.
> Kept only as the historical record of how this epic was planned.

# macOS Target

## Description
Native SwiftUI + AppKit macOS build of Tundra Clans, sharing the iOS app sources and the
already-macOS-ready dependency/module stack. Adds the macOS app target, ports the UIKit-coupled
app-layer sites, and delivers native Mac UX (window, menu bar, keyboard, pointer).

## Scope
- New `app-macos` application target in `TundraClans.xcodeprojless` (native, not Catalyst).
- Platform-guard the iOS-only app-layer code (`#if os(iOS)` / `canImport(UIKit)` + macOS branches).
- macOS input + animation layer (NSViewRepresentable gestures, display-link equivalent).
- macOS-native UX: resizable window, menu-bar commands, keyboard shortcuts, hover, right-click,
  native Settings scene, window-size-driven layout (replacing iOS orientation idiom).
- macOS verification (package tests on macOS + hosted macOS test target + manual QA matrix).

## Acceptance Criteria
- `xcgen` succeeds; both `app-macos` and `app-ios` build green (no iOS regression).
- Full game flow works on macOS with mouse + trackpad + keyboard.
- SharePlay/multiplayer verified Mac↔Mac and Mac↔iOS.
- Shared sources stay behind `#if` guards; UI stays presentation-only (Relux dispatch in containers).

## Decisions (approved)
- Deployment target: macOS 14 (Sonoma).
- Distribution: dev / local run (App Store / notarization deferred).
- App Group: reuse the same group as iOS (shared saves).
- Settings: native macOS Settings scene (Cmd+,).
