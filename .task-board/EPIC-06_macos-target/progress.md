# Progress — EPIC-06 macOS Target

- Status: in_progress
- Plan: `.temp/macos-target/plan.md`
- Approved defaults: macOS 14, dev/local, shared App Group, native Settings scene.

## Log
- Phase 0 (skeleton + build config): DONE — app-macos target added, deps resolve, build reaches app sources.
- Vendor blocker: fixed darwin-* / swift-* util macOS floors (.v13) via `.temp/macos-target/patch_vendor_macos_floors.sh`. DEBT: gitignored `.packages-main`, not committed — needs upstream migration (see below).
- Phase 1 (compile-clean): DONE — navigationBar guards, openNotificationSettings AppKit branch, Color+Platform / View+Platform shims. app-macos + app-ios both build green.
- Phase 2 (input + animation): IMPLEMENTED — BoardGestureView NSViewRepresentable (magnify/scroll/click-drag) + DisplayLinkView via NSView.displayLink. Compiles + launches (ad-hoc smoke to Game Setup). PENDING: interactive gesture-feel tuning.
- Signing: per-config split. Debug = sign-to-run-locally (local entitlements, no device registration) — Xcode Run path verified. Release = full entitlements (SharePlay + App Group) + automatic signing (needs this Mac registered in the Waio team).
- Pending: Phase 3 (macOS UX / window / menu / layout), Phase 4 (tests), Release signing (register Mac), vendor-utils migration.

- macOS HUD: replaced the iOS bottom-sheet (`.presentationDetents`) with native presentations in `SheetPresenter` (#if os(macOS)) — centered material card for setup, compact translucent DRAGGABLE floating HUD (`MacFloatingHUD.swift`, top-leading, grip bar + collapse chevron) for in-game. User-chosen direction (floating corner HUD). Both targets build green. Setup card + author-credit removal visually confirmed; in-game HUD pending user's in-game visual check.
- Dev wrinkle: ad-hoc signature changes each build, so ClientIDProvider's keychain read prompts every rebuild (deleting the item once makes the app recreate it silently). Note for later: macOS-dev fallback or stable cert.

- macOS HUD v2: floating panel had drag/ripple artifacts (live blur over animated board). Reworked to a COLLAPSIBLE LEFT SIDEBAR (user-requested) — `HUDSidebar.swift`, solid/opaque, HStack push layout in `Container.boardAndHUD` (board resizes beside it, not covered), hide via header `sidebar.left` button + show button top-left when hidden. Board extracted to `boardView`/`viewerPlayerColor`. Both targets build green; iOS not regressed; setup renders. In-game sidebar pending user visual check. DEAD CODE to remove after confirm: `MacFloatingHUD.swift` + SheetPresenter's macOS branch (unused on macOS now).

## Follow-up debt
- Migrate vendored ivalx1s darwin-*/swift-* utils to maintained macOS-capable remotes (mirror Relux→relux-works). Until then the `.v13` floor bumps are a local, uncommitted hotfix.
