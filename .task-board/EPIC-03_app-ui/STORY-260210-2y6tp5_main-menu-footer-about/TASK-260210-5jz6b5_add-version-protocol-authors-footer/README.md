# Show version + protocol + authors in menu

## Description
Implement the main-menu footer UI that displays app version, multiplayer protocol version, and author credit.

## Scope
Main menu SwiftUI view(s): add a bottom-aligned footer section. Source app version from Bundle info plist; source multiplayer protocol version from multiplayer layer constant (no hard-coded number in the view).

## Acceptance Criteria
- Main menu footer displays: app short version + build number, multiplayer protocol version, and the author credit string.
- Layout is minimalistic and production-looking (uses app typography/colors; not monospaced/debug styling).
- Footer stays pinned near the bottom, with safe-area padding, and does not overlap primary menu controls on small screens.
- Protocol version is read from a single source of truth in multiplayer code (changing the constant updates the UI).
- Works on both iOS and macOS.
