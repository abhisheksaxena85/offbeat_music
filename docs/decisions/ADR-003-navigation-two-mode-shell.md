# ADR-003 — Navigation and the two-mode shell

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-11-30 |
| Related | FEAT-002, WI-014, WI-027 |
| Approved by user | Yes (2026-11-30, "ADR-001 to ADR-008 accepted") |

## Context

FEAT-003 decided that one app has two shells: Simple (three tabs, fused dock) and Studio (five tabs, mini-player). First run comes before either. Settings switches mode at any time, and playback must not stop when it does (`mode-question.md` §5).

## Options considered

| Option | Pros | Cons |
|---|---|---|
| A. Navigator 1.0 with manual stacks | No dependency | Tabs with their own stacks and deep links are hand-built |
| B. `go_router` with one `StatefulShellRoute.indexedStack` per mode, chosen by a redirect on the mode setting | Each tab keeps its stack; redirects handle first run and mode; deep links for the widget and notification | Two shell trees to keep in step |
| C. One shell whose tab bar changes with the mode | One tree | The two modes have different tabs and different players; one widget full of conditions |

## Decision

**Option B.** At planning time the current major version was go_router 17.x.

- Routes: `/start/...` (first run), `/s/...` (Simple shell), `/x/...` (Studio shell). Detail screens (album, artist, playlist...) are registered under both shells with the same page widget.
- Redirect order: first run not finished → `/start`; mode = simple and location under `/x` → same screen under `/s` (and the reverse).
- Switching mode keeps the person on Settings in the new shell.
- The audio handler lives outside the widget tree (audio_service), so rebuilding a shell never touches playback.
- Now Playing opens as a full-screen route above the shell, with the dock sleeve as a shared-element (Hero) transition.

## Consequences

- WI-027 implements the redirect and switching logic with tests that prove playback survives a switch.
- Back behaviour on Android follows each tab's own stack.
