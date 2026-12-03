# BUG-020 — The spectrum "made again after Clear cache" test fails on a loaded machine

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 (found in WI-062; the test is WI-059's) |
| Status | Deferred (owner rule 2026-12-01, moved 2026-12-03: fixed in the bug-fix phase after FEAT-004 and FEAT-005, i.e. after WI-068) |
| Depends on | WI-068 (bug-fix phase starts after it) |
| Related | WI-059 (`SpectrumScheduler`, `SpectrumCache`), BUG-019 and BUG-012 (same kind: a test racing real file I/O) |
| Prompt | To be written at the start of the bug-fix phase |
| Related ADR | — |
| Created | 2026-12-04 |
| Started | — |
| Closed | — |

## 1. Objective

`test/features/player/data/spectrum_test.dart` passes on a loaded machine as it does alone.

## 2. Steps to reproduce

1. Emulator closed. `flutter test` (the whole suite).
2. Seen once while closing WI-062 (2026-12-04): "SpectrumScheduler made again after Clear cache" failed (3262 passed, 1 failed). The output kept only the summary, not the failure message.
3. The same file alone: 24/24 passed, 3 runs in a row.

## 3. Evidence

- No code under test changed in WI-062 (the test and `spectrum*.dart` were last changed in WI-059 / WI-060).
- The test waits `until(() => source.finished.isNotEmpty)`, i.e. until the fake source has made the spectrum, then calls `cache.clear()` and expects the next `spectrumOf` to ask the source again.

## 4. Suspected cause and options

- Cause (suspected): the source finishes before the scheduler has written the spectrum to the cache. Under load, `clear()` can run before that write; the write then lands after the clear, and `spectrumOf` reads the new cache file instead of asking the source again (`source.asked` has one entry, not two).
- Options: (A) the test waits until the cache file exists (or `spectrumOf` answers from the cache) before clearing; (B) the scheduler exposes or awaits its pending write so `clear()` cannot race it (also matters in the app: a Clear cache during a write leaves one spectrum behind, harmless); (C) a fixed wait (not recommended). Recommended: A, and check B's app case in the bug-fix phase.

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] The test no longer races the cache write; it passes 3 full-suite runs in a row.

## 6. Before / 7. Execution log / 8. After

| Date | Note |
|---|---|
| 2026-12-04 | Logged (Deferred) while closing WI-062. Not blocking WI-062. |
