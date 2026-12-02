# BUG-012 — The Storage sheet's "Clear cache" test fails on a loaded machine

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Deferred (owner rule 2026-12-01: fixed in the bug-fix phase after WI-053) |
| Depends on | WI-053 (bug-fix phase starts after it) |
| Related | WI-039 (wrote the test, commit `53b01b4`), BUG-005 / BUG-007 (same kind of fixed time budget), WI-042 (found there) |
| Prompt | To be written at the start of the bug-fix phase |
| Related ADR | none |
| Created | 2026-12-02 |
| Started | — |
| Closed | — |

## 1. Objective

`test/features/settings/presentation/storage_sheet_test.dart`, "Clear cache empties both caches and scans every file again", keeps proving that Clear cache empties the artwork and waveform caches and starts a full scan, but stops failing just because the machine is busy.

## 2. Steps to reproduce

1. Emulator closed, `adb devices` empty.
2. Run the full suite: `flutter test`.
3. Sometimes the test fails; run alone (`flutter test test/features/settings/presentation/storage_sheet_test.dart`) it passes.

## 3. Evidence (WI-042)

- 2026-12-02, WI-042 "Before" (full run before any WI-042 change): failed (2463 passed, 1 failed); the summary kept no message; alone right after: 3/3 passed.
- 2026-12-02, WI-042 session 1 full run: passed.
- 2026-12-02, WI-042 session 2 full run (2528 passed, 3 failed; the other two the known BUG-006 / BUG-007 timing tests): failed at line 101, `expect(Directory('${temp.path}/artwork').existsSync(), isFalse)` — "Expected: false, Actual: <true>": the artwork folder was still there. Alone right after, with the two timing tests: 20/20 passed.
- The test's `settle` gives the real file I/O a fixed real-time budget: 10 × (`runAsync` 30 ms delay + `pumpAndSettle`), about 300 ms; `clearSettingsCaches` deletes both cache folders (`ArtworkCache.clear`, `WaveformCache.clear`) with real file I/O.

## 4. Suspected cause and options

- Cause: under load the folder deletes take longer than the ~300 ms the test waits, so the check runs before they finish. The app is not affected (the sheet shows the new size once the delete is done).
- Options: (A) wait for the clear itself: run the tap's work inside `tester.runAsync` and await the `clearSettingsCaches` future (e.g. expose the pending clear to the test, or poll until the folder is gone with a generous timeout); (B) give the caches a fake file system / an in-memory cache in this widget test, keeping one real-I/O unit test on `ArtworkCache.clear` / `WaveformCache.clear`; (C) raise the settle budget (weak: still a fixed budget); (D) leave as is.

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — 20/20 full-suite runs under `--concurrency=10` load (BUG-005's method) without this test failing.
- [ ] AC2 — The test still fails when Clear cache leaves either folder behind (a test-only broken clear).

## 6. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no new issues, `flutter test` green
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done

---

## 7. Before (filled when starting)

- Files and their current behaviour:
- Current test status:

## 8. Execution log

| Date | Note |
|---|---|
| 2026-12-02 | Logged during WI-042 (owner rule 2026-12-01); WI-042's acceptance criteria are not affected. |
