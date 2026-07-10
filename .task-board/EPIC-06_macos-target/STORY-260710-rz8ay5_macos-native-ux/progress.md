# Progress — Phase 3 macOS-native UX

- Status: in_progress
- DONE: window sizing (min 820x540, default 1200x800, resizable), menu bar via .commands, sidebar toggle (View menu + ⌘⌥S) shared with Container via @AppStorage("macSidebarVisible").
- DONE (prior): collapsible left sidebar replacing the bottom sheet.
- DEFERRED: in-game action keyboard shortcuts / Game menu. Blocker is architectural, not external — in-hand rotate/confirm are VIEW-LOCAL state (GameBoardView.stagedDraftQuarterTurns), not Relux effects, so they need FocusedValue plumbing to reach app-level commands. Own task next.
- TODO: hover highlight, right-click placement, native Settings scene.
