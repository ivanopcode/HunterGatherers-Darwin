# SharePlay Multiplayer: Reconnect + Resync QA

Purpose: verify the multiplayer session stays playable when a participant drops from FaceTime/SharePlay and then reconnects, including mid-move scenarios. This also validates the manual “Force Resync” escape hatch.

## Devices / Setup

- 2 physical iPhones/iPads running iOS 17+ (same app build installed).
- Both devices signed into FaceTime and able to start a SharePlay session.
- One device will act as **Host**, the other as **Joiner**.

## Start a SharePlay match

1. Start a FaceTime call between Host and Joiner.
2. In the app Setup screen → **SharePlay**:
   - Host taps **Start SharePlay** (or Joiner taps **Invite to SharePlay**, then Host accepts).
   - Joiner accepts the SharePlay invitation.
3. Verify both devices show:
   - SharePlay is connected
   - participant count is correct
4. Pick player colors, set Ready on both devices.
5. Host taps **Start SharePlay Match**.

## Baseline replication sanity check

1. Play 3–5 turns normally (tile placement + optional meeple/hut/pass actions).
2. Expected:
   - Each committed action appears on the other device within ~1–2 seconds.
   - Active-player/turn indicator matches on both devices.

## Reconnect test (disconnect during your turn)

On the **Joiner** device, wait until it is Joiner’s turn (tile preview visible).

1. Toggle **Airplane Mode ON** for ~10 seconds (or disable both Wi‑Fi and Cellular).
2. While Joiner is offline:
   - Host should become paused and be unable to submit further moves.
3. Toggle **Airplane Mode OFF** and ensure Joiner re-joins the FaceTime/SharePlay call if prompted.
4. Expected (within ~5 seconds):
   - Both devices show a pause/reconnect banner while unstable.
   - Input is disabled for everyone while disconnected/paused.
   - The match resumes automatically once Joiner is back and synced.
   - Board state, current/next tile, and active player are identical on both devices.

## Mid-move safety (optimistic placement clears)

Goal: ensure a “started” local move cannot get the UI stuck if the device disconnects.

On the **Joiner** device:

1. Start a tile placement (drag tile over the board so the ghost/preview shows).
2. Immediately toggle **Airplane Mode ON** before you see the same placement on Host.
3. Expected:
   - Any in-progress/optimistic placement is cleared on disconnect (no stuck “empty next tile” state).
   - After reconnect, the match converges:
     - either the move commits everywhere, or
     - the game pauses/resyncs and continues without deadlocking input.

## Manual recovery: Force Resync

If anything looks inconsistent after reconnect (stuck pause, missing tile, wrong turn, empty tile preview, etc.):

1. On the affected device, open the in-game sheet → **Multiplayer**.
2. Tap **Force Resync**.
3. Expected:
   - Brief “Syncing…” pause.
   - Board and turn converge, and the correct player can act.

## Stress

Repeat the disconnect/reconnect flow 3–5 times, including:

- Wi‑Fi → Cellular switch mid-turn (or vice versa)
- Short disconnects (2–3 seconds) and longer disconnects (10–20 seconds)

Expected: automatic recovery in most cases; otherwise Force Resync recovers without ending the match.

