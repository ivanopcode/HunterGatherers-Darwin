# Progress — Phase 0 Toolchain & core-on-Windows

- Status: todo (next)
- Gates the whole epic: converts Tier-1 claims from source-audited to Windows-runtime-tested and
  decides the NIO-backend question by evidence, not assumption.

## 2026-09-06 — runner secured, toolchain bootstrap started

- RUNNER: `ssh win` (DESKTOP-3PBO632) is the Phase 0 Windows runner. Windows 10 Pro 19045 x64,
  i5-6267U (2c/4t), 8 GB RAM, 72 GB free, ru-RU locale. Reachable non-interactively over SSH.
  Slow but sufficient for package builds; expect long compile times, not a blocker for Phase 0.
- PRESENT: Git, Python 3.14. ABSENT: Swift, MSVC, VS Build Tools, CMake, Ninja.
- IN FLIGHT: VS Build Tools 2022 (`Microsoft.VisualStudio.Workload.VCTools --includeRecommended`)
  installing unattended. Next: Swift 6.3.3 Windows installer
  (`swift-6.3.3-release/windows10/swift-6.3.3-RELEASE/swift-6.3.3-RELEASE-windows10.exe`),
  which matches the toolchain version the spec assumed for `FoundationNetworking`.
- AUTOMATION CONTRACT (see LOGBOOK 2026-09-06 1435): launch long installs through
  `Invoke-CimMethod Win32_Process Create` (SSH kills its process tree on disconnect); ship `.ps1`
  files and run them with `-File` (stdin `-Command -` drops multi-line blocks); do not use winget on
  this box (its source index is broken); never pass `--log` to `vs_BuildTools.exe` (exit 87).
- UNCHANGED: no Tier-1 package has been built on Windows yet. Nothing moves past source-audited
  until the toolchain is up and the packages actually compile.

## 2026-09-06 — MILESTONE: core + game loop BUILD AND TEST GREEN on Windows

- TOOLCHAIN UP: VS Build Tools 2022 (MSVC 14.44.35207, Windows SDK 10.0.26100 + 10.0.28000) and
  Swift 6.3.3 (`x86_64-unknown-windows-msvc`, SwiftPM 6.3.3) installed on `ssh win`. A generated
  hello-world package compiles, links and runs (3.25s), so Swift↔MSVC integration is proven.
- RESULT: `Modules/HunterGatherersCore` — `swift build` **complete (14.35s)**, `swift test`
  **85/85 passing in 16 suites**, byte-for-byte the same suite count and result as macOS. This moves
  `HunterGatherersCore` and `HunterGatherersGameLoop` from source-audited to **Windows-runtime-tested**.
- BLOCKER FOUND AND FIXED (upstream, not yet published): `swift-relux` 9.2.0 does NOT compile on
  Windows. Its `#if canImport(WinSDK)` clock path in
  `Sources/Relux/Internal/Utils/timestamp/timestamp.swift:73-74` was written but never built: on
  Windows `timespec.tv_sec` is `time_t`/`Int64` and `tv_nsec` is `Int32`, while the code assigns
  `Int(...)` to both. 36 errors, 2 distinct. The whole Relux dependency fails, so nothing downstream
  builds. Two-line fix (`.init(...)` instead of `Int(...)` lets each destination type drive the
  conversion) was applied to the local checkout and produced the green build+test run above.
  9.2.0 is the newest tag and `main` still carries the bug — this needs an upstream release in
  `relux-works/swift-relux` before a Windows CI job can resolve a clean dependency graph.
- CORRECTION to the spec audit: the earlier claim that swift-relux 9.2.0 has "an explicit WinSDK
  clock path" was true only in the sense that the code exists. It does not compile. Tier 1 was
  optimistic on exactly the dependency the whole state layer sits on.
- TEST-DATA TRAP (see the new tile-db bug): `TileDatabaseLoader` in
  `Tests/CoreTests/LayoutHarness.swift:31` resolves `Specs/tile_db.json` by walking `#filePath` five
  levels up and silently falls back to a baked-in string literal via `??`. A package-only checkout
  (which is what a Windows CI job is) therefore tests against stale data with no warning. First
  Windows run failed 2/85 for that reason alone; copying `Specs/tile_db.json` next to the modules
  produced the 85/85 above. A Windows CI job must check out `Specs/`, not just `Modules/`.
- STILL OPEN for Phase 0: `Modules/Multiplayer` not yet built on Windows (needs the CryptoKit→
  swift-crypto swap and exclusion of the Apple-only `MultiplayerSharePlay` target); the
  `URLSessionWebSocketClient`/`FoundationNetworking` smoke over live `wss://`; and the Windows CI job.
