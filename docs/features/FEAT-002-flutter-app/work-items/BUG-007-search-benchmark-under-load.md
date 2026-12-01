# BUG-007 — The search benchmark (50 ms over 10 000 tracks) fails on a loaded machine

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Deferred (owner rule 2026-12-01: fixed in the bug-fix phase after WI-053) |
| Depends on | WI-053 (bug-fix phase starts after it) |
| Related | WI-023 (AC3, which wrote the test: commit `3560ba8`; earlier notes called it "WI-032's benchmark"), BUG-005 (found in its load loops), BACKLOG "Proposed / parked" row of 2026-12-01 (moved here) |
| Prompt | To be written at the start of the bug-fix phase |
| Related ADR | none |
| Created | 2026-12-01 |
| Started | — |
| Closed | — |

## 1. Objective

`test/features/search/search_benchmark_test.dart`, "AC3: search over 10 000 tracks returns in under 50 ms", keeps proving WI-023's AC3 but stops failing just because the machine is busy.

## 2. Steps to reproduce

1. Emulator closed, `adb devices` empty.
2. In one terminal, loop the full suite at `flutter test --concurrency=10` (10 cores).
3. In another, run the full suite (or this file) again. The benchmark fails; alone or in a normal full run it passes.

## 3. Evidence (BUG-005 execution log, 2026-12-01)

- Failed in 5 of the full-suite loops at `--concurrency=10` beside another test run; in series 2's loops it failed in every loop; it also failed in BUG-005's invalid closing run (beside a full suite).
- Passes in every normal full run: WI-032 +1744; BUG-005 closing run +1744.
- The test: a fictional library of 10 000 tracks, 1 000 albums, 200 artists, lyrics for 2 000; each query warms up once, then runs 7 times; the median must be under a fixed 50 ms.

## 4. Suspected cause and options

- Cause: the same kind of fixed wall-clock budget as BUG-005. Under load the machine runs the same work 1.4–8.6× slower (BUG-005's measurements), so a fixed 50 ms median cannot hold.
- Options: (A) check the 50 ms only when the machine runs at normal speed, measured by a reference workload in the same test (BUG-005's option A pattern); (B) scale the budget by a measured slowdown; (C) tag it `benchmark` and leave it out of the default `flutter test`, run on purpose (e.g. in WI-052); (D) leave as is.

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — 20/20 under `--concurrency=10` load (or, for option C, out of the default run with a documented command), and still proves the 50 ms on an idle machine.
- [ ] AC2 — A deliberately slowed search (test-only switch) fails it.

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
| 2026-12-01 | Opened `Deferred` under the owner rule of 2026-12-01 from the BACKLOG `Proposed` row logged by BUG-005 (row moved here). No code changed. |

## 9. After (filled when closing)

- Files created:
- Files modified:
- Files deleted:
- Summary of change:
- Verification: format / analyze / test results
- Follow-up WIs created:
