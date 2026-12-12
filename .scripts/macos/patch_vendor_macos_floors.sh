#!/usr/bin/env bash
# Phase 0/1 vendor hotfix: raise the macOS deployment floor of the vendored ivalx1s
# util packages so SwiftPM compiles them at a floor where their APIs exist.
#
# Why: these packages declare low macOS floors (10.10–11) but use newer APIs
# (e.g. darwin-foundationplus DayOfYear.swift uses `Date.now`, macOS 12+). SwiftPM
# compiles each package at ITS OWN declared minimum (not the macOS-14 app's), so the
# low floor triggers "'now' is only available in macOS 12 or newer" and the build
# dies in the dependency before ever reaching the app sources. On iOS it never
# surfaced because the iOS floors already satisfy those APIs.
#
# These checkouts live under the GITIGNORED .packages-main, so this is a LOCAL
# hotfix. It is reproducible (re-run after re-vendoring). The durable fix is to
# migrate/upstream these utils to maintained macOS-capable remotes, mirroring the
# Relux -> relux-works migration. Tracked as follow-up.
#
# Idempotent: only rewrites the single macOS platform token per package.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BUMP_TO="v13"
# package dir : current macOS token to replace
PKGS=(
  "darwin-foundationplus:v10_15"
  "swift-ioc:v10_15"
  "swift-orderedidset:v10_15"
  "darwin-logger:v11"
  "darwin-keychainaccess:v10_10"
  "swift-stdlibplus:v11"
)

for entry in "${PKGS[@]}"; do
  pkg="${entry%%:*}"; from="${entry##*:}"
  f=".packages-main/${pkg}/Package.swift"
  if [ ! -f "$f" ]; then echo "  SKIP $pkg (no Package.swift)"; continue; fi
  if grep -q "\.macOS(\.${BUMP_TO})" "$f"; then
    echo "  OK   $pkg already .macOS(.${BUMP_TO})"
    continue
  fi
  perl -0pi -e "s/\.macOS\(\.\Q${from}\E\)/.macOS(.${BUMP_TO})/" "$f"
  now=$(grep -oE '\.macOS\(\.[a-zA-Z0-9_]+\)' "$f" | head -1)
  echo "  BUMP $pkg  .macOS(.${from}) -> ${now}"
done
echo "Done."
