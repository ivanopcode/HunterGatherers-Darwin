# Add keep-screen-awake setting

## Description
Draft: добавляем в настройки опцию предотвращения затеменения/выключения экрана во время игры. по умолчанию включена.

Goal: while an active game is in progress, keep the device screen awake unless the user disables this behavior.

## Scope
- Add a persisted preference in `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+State.swift` and `HunterGatherers-iOS/App/UI/GameBoard/GameBoardPreferencesStore.swift`
- Add a toggle in the in-game settings UI (gear/debug panel): `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`
- Apply the setting at runtime:
  - iOS: set `UIApplication.shared.isIdleTimerDisabled` while in-game
  - macOS: use an equivalent activity assertion if needed (optional; document behavior)

Out of scope: keeping the screen awake outside gameplay (e.g. setup screen).

## Acceptance Criteria
- The setting exists, is persisted, and defaults to enabled for new installs.
- When enabled and a game is active, the device does not dim/auto-lock due to inactivity.
- When disabled (or when leaving the game back to setup), the app restores the default idle/sleep behavior.
- Manual QA: toggle on/off during a match; background/foreground; verify the idle timer behavior updates accordingly.
