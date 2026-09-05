# Progress — EPIC-08 Windows Port

- Status: PLANNED — spec accepted as Phase 0 baseline (Docs/10); implementation not started.

## 2026-07-13 planning

- Spec `Docs/10` finalized after a source audit: portability matrix with an Evidence column
  (source-audited / macOS-tested / Windows-built / Windows-runtime-tested). Nothing is Windows-built
  yet; strongest honest claim per module is source-audited.
- All six decision points locked (§11): SDL3 immediate-mode spike; §4B hybrid state→redraw;
  exclude ActionLog/DeviceOrientation; relay-only online; `%LOCALAPPDATA%` plaintext ClientID;
  zip→MSIX distribution.
- Audit corrections vs first draft: MultiplayerCore is Tier 2 (imports CryptoKit, one `SHA256.hash`,
  no swift-crypto dep); the presentation-state layer was missed (GameBoardState/MultiplayerState are
  ObservableObject/@Published, Relux Store exposes no public change stream → hybrid polling, not a
  "thin binding"); BoardGestureMath is CoreGraphics/SwiftUI-coupled (Tier 3, not neutral);
  FoundationNetworking already carries URLSessionWebSocketTask so a NIO backend is a fallback, not a
  requirement; assets are 97 SVG image sets + SF Symbols, not PNG.
- Six phase-stories created (Phase 0–5); each story's acceptance = its Exit criteria in Docs/10 §9.
  Phase 0 is next; Phases 1–5 are blocked on their predecessor.
