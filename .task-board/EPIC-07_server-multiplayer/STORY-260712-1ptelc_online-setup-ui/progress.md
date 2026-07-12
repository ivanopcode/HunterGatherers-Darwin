# Progress — Online setup option

- Status: IMPLEMENTED — awaiting human review.
- Online now supports create/copy/join with normalized room codes, connecting state, the complete shared
  name/color/Ready lobby, host Start Match, and Leave. Saga transport selection is explicit and leaving
  Online restores a fresh SharePlay listener instead of requiring an app restart.
- Hosted regressions cover room/config behavior and SharePlay→Online→SharePlay switching. Full iOS test
  plan and both app builds are green; interactive two-device UI verification is still required.
