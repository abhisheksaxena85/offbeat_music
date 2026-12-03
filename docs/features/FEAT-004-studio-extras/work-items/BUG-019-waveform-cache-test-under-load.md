# BUG-019 — The waveform cache test fails on a loaded machine

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 (found there; the test is FEAT-002's, WI-036) |
| Status | Deferred (owner rule 2026-12-01, moved 2026-12-03: fixed in the bug-fix phase after FEAT-004 and FEAT-005, i.e. after WI-068) |
| Depends on | WI-068 (bug-fix phase starts after it) |
| Related | WI-036 (`trackWaveformProvider`, `WaveformCache`), BUG-012 (same kind: a fixed wait for real file I/O) |
| Prompt | To be written at the start of the bug-fix phase |
| Related ADR | — |
| Created | 2026-12-04 |
| Started | — |
| Closed | — |

## 1. Objective

`test/features/player/data/waveform_test.dart` passes on a loaded machine as it does alone.

## 2. Steps to reproduce

1. Emulator closed. `flutter test` (the whole suite).
2. Seen once in WI-062 session 1 (2026-12-04): "trackWaveformProvider made once from the file, scaled, then read from the cache" failed (3204 passed, 1 failed). The output kept only the summary, not the failure message.
3. The same file alone: 8/8 passed, 3 runs in a row.

## 3. Evidence

- No code under test changed in WI-062 (the test was last changed in WI-036).
- The test waits for the cache write with `_cacheWritten()` = a fixed `Future.delayed(100 ms)` (line ~196) and then expects the second read to come from the cache (`waveforms.asked` has length 1).

## 4. Suspected cause and options

- Cause (suspected): the cache file is written asynchronously after the first read; under load the real file write takes more than 100 ms, so the second read misses the cache and decodes the file again.
- Options: (A) let the test wait for the write itself (e.g. poll until the cache file exists, with a generous timeout), as BUG-012 suggests for the Storage sheet; (B) expose the pending write from `WaveformCache` so tests can await it; (C) raise the wait. Recommended: A.

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] The test no longer depends on a fixed wait; it passes 3 full-suite runs in a row.

## 6. Before / 7. Execution log / 8. After

| Date | Note |
|---|---|
| 2026-12-04 | Logged (Deferred) in WI-062 session 1. Not blocking WI-062. |
