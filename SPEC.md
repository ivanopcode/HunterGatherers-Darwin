# SPEC (Index)

This file is the **root entry point** for project specifications. Detailed specs live in `Docs/`.

## Primary Specs (Docs/)
- [Mechanics & rules](Docs/1_HunterGatherers_System_Design_Document_Mechanics_And_Logic.md)
- [Core engine architecture](Docs/2_HunterGatherers_Technical_Architecture_Document_Core_Engine.md)
- [Implementation stack & details](Docs/3_HunterGatherers_Darwin_Technical_Stack_Document_Implementation_Specification.md)
- [UI/UX interaction & rendering](Docs/4_HunterGatherers_Darwin_UI-UX_Interaction_And_Rendering_Specification.md)
- [Project context / history](Docs/5_HunterGatherers_Darwin_Project_Context.md)
- [Vector art & topology spec](Docs/6_HunterGatherers_Vector_Art_And_Topology_Specification.md)
- [Multiplayer Architecture RFC](Docs/7_HunterGatherers_Darwin_Multiplayer_Architecture_RFC.md)
- [Multiplayer Resilience & Recovery](Docs/8_HunterGatherers_Darwin_Multiplayer_Resilience_And_Recovery.md)
- [Multiplayer Game Restoration](Docs/9_HunterGatherers_Darwin_Multiplayer_Game_Restoration.md)

## QA & Notes (Docs/)
- [Manual QA scripts](Docs/QATests)
- [Developer notes](Docs/DevNotes)
- [Ideas / scratchpad](Docs/Ideas)
- [Legacy TODO docs](Docs/2Dos)

## Working Guide
- [Repo-wide guide (architecture + workflows + testing)](PROJECT_GUIDE.md)

## Active Backlog (Task Board)
The current product/engineering backlog is tracked in `.task-board/` via the `task-board` CLI.

Draft list captured on **2026-01-30** was converted into fully-specified tasks:
1. Duplicate player colors in multiplayer lobby → `TASK-01`
2. Notification permission prompt timing → `TASK-02`
3. Opponent auto-zoom behavior → `TASK-03`
4. Auto-zoom stutter investigation → `TASK-04`
5. Increase opponent move banner duration → `TASK-05`
6. Hide opponent feature overlays → `TASK-06`
7. Feature pictograms (Active Tile mode) → `TASK-07`
8. Keep screen awake setting → `TASK-08`
9. Opponent “thinking” banner → `TASK-09`
10. Document feature anchor sources → `TASK-10`
11. In-hand tile border turn indicator → `TASK-11`
12. Hide in-hand tile on board overlap → `TASK-12`
13. Fit placed tile when no actions → `TASK-13`
14. Action log newest-first ordering → `TASK-14`
15. Export logs (minimal + stdout) → `TASK-15`
16. Forest closure + menhir bonus fixes → `TASK-16`
17. Final scoring logs + winner UI → `TASK-17`
18. Resync/replay side-effect suppression → `TASK-18`
19. Saved Games menu UX → `TASK-19`

Draft list captured on **2026-01-31** (tile controls / in-hand UX) was converted into fully-specified tasks:
1. Staged (pre-commit) tile placement with rotate + confirm controls → `TASK-27`
2. Move Pass to on-board tile controls (remove from sheet) → `TASK-28`
3. Tile controls placement rules + on-screen clamping (prefer bottom) → `TASK-29`
4. Auto-zoom should consider tile + controls footprint (peek sheet assumption) → `TASK-13`
