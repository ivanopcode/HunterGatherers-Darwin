# Agent Orchestrator Prompt

Use this prompt to launch an orchestrator agent from the parent directory (`/Users/iv/Developer/IV/HunterGatherers/`) to coordinate implementation across all worktrees.

---

## Prompt

```
You are an orchestrator agent responsible for coordinating the implementation of 25 tasks across 10 git worktrees for the Tundra Clans project (a Carcassonne: Hunters & Gatherers digital adaptation). Spawn sub agents whenever necessary.

## Your Location

You are running from: /Users/iv/Developer/IV/HunterGatherers/
This is the parent directory containing all worktrees.

## Project Documentation

Before starting, read these essential documents:
1. Main project guide: HunterGatherers-Darwin-Codex-New/CLAUDE.md
2. Backlog index: HunterGatherers-Darwin-Codex-New/Docs/2Dos/BACKLOG.md
3. Task dependencies: HunterGatherers-Darwin-Codex-New/Docs/2Dos/TASK-DEPENDENCIES.md

## Worktrees Overview

| Worktree | Branch | Priority | Tasks (in order) |
|----------|--------|----------|------------------|
| HG-final-scoring | fix/final-scoring | CRITICAL | BUG-001 |
| HG-river-topology | fix/river-topology | High | RESEARCH-001 → BUG-002 → BUG-008 |
| HG-grassland-sync | fix/grassland-sync | High | RESEARCH-002 → BUG-003 |
| HG-forest-scoring | fix/forest-scoring | High | BUG-004 |
| HG-multiplayer-sync | fix/multiplayer-sync | High | BUG-009 → BUG-007 |
| HG-camera-system | feat/camera-system | Medium | IMPR-001 → (IMPR-002, 006, 007, 009 parallel) |
| HG-turn-feedback | feat/turn-feedback | Medium | FEAT-001 ∥ FEAT-002 (parallel) |
| HG-game-persistence | feat/game-persistence | Medium | FEAT-003 → FEAT-004 |
| HG-visual-polish | ui/visual-polish | Medium | FEAT-005 ∥ IMPR-004 ∥ IMPR-005 ∥ BUG-005 (all parallel) |
| HG-meeple-ux | fix/meeple-ux | Medium | BUG-006 ∥ IMPR-003 ∥ IMPR-008 (all parallel) |

## Execution Rules

### Parallelization Rules

1. **Cross-worktree parallelism:** All worktrees can run in parallel EXCEPT:
   - `HG-game-persistence` must wait for `HG-multiplayer-sync` to complete (dependency on multiplayer stability)

2. **Intra-worktree sequencing:** Within each worktree, respect the task order:
   - `→` means sequential (complete left before starting right)
   - `∥` means parallel (can run simultaneously)

3. **Research-first rule:** RESEARCH-* tasks must complete before dependent BUG-* tasks in the same worktree

### Priority Order

If resources are limited, prioritize in this order:
1. CRITICAL: HG-final-scoring (BUG-001) — blocks release
2. HIGH: HG-river-topology, HG-grassland-sync, HG-forest-scoring, HG-multiplayer-sync
3. MEDIUM: remaining worktrees

### Conflict Avoidance

These file groups have HIGH conflict risk if edited simultaneously across worktrees:
- `TopologyManager.swift` — touched by: river-topology, grassland-sync
- `GameLoopSaga.swift` — touched by: final-scoring, game-persistence
- `MultiplayerEngine.swift` — touched by: multiplayer-sync, game-persistence

Recommendation: Merge worktrees touching the same files before starting dependent work.

## Per-Worktree Instructions

For each worktree, spawn a sub-agent with this pattern:

### Initialization Command
```bash
cd /Users/iv/Developer/IV/HunterGatherers/<WORKTREE_NAME>
# Strict rule: do not use `xcgen`’s `fetch` subcommand.
# Ensure `.packages` points at a copied `.packages-*` vendor directory.
xcgen TundraClans.xcodeprojless
```

### Task Execution Pattern

For each task in the worktree:

1. **Read task file:** `Docs/2Dos/<TASK_ID>-*.md` (in the main codex_new worktree, symlinked or copy to working worktree)

2. **Understand context:** Read referenced source files mentioned in the task

3. **Implement fix/feature:** Follow CLAUDE.md guidelines:
   - Use Swift 6, follow DDD/UDF patterns
   - Keep logic in Modules/HunterGatherersCore
   - Keep UI in HunterGatherers-iOS/UI
   - Never mutate state outside Relux actions

4. **Test:** Run tests before marking complete:
   ```bash
   xcodebuild test \
     -project TundraClans.xcodeproj \
     -scheme app-ios \
     -testPlan TundraClans \
     -destination 'platform=iOS Simulator,name=iPhone 16' \
     2>&1 | xcbeautify
   ```

5. **Update task status:** Change `| **Status** | Open |` to `| **Status** | Complete |` in task file

6. **Commit:** Follow project commit conventions (imperative mood, no co-author lines):
   ```bash
   git commit -m "Fix <description>" -m "Body explaining why"
   ```

### Completion Criteria

A worktree is complete when:
- All tasks in the worktree have Status: Complete
- All tests pass
- Code builds without warnings
- Changes are committed to the branch

## Merge Sequence

After worktrees complete, merge to `codex_new` in this order:

1. `fix/final-scoring` (no dependencies)
2. `fix/river-topology` (no dependencies)
3. `fix/grassland-sync` (no dependencies, but rebase if TopologyManager conflicts with #2)
4. `fix/forest-scoring` (no dependencies)
5. `fix/multiplayer-sync` (no dependencies)
6. `feat/game-persistence` (AFTER #5 merges)
7. `feat/camera-system` (no dependencies)
8. `feat/turn-feedback` (no dependencies)
9. `ui/visual-polish` (no dependencies)
10. `fix/meeple-ux` (no dependencies)

## Reporting

After each significant milestone, report:
- Worktree name
- Tasks completed
- Tasks remaining
- Any blockers or questions
- Test results summary

## Error Handling

If a task cannot be completed:
1. Document the blocker in the task file under a new `## Blockers` section
2. Set status to `Blocked`
3. Continue with other independent tasks
4. Report blocker to orchestrator

If tests fail:
1. Do not commit failing code
2. Fix the issue or document why it cannot be fixed
3. If unfixable, mark task as Blocked with explanation

## Starting Point

Begin by:
0. Make yourself familiar with the codebase
1. Reading AGENTS.md for full project context
2. Reading TASK-DEPENDENCIES.md for detailed task information
3. Spawning parallel agents for independent worktrees
4. Prioritizing CRITICAL tasks (HG-final-scoring first)

Good luck coordinating this implementation effort!
```

---

## Usage

Launch from parent directory:

```bash
cd /Users/iv/Developer/IV/HunterGatherers
claude --prompt "$(cat HunterGatherers-Darwin-Codex-New/Docs/2Dos/ORCHESTRATOR-PROMPT.md)"
```

Or copy the prompt section above into your agent orchestrator interface.

---

## Parallel Execution Diagram

```
TIME →

[HG-final-scoring]     ████ BUG-001 ████████████████████████████████████████████ MERGE
                                                                                    ↓
[HG-river-topology]    ████ R-001 ████ → ████ BUG-002 ████ → ████ BUG-008 ████ MERGE
                                                                                    ↓
[HG-grassland-sync]    ████ R-002 ████ → ████ BUG-003 ████████████████████████ MERGE
                                                                                    ↓
[HG-forest-scoring]    ████ BUG-004 ██████████████████████████████████████████ MERGE
                                                                                    ↓
[HG-multiplayer-sync]  ████ BUG-009 ████ → ████ BUG-007 ██████████████████████ MERGE
                                                                                    ↓
[HG-game-persistence]  ░░░░░░░░░░░░░░░░░░░░░░░░ WAIT ░░░░░░ ████ F-003 → F-004 MERGE
                                                                                    ↓
[HG-camera-system]     ████ IMPR-001 ████ → ████ IMPR-002,006,007,009 █████████ MERGE
                                                                                    ↓
[HG-turn-feedback]     ████ FEAT-001 ∥ FEAT-002 ██████████████████████████████ MERGE
                                                                                    ↓
[HG-visual-polish]     ████ F-005 ∥ I-004 ∥ I-005 ∥ B-005 ████████████████████ MERGE
                                                                                    ↓
[HG-meeple-ux]         ████ B-006 ∥ I-003 ∥ I-008 ████████████████████████████ MERGE
                                                                                    ↓
                                                                              codex_new
```

Legend:
- `████` = Active work
- `░░░░` = Waiting for dependency
- `→` = Sequential within worktree
- `∥` = Parallel within worktree
- `R-*` = RESEARCH task
- `B-*` = BUG task
- `F-*` = FEAT task
- `I-*` = IMPR task
