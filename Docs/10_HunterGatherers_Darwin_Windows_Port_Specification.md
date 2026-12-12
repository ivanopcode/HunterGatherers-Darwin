# Windows Port Specification

**Project:** Tundra Clans (HunterGatherers-Darwin)
**Scope:** Native Windows desktop port of the game (setup, board, scoring, hot-seat, online relay multiplayer)
**Status:** Draft — audit corrections applied; accepted as Phase 0 baseline; **not yet Windows-verified**
**Last updated:** 2026-07-13

This document specifies how to port Tundra Clans from its current Apple stack
(iOS + macOS, Swift 6, SwiftUI, Relux UDF) to a **native Windows desktop app**.

**Evidence discipline (important).** Every portability claim below carries an
explicit evidence level, because "reads clean in source" is **not** the same as
"builds and runs on Windows". No part of this codebase has yet been compiled or
tested on a Windows toolchain. Until a Windows runner proves otherwise, the
strongest honest claim for any module is *source-audited* — never "free",
"as-is", or "compiles today".

| Evidence level | Meaning |
|---|---|
| `source-audited` | Read the source; Apple coupling identified (or absent). **Not** compiled on Windows. |
| `macOS-tested` | Has passing tests on Apple platforms. |
| `Windows-built` | Compiles under the Swift Windows toolchain. **(none yet)** |
| `Windows-runtime-tested` | Tests pass on Windows. **(none yet)** |

The guiding principle:

> **Port the core, re-platform the shell — then prove it on Windows.**
> The game logic, state machine, multiplayer authority, and wire protocol are
> strong portability *candidates* (Foundation-only in source). But several
> "core-looking" targets still carry Apple dependencies (CryptoKit, SwiftUI
> `Color`, `SwiftUIRelux`) that must be swapped or split first, and the
> presentation-state layer is Combine/`ObservableObject`-bound. Windows work is
> scoped to those layers plus the UI — but nothing is done until it builds on
> Windows CI.

Related docs:

- `Docs/7_HunterGatherers_Darwin_Multiplayer_Architecture_RFC.md` — transport abstraction
- `Docs/8_HunterGatherers_Darwin_Multiplayer_Resilience_And_Recovery.md`
- `Docs/9_HunterGatherers_Darwin_Multiplayer_Game_Restoration.md`

---

## 1. Goals & Non-Goals

### 1.1 Goals (v1 Windows)

- A native Windows executable that runs the full single-device game: setup →
  hot-seat play → board interaction → scoring → end game.
- **Online multiplayer over the relay** (the same `RelayTransport` +
  `tundra-relay` server the Apple builds use), so a Windows player can share a
  match with iOS/macOS players.
- Build reproducibly from source on Windows via **SwiftPM** (no Xcode, no xcgen).
- Reuse the pure-Swift core packages across all three platforms as far as the
  audit supports — a single source of truth for rules, topology, scoring, and
  multiplayer, **after** the Apple-dependency corrections in §3 are made.

### 1.2 Non-Goals (v1)

- **SharePlay on Windows.** `GroupActivities` is Apple-only. On Windows the relay
  is the *only* online transport. This is by design — the multiplayer engine is
  transport-agnostic, so nothing is lost except the Apple-native discovery UX.
- **Feature parity in chrome/polish.** Haptics, system notifications, share
  sheets, and device-orientation adaptivity degrade to no-ops or desktop
  equivalents; they are not core to gameplay.
- **Windows Store / MSIX certification** in the first milestone. Ship a portable
  build first; packaging is a later phase (§10).
- **A cross-platform UI abstraction that also drives the Apple builds.** The Apple
  builds keep SwiftUI. Windows gets its own thin UI layer. We do **not** rewrite
  the iOS/macOS UI to match Windows.

---

## 2. Why This Is Tractable — The DDD/UDF Dividend (Candidate, Not Proven)

The project's DDD/UDF separation makes a Windows port a scoping problem rather
than a rewrite. What the source audit supports:

- **The engine reads pure.** `Modules/HunterGatherersCore/Sources` (models,
  topology Union-Find, placement validation, scoring) shows **no** Apple-framework
  imports. *(source-audited, macOS-tested)*
- **The game loop reads pure.** `HunterGatherersGameLoop` (Relux state, sagas,
  actions). *(source-audited, macOS-tested)*
- **Multiplayer authority is pure at the API/protocol edge.** `MultiplayerAPI`
  (wire types) and `RelayProtocol` (relay frames) are Foundation-only.
  *(source-audited, macOS-tested)* — **but** `MultiplayerCore` (the engine actor)
  imports `CryptoKit`; see §3 Tier 2.
- **Relux core ports in source.** Resolved `swift-relux` 9.2.0 has **no Combine,
  no SwiftUI** (Foundation plus conditional `Darwin`/`Glibc`/`WinSDK`/`ucrt`
  runtime imports) and contains an explicit Windows runtime path. The Redux-like
  store/reducers/sagas are a genuine candidate. *(source-audited)*
- **The transport seam exists.** `RelayTransport` wraps a `WebSocketClient`
  protocol; the existing `URLSessionWebSocketClient` already guards
  `FoundationNetworking` (`#if canImport`), so it may run on Windows unmodified.
  *(source-audited)*

What this does **not** yet buy us: a compiled Windows build. Sections 3–5 list the
concrete corrections required before any "reused everywhere" claim is earned.

---

## 3. Portability Audit (Fact-Checked, With Evidence)

Tiers reflect the **actual current package graph**, not the intended one. Several
targets that look like core are Apple-coupled today.

### Tier 1 — Portable candidates (source-audited, still need Windows CI)

| Module | Role | Apple coupling | Evidence |
|---|---|---|---|
| `HunterGatherersCore` (Sources) | Engine: models, topology, validation, scoring | none found | source-audited, macOS-tested |
| `HunterGatherersGameLoop` | Relux state, sagas, actions, effects | none found | source-audited, macOS-tested |
| `MultiplayerAPI` | Wire types | none found | source-audited, macOS-tested |
| `RelayProtocol` (`tundra-relay`) | Relay frames + coding | none found | source-audited, macOS-tested, Linux-tested (server CI) |
| `swift-relux` (Relux core) | Store, reducers, sagas | none found; has WinSDK path | source-audited |

**Action:** stand up a Windows runner and move each of these to `Windows-built` +
`Windows-runtime-tested`. Until then they are candidates, not guarantees.

### Tier 2 — Apple dependency must be swapped or the target split

| Component | Apple coupling (verified) | Windows action | Evidence |
|---|---|---|---|
| `MultiplayerCore` / `MultiplayerEngine` | `import CryptoKit`; single call `SHA256.hash(data:)` at `MultiplayerEngine.swift:1359`; package has **no** `swift-crypto` dependency | Add **apple/swift-crypto** as a normal package dependency; either make the *product* dependency conditional (`.when(platforms:)`) behind a `#if canImport(CryptoKit)` shim, **or** depend on `Crypto` everywhere (it re-exports CryptoKit on Apple) and drop the shim. One call site, API-identical. | source-audited |
| `RelayTransport` WebSocket backend | `URLSessionWebSocketClient` uses `URLSessionWebSocketTask` behind `#if canImport(FoundationNetworking)` | **Verify the existing backend on Windows first** (Swift 6.3.x `FoundationNetworking` includes `URLSessionWebSocketTask`). Only if it fails or TLS is insufficient, add a NIO/WebSocketKit + NIOSSL fallback. | source-audited |
| `ClientIDProvider` | `Security` (Keychain, iOS); already `UserDefaults` on macOS | Add a Windows path: a plain UUID file at `%LOCALAPPDATA%\TundraClans\client-id` — written atomically, validated on read, regenerated if missing/corrupt. No DPAPI (the ClientID is an identifier, not a credential); not `%APPDATA%` (roaming would leak one ID across machines). | source-audited |
| `ActionLog` | **Single target**; the *model* imports SwiftUI — `LogEntry.swift:2 import SwiftUI`, `accentColor: Color` | **v1 decision: exclude** from the Windows graph. The game journal is not lost — `GameState.logs: [GameLogEvent]` already carries the events; the Windows renderer projects `category → icon/color` directly. Split into a portable model only if a ready-made export/UI layer is reused later. | source-audited |
| `DeviceOrientation` (API) | `Package.swift:32` depends on `SwiftUIRelux`; API sources import SwiftUI/Combine | **v1 decision: exclude** — desktop layout is window-size-driven, so there is no rotation to model. Revisit only if a shared orientation snapshot is later needed. | source-audited |

### Tier 3 — Portable algorithms coupled to CoreGraphics/SwiftUI geometry

| Component | Coupling (verified) | Windows action | Evidence |
|---|---|---|---|
| `GameBoardLogic` | `import SwiftUI` + CoreGraphics (`CGPoint`×70, `CGRect`×31, `CGFloat`×42, `CGSize`×12) | Extract math onto a Foundation-only geometry type (SIMD or small `Point/Rect/Vec`) | source-audited |
| Camera / zoom / return-to-center logic | Same CoreGraphics geometry | Same extraction | source-audited |
| **`BoardGestureMath`** (correction) | **Not** platform-neutral — `enum BoardGestureMath` lives in `BoardGestureView.swift` (`import SwiftUI`, uses `CGFloat/CGSize/CGPoint`) | Include in the geometry extraction; it is the *first* thing to port, not a done model | source-audited |

**Action:** promote board math into a Foundation-only `BoardGeometry` module shared
by the Apple renderer and the Windows renderer. This makes board *behavior* shared;
only *drawing* stays per-platform.

### Tier 4 — Replace entirely (Apple-only, no Windows equivalent)

| Component | Why it can't port | Windows plan |
|---|---|---|
| SwiftUI view layer (**24 app files**) | SwiftUI absent on Windows | Re-implement in the Windows UI layer (§5, §7) |
| **Presentation-state layer** (`GameBoardState`, `MultiplayerState`) | `Relux.HybridState, ObservableObject` with `@Published` fields (`GameBoard+State.swift:178/180`, `MultiplayerState.swift:19/22`) — Combine-bound | Re-home as portable presentation projections + an explicit redraw contract (§4) |
| `SwiftUIRelux` binding | SwiftUI `@EnvironmentObject`/`ObservableObject` bridge | Replaced by the redraw contract in §4 |
| `MultiplayerSharePlay` (`GroupActivities`) | Apple-only | Excluded on Windows; relay is the online path |
| Orientation sensor impl (`CoreMotion`) | Apple-only | Window-size-driven layout; sensor no-op |
| Haptics / audio (`CoreHaptics`/`AudioToolbox`) | Apple-only | No-op, optional later |
| Notifications (`UserNotifications`) | Apple-only | No-op, optional later |
| `Assets.xcassets` | **97 SVG image sets** + **SF Symbols** usage (not PNG) | SVG rasterize-at-size + an SF-Symbols replacement icon set (§6) |
| xcgen / `.xcodeproj` build | Apple tooling | SwiftPM — §5 |

---

## 4. The Presentation-State Layer (The Layer the First Draft Missed)

The Windows scope is **not** "24 SwiftUI files". Between the portable Relux core
and the SwiftUI views sits a Combine-bound presentation layer that must be
re-platformed:

- `GameBoardState` and `MultiplayerState` are `Relux.HybridState, ObservableObject`
  reducers whose fields are `@Published` (SwiftUI observation). They *are* the
  view models.
- The Relux `Store` (resolved `swift-relux` 9.2.0) exposes **state lookup**
  (`getState`, `connect`) and internal action subscribers, but **no public change
  stream** (no `Publisher`/`AsyncStream`/`objectWillChange` on its public surface).
  So there is no ready-made "subscribe to changes" hook to bind a Windows UI to.

Therefore, do **not** promise a "thin observation binding". Two honest options:

- **(A) Portable presentation projection.** Introduce Foundation-only projection
  types that the sagas/reducers update, plus an explicit "state changed → redraw"
  signal the Windows loop consumes. Requires a small, deliberate addition to the
  state layer (possibly upstream in Relux, or an app-level projection).
- **(B) Deliberate per-frame polling (recommended for immediate-mode).** The
  immediate-mode render loop reads `GameState.snapshot()` and
  `MultiplayerEngine.currentSnapshot()` on each render tick and redraws. No
  observation machinery needed; fits the game loop naturally.

**Hybrid, not either/or (the correct framing).** Polling covers only the
**authoritative** state. It does **not** replace local presentation state — the
~46 `@Published` fields do not all become polled reads. Ownership splits cleanly:

- **Authoritative (read-only, polled):** `GameState.snapshot()` +
  `MultiplayerEngine.currentSnapshot()` — board, scores, turn, sync status.
- **Local UI state (owned by the Windows layer → `WindowsLocalUIState`):** camera
  pan/zoom, keyboard focus, setup-form field contents, popup/menu open state,
  optimistic overlays, and user preferences. These live in the renderer, never in
  Relux.
- **Writes stay unidirectional:** the UI still dispatches Relux **effects** for
  every authoritative mutation; polling is read-only. UDF is preserved.
- **Frame cadence:** ~60 Hz during interaction/animation, throttled to ~10–15 Hz
  when idle, to bound idle CPU.

This hybrid pairs naturally with the immediate-mode renderer (§5) and avoids
inventing an observation system that does not exist yet. Option A (a portable
projection with an explicit change signal) remains the fallback if idle-CPU or
determinism ever demands push over poll.

---

## 5. The UI Framework (SwiftUI Has No Windows Story)

SwiftUI, UIKit, and AppKit are unavailable on Swift-for-Windows. Four options:

### Option A — Immediate-mode renderer (**SDL3** + SDL3_image/ttf, Skia only if needed) — **RECOMMENDED (spike first)**

The board is already immediate-mode (Canvas/DrawRect), so its draw logic maps
closely; the few screens (setup, lobby, HUD, menus) are re-implemented in
immediate mode, reading state per §4B.

- **Stack to spike (in this order):** **SDL3** (window/input/GPU; SDL2 is in
  maintenance — do not start new work on it) + **SDL3_image** (loads and
  rasterizes the 97 SVG image sets at target size via `IMG_LoadSizedSVG_IO`) +
  **SDL3_ttf** (text). Add **Skia** (via a C shim) *only if* the SDL renderer
  cannot reproduce specific Canvas effects the board needs.
- **Pros:** best fit for a custom-drawn board; maximal reuse of immediate-mode
  logic; single language (Swift) + thin C-interop; a future Linux build is
  lower incremental effort.
- **Cons / must be designed explicitly:** widgets are hand-built; **SF Symbols
  have no Windows equivalent** (need a replacement icon set); **text input/IME**,
  **keyboard focus**, and **accessibility** are not free and must be scoped.

### Option B — Native Win32 / WinUI 3 via C++/Swift interop

Native look, DPI, and accessibility provided by the native framework, but heavy C++/Swift interop, a
Direct2D/Win2D custom-draw host for the board, and two UI paradigms to bridge.

### Option C — Web UI (WebView2) + Swift core over a bridge

Rich declarative UI, but a full UI rewrite in HTML/JS, a Swift↔JS bridge for every
action/state read, a shipped browser engine, and the board's Swift render logic
discarded.

### Option D — SwiftCrossUI / emerging cross-platform Swift UI

Declarative and single-language, but immature, moving, with gaps for a custom
immediate-mode board. Watch, don't bet v1 on it.

### Recommendation

Spike **Option A on SDL3** first (renderer + SVG + text), reading state per §4B.
Keep Skia and a NIO WebSocket backend as fallbacks to add only if the spike proves
them necessary. Confirm before Phase 1 (§11).

---

## 6. Platform-Glue & Assets

| Concern | Apple impl | Windows impl |
|---|---|---|
| **WebSocket (relay)** | `URLSessionWebSocketClient` (`FoundationNetworking`) | **Try the existing backend first** on Windows (Swift 6.3.x `FoundationNetworking` has `URLSessionWebSocketTask`, incl. `wss://`). NIO + WebSocketKit + NIOSSL only as a fallback. |
| **Crypto (SHA256)** | `CryptoKit` | **apple/swift-crypto** `Crypto` — depend everywhere (re-exports CryptoKit on Apple), or conditional product dep + `#if canImport(CryptoKit)` shim. |
| **Client identity** | Keychain / `UserDefaults` | Plain UUID file at `%LOCALAPPDATA%\TundraClans\client-id` (machine-local; atomic write; validate/regenerate). Not `%APPDATA%` (roaming), no DPAPI — it is an identifier, not a credential. |
| **Orientation** | `CoreMotion` | Window-size-driven layout; no sensor. |
| **Haptics / audio / notifications** | Apple frameworks | No-op v1; optional Windows equivalents later. |
| **Sharing (room code)** | Share sheet | Clipboard (SDL). |
| **Images** | `Assets.xcassets` — **97 SVG** image sets | Rasterize SVG at size (SDL3_image `IMG_LoadSizedSVG_IO`); ship the SVGs in `Resources/`. |
| **Icons** | **SF Symbols** — inventory all literal + dynamic symbol names (40+ `systemName:` call sites) | Replacement icon set (bundled glyphs/SVGs); no SF Symbols on Windows. |
| **Fonts / colors** | SwiftUI semantic fonts/colors | Bundle a TrueType font; explicit RGBA palette constants. |

---

## 7. UI Re-Implementation Scope

Windows UI replaces the 24 SwiftUI files **and** the presentation-state layer (§4).
Screens, roughly by complexity:

1. **Game Board.** Infinite grid, tiles, meeple/hut occupants, in-hand tile,
   rotate/confirm, camera pan/zoom, debug overlay. Reuses `BoardGeometry` (Tier-3
   extraction, incl. `BoardGestureMath`), core topology/scoring, and the game
   snapshot (§4B). Only *drawing* and *input* are new.
2. **HUD / scoreboard** — scores, deck counts, turn indicator, collapsible sidebar.
3. **Game Setup** — mode (Hot-seat / Online / Saved Games; SharePlay excluded),
   per-player name/color.
4. **Online lobby** — create/join room code, copy, ready/start/leave — drives
   `RelayTransport` via the same `MultiplayerSaga` effects.
5. **Meeple/hut action menus** (anchored popovers).
6. **End-game / scoring**.
7. **Splash / entry**.

**Input:** mouse + keyboard. Pan = drag, zoom = wheel (anchor math from the ported
`BoardGestureMath`), place = click, rotate/confirm = buttons + shortcuts. Explicitly
scope **text input/IME** (player names, room codes), **keyboard focus**, and
**accessibility** — none are free in immediate mode.

---

## 8. Reference Architecture (Windows App Module Layout)

```
app-windows (SwiftPM executable)
├── depends on (Tier 1 candidates, pending Windows CI):
│     HunterGatherersCore, HunterGatherersGameLoop,
│     MultiplayerAPI, RelayProtocol, Relux
├── depends on (Tier 2, post-correction):
│     MultiplayerCore (CryptoKit → swift-crypto shim)
├── BoardGeometry            (Tier 3 — extracted math incl. BoardGestureMath)
├── WindowsClientIDStore     (Tier 2 — %LOCALAPPDATA% UUID file, atomic)
├── RelayWebSocket           (verify FoundationNetworking; NIO fallback)
├── Renderer                 (SDL3 + SDL3_image + SDL3_ttf; Skia fallback)
├── PresentationSnapshotting (per-frame read of GameState/MP snapshot — §4B)
├── WindowsLocalUIState      (camera, focus, form/popup state, overlays, prefs)
└── Screens                  (Board, HUD, Setup, Lobby, Menus, EndGame)
```

Dependencies point inward to the shared core. No Windows code leaks into Tier 1;
no SwiftUI leaks into Windows.

---

## 9. Phased Migration Plan

**Phase 0 — Toolchain & core-on-Windows (de-risking spike).**
Swift 6 Windows toolchain + SwiftPM. Apply the Tier-2 source corrections
(swift-crypto shim; **exclude** `ActionLog` and `DeviceOrientation` from the
Windows graph — see §3 Tier 2). Build **every
Tier-1 candidate** on a Windows runner and run its tests. **Compile and smoke the
existing `URLSessionWebSocketClient` on Windows against the live relay over real
`wss://`** before deciding whether a NIO backend is needed at all. *Exit:* shared
logic + online transport moved from `source-audited` to `Windows-runtime-tested`;
NIO scoped in or out on evidence.

**Phase 1 — Renderer bootstrap (SDL3 spike, explicit go/no-go).**
SDL3 window + game loop + input; SDL3_image SVG rasterization; SDL3_ttf text.
This phase is a **spike with a go/no-go gate**, not an irreversible renderer
commitment. It passes only if all of these hold on Windows:

- SDL3 + SDL3_image + SDL3_ttf **build and DLL-package** cleanly;
- an SVG tile renders **at several sizes**, with **rotation** and **alpha/clipping**;
- the **full 95-tile board** pans/zooms **smoothly**;
- **Unicode text input + IME** and **keyboard focus** work;
- **HiDPI** and window **resize** behave;
- there is a **credible accessibility strategy** (even if execution is deferred).

Add **Skia** only against a **specific** Canvas effect SDL cannot reproduce.
*Exit:* the go/no-go criteria are met, or a documented pivot to Option B/C.

**Phase 2 — Board rendering + input.**
Extract `BoardGeometry` (incl. `BoardGestureMath`). Port the board draw logic;
implement pan/zoom/place/rotate via mouse+keyboard; drive it from `GameState.snapshot()`
per §4B. *Exit:* a playable **hot-seat** board on Windows.

**Phase 3 — Screens + presentation snapshotting.**
Setup, HUD/sidebar, menus, end-game, splash. Text input/IME + focus. *Exit:* full
single-device game loop on Windows.

**Phase 4 — Online multiplayer end-to-end.**
Lobby + `RelayTransport` through `MultiplayerSaga`. Play a real Windows ↔ iOS/macOS
match through the deployed relay. *Exit:* cross-platform match verified.

**Phase 5 — Packaging & polish.**
Installer (MSIX / Inno Setup) or portable zip, DLL bundling, icon, DPI, optional
audio/notifications. *Exit:* a distributable Windows build.

---

## 10. Risks & Open Questions

- **Nothing is Windows-built yet.** Every Tier-1 claim is `source-audited` only.
  Phase 0 exists to convert claims to evidence; treat estimates as provisional
  until it passes.
- **Presentation-state re-homing (§4).** The `@Published`/`ObservableObject` view
  models and the missing public change stream mean the Windows state→redraw
  contract is genuine design work, not a binding.
- **FoundationNetworking WebSocket on Windows.** Must be verified early (Phase 0):
  connection, `wss://` TLS (cert chain), and stability. NIO fallback if it falls
  short.
- **swift-crypto swap.** Low risk (one `SHA256.hash` call); wire it without
  perturbing the Apple builds — conditional product dep, or depend on `Crypto`
  everywhere since it re-exports CryptoKit on Apple.
- **ActionLog / DeviceOrientation.** Excluded from the Windows graph for v1 (§3
  Tier 2); the game journal survives via `GameState.logs: [GameLogEvent]`.
- **C-interop linking.** SDL3 (+image/ttf) DLL bundling, static vs dynamic, MSVC
  link line — early decision.
- **SVG + SF Symbols.** 97 SVGs rasterize via SDL3_image; the 40 SF-Symbol sites
  need a replacement icon set — a real asset task, not "export PNGs".
- **IME / accessibility / keyboard focus.** Not free in immediate mode; scope
  explicitly.
- **SwiftPM `platforms:` is not the mechanism.** `Package.platforms` sets Apple
  deployment targets; there is no `SupportedPlatform.windows`. Windows support is
  proven by building/testing on a Windows runner, and Windows-only deps/settings
  are attached via conditionals (`.when(platforms: [.windows])`).

---

## 11. Decision Points (1–6 Decided)

1. **UI approach — DECIDED: Option A, SDL3 spike** (SDL3_image + SDL3_ttf; Skia
   only against a specific unsupported Canvas effect). Confirmed as a spike behind
   the Phase 1 go/no-go gate (§9), not an irreversible renderer choice.
2. **State→redraw contract — DECIDED: §4B hybrid** — poll authoritative
   `GameState`/`MultiplayerEngine` snapshots read-only; local UI state lives in
   `WindowsLocalUIState`; writes stay Relux effects; ~60 Hz active / ~10–15 Hz idle.
3. **ActionLog / DeviceOrientation — DECIDED: exclude** both from the Windows graph
   for v1. The game journal survives via `GameState.logs: [GameLogEvent]`.
4. **Multiplayer scope — DECIDED: relay-only.** No SharePlay product and no Apple
   discovery UX in the Windows graph (matches the transport architecture).
5. **Client-ID at-rest — DECIDED: plain file at `%LOCALAPPDATA%\TundraClans\client-id`.**
   Machine-local (not roaming `%APPDATA%`), atomic write, UUID validated,
   regenerated if missing/corrupt. No DPAPI — it is an identifier, not a credential.
6. **Distribution — DECIDED: zip first, MSIX for public release.** Phase 0–4 ship a
   self-contained portable zip as the CI/nightly/testing artifact; Phase 5 makes
   **MSIX** the primary public channel (Store-friendly), with the zip retained as a
   diagnostic/portable build.

---

## Appendix A — Honest One-Line Summary

The engine, game loop, `MultiplayerAPI`, `RelayProtocol`, and the Relux core read
as free of SwiftUI/Combine in source (Relux carries only conditional platform
runtime imports) and are strong portability *candidates* — but not yet built on
Windows. Before any "reuse everywhere": `MultiplayerCore` must swap CryptoKit for
swift-crypto; `ActionLog`/`DeviceOrientation` are excluded from the Windows graph; the
`@Published` presentation-state layer needs a portable state→redraw contract; and
`BoardGestureMath` joins the geometry extraction. Then Windows needs a SwiftPM
build, a verified WebSocket backend (existing first, NIO fallback), a
`%LOCALAPPDATA%` client-ID store, and an SDL3 immediate-mode UI (SVG + replacement
icons) to replace
the SwiftUI layer. SharePlay is dropped; the relay is the cross-platform online
path — which is why it was built Apple-free in EPIC-07. **Phase 0 turns these
audited claims into Windows-built evidence; nothing ships until it does.**
