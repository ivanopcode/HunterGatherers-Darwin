# Task: Implement "Strategic Menhir Bonus" Game Preference

## Context
We are introducing a Game Preference to toggle between "Standard" and "Strategic" rules for the Menhir Bonus Turn.

The current implementation follows the **Standard** rule: simply closing the geometry of a forest with a Menhir grants a bonus turn.

The new **Strategic** (House) rule requires that the forest be "active" or "scorable" to trigger the bonus. Specifically, we want to prevent a player with 0 meeples from placing a tile to close an empty forest just to get a free extra turn.

**The "Strategic" Rule Definition:**
The Menhir Bonus is triggered **IF AND ONLY IF**:
1.  The Forest is occupied (by *any* player, including opponents), **OR**
2.  The Active Player has at least 1 spare meeple in their supply (meaning they *could* have placed a meeple to instant-score it).

**Inverse Case (Bonus Denied):**
The bonus is **denied** only if: The Forest is empty **AND** the Active Player has 0 meeples in supply.

## Scope of Work
1.  **Data Modeling:** Create a `GameRules` configuration object.
2.  **Injection:** Pass rules into `GameSetup`.
3.  **Logic:** Update `GameLoopSaga` to evaluate the condition before triggering the bonus.
4.  **Testing:** Verify the "Denied" scenario and the "Allowed" scenarios (Opponent owned, or Spare meeple available).

---

## Technical Details & Hints

### 1. New Data Structures
Create `Modules/HunterGatherersCore/Sources/HunterGatherersCore/Models/GameRules.swift`:

```swift
public struct GameRules: Sendable, Codable {
    public let menhirBonusRule: MenhirBonusRule
    
    public init(menhirBonusRule: MenhirBonusRule = .always) {
        self.menhirBonusRule = menhirBonusRule
    }
}

public enum MenhirBonusRule: String, Sendable, Codable {
    /// Standard: Closing the geometry always triggers bonus.
    case always 
    
    /// Strategic: Triggers only if Forest is Occupied OR Active Player has spare meeple.
    case strategic 
}
```

### 2. Update `GameSetup`
In `Modules/HunterGatherersCore/GameLoopSources/HunterGatherersGameLoop/Models/GameSetup.swift`:
*   Add `public let rules: GameRules` to the struct and initializer.

### 3. Update `GameLoopSaga`
In `Modules/HunterGatherersCore/GameLoopSources/HunterGatherersGameLoop/Sagas/GameLoopSaga.swift`:
*   Store `private var rules: GameRules` (init in `startGame`).
*   Modify the logic in `scorePendingFeatures`.

**Logic Hint:**
You need to validate the condition *before* setting `menhirTriggered = true`.

```swift
// Pseudo-code for GameLoopSaga check
let isOccupied = !feature.occupants.isEmpty
let hasSpareMeeple = players[activePlayerIndex].inventory.meepleCount > 0

let shouldTrigger: Bool
switch rules.menhirBonusRule {
case .always:
    shouldTrigger = true
case .strategic:
    shouldTrigger = isOccupied || hasSpareMeeple
}

if feature.type == .forest && feature.hasMenhir && shouldTrigger {
    menhirTriggered = true
}
```

---

## Plan & Subtasks

### Subtask 1: Infrastructure
**Scope:**
1.  Add `GameRules` and `MenhirBonusRule` structs.
2.  Update `GameSetup` to include `rules`.
3.  Update `GameLoopSaga` to store `rules` in state.

**Definition of Done:**
*   Project compiles.
*   Existing tests (which will default to `.always`) pass without modification.

### Subtask 2: Logic Implementation
**Scope:**
1.  Locate `scorePendingFeatures` in `GameLoopSaga.swift`.
2.  Implement the conditional check logic derived from `rules.menhirBonusRule`.
3.  Ensure you check `feature.occupants` (not just active player's occupants) and `inventory.meepleCount`.

**Definition of Done:**
*   The code reflects the logic: `Occupied || Spare > 0` for `.strategic` mode.

### Subtask 3: Strategic Rule Tests
**Scope:**
1.  Create `MenhirStrategicRulesTests.swift`.
2.  **Test Case 1 (Denied):**
    *   Rule: `.strategic`.
    *   Scenario: Active Player has 0 meeples. Closes an empty Menhir forest.
    *   Assert: `deckState.isBonusTurn` is `false`.
3.  **Test Case 2 (Allowed - Spare Meeple):**
    *   Rule: `.strategic`.
    *   Scenario: Active Player has 1 meeple. Closes an empty Menhir forest.
    *   Assert: `deckState.isBonusTurn` is `true`.
4.  **Test Case 3 (Allowed - Opponent Occupied):**
    *   Rule: `.strategic`.
    *   Scenario: Active Player has 0 meeples. Closes a Menhir forest occupied by Opponent.
    *   Assert: `deckState.isBonusTurn` is `true`.

**Definition of Done:**
*   All 3 scenarios pass.

---

## Acceptance Criteria
1.  **Default Behavior:** If no rules are specified, the game acts as `.always` (Standard Rules).
2.  **Dead Move Prevention:** In `.strategic` mode, a player with 0 meeples closing an empty forest gets **NO** bonus.
3.  **Opponent Trigger:** In `.strategic` mode, closing an opponent's forest **DOES** grant the bonus (regardless of active player's supply).
4.  **Instant Score Potential:** In `.strategic` mode, having a spare meeple (even if not placed) is sufficient to grant the bonus.
