# ADR-009 — Android only

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-11-30 |
| Related | FEAT-002; amends ADR-001, ADR-005, ADR-006, ADR-008; affects WI-019 to WI-053 |
| Approved by user | Yes (2026-11-30, owner's instruction: "this app is only for android, you can skip whole ios implemetation at all.") |

> **Amended by ADR-014 (accepted 2026-12-03): Offbeat targets Android and macOS.** Windows was requested and withdrawn the same day; iOS, Windows, Linux and web stay unbuilt.

## Context

ADR-001 targeted Android and iOS. During WI-019 (session 2 of 3) the iOS half of the library spike could not run because no iPhone was connected, and the work item was set to `Blocked`. The owner then decided that Offbeat is an Android app only.

## Decision

**Offbeat targets Android only.**

- No iOS code is written, built, tested or shipped. Every iOS step in a work item, prompt or session prompt is skipped, and every iOS acceptance criterion or verification step is recorded as "N/A (ADR-009)" in the work item's "After" section.
- The `ios/` folder stays in the repository untouched, like `web/`, `macos/`, `windows/` and `linux/` (ADR-001). It is not built or tested.
- Amended decisions (their text is not rewritten; this record takes precedence where they differ):
  - ADR-001: platforms are Android only; the iOS deployment target no longer matters.
  - ADR-005: the music source is Android `MediaStore` only; the iOS `MPMediaQuery` channel and Files import are dropped. The `MusicSource` interface stays.
  - ADR-006: the iOS background mode, route picker and "Not available on iPhone" equalizer state are dropped; the equalizer is always available.
  - ADR-008: the rows about iPhone (equalizer state, iOS sources) no longer apply.
- Verification that said "Android emulator and iOS simulator" means the Android emulator (and an Android phone where a work item asks for a real device).

## Consequences

- WI-019 can resume without a device: its iOS acceptance criterion is N/A; the Swift channel written in session 2 stays in the throwaway spike folder and is not pursued.
- WI-022, WI-024, WI-026, WI-040, WI-041, WI-044, WI-050, WI-051, WI-052 and WI-053 lose their iOS parts.
- `docs/architecture/ARCHITECTURE.md` is updated to "Android only" in the next work item that closes (WI-019), with a snapshot first (CLAUDE.md §4).
- Adding iOS later is a new feature with its own ADR.
