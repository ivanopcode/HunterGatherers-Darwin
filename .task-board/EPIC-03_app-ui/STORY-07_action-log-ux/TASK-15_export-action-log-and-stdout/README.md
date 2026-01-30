# Export logs (minimal + stdout capture)

## Description
Draft: в меню логирования добавить опцию экспортировать лог в виде файла.

Requirements:
1) Minimal export: the same information shown on-screen in the ActionLog UI.
2) Maximal export: capture all stdout/stderr debug output produced during gameplay (especially debug prints) into a file and allow exporting it.

Goal: make it easy to share a reproducible debug bundle from a real device without relying on Xcode console access.

## Scope
- Add export UI entry point (button/menu) near the ActionLog UI:
  - `Modules/ActionLog/Sources/ActionLog/UI/ActionLogView.swift` (or a wrapper UI in app)
- Minimal export format (recommend: plain text or JSONL) generated from `state.logs`.
- Maximal export capture:
  - Add a capture service in the app layer that tees stdout/stderr into an on-disk file (debug-only if necessary).
  - Define capture lifetime (start on match start, stop on match end; bounded size).
- Platform sharing:
  - iOS: `UIActivityViewController` (iOS 15+) to share the exported file.
  - macOS: `NSSharingServicePicker` or equivalent.

Out of scope: remote log upload/server-side diagnostics.

## Acceptance Criteria
- The logging UI exposes an “Export” action with two options: Minimal and Full (stdout/stderr).
- Minimal export produces a file containing at least: timestamp, category, message, detail (if any), related player (if any).
- Full export produces a file containing captured stdout/stderr output for the current match (bounded so it cannot grow unbounded).
- Exported files are written to an appropriate app directory and can be shared via the system share sheet.
- Manual QA: play a short match, generate a few logs, export both formats, verify file contents and that sharing works on iOS and macOS.
