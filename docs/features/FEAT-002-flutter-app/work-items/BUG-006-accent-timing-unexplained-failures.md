# BUG-006 — BUG-005's accent timing test failed twice under load, cause unknown

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Deferred (owner rule 2026-12-01: fixed in the bug-fix phase after WI-053) |
| Depends on | WI-053 (bug-fix phase starts after it) |
| Related | BUG-005 (found in its proof runs; execution log), WI-016 (AC4) |
| Prompt | To be written at the start of the bug-fix phase |
| Related ADR | ADR-007 (accent colour from artwork) |
| Created | 2026-12-01 (logged `Proposed` in BACKLOG by BUG-005; file added and set `Deferred` under the owner rule the same day) |
| Started | — |
| Closed | — |

## 1. Objective

Find out why `test/design/accent/accent_engine_test.dart`, "UI isolate stays free (AC4) quantising runs in a background isolate" (as BUG-005 left it, option A), failed twice under heavy load, and make it pass under that load without losing its fault proof.

## 2. Steps to reproduce

1. Emulator closed, `adb devices` empty.
2. In one terminal, loop the full suite at `flutter test --concurrency=10`, and also run `dart format .` and `flutter analyze` beside it (the heavier load of failure 2).
3. In another, run `flutter test test/design/accent/accent_engine_test.dart` 20 times, **keeping each failure's full output** (the missing piece both times).

## 3. Evidence (BUG-005 execution log, 2026-12-01)

- Failure 1: under-load series 1, run 18 of 20, failed **before** the test printed its measurement. The print comes before every `expect`, so this was not a timing assertion. Output not kept.
- Failure 2: one failure, assertion unknown, in a full run made by mistake beside another `--concurrency=10` full suite plus `dart format` and `flutter analyze`. Output not kept.
- Otherwise: alone 50/50; under load series 2 20/20; broken variant fails 10/10.

## 4. Suspected cause and options

- Failure 1: a clash between two parallel `flutter test` processes (shared build or temp files), not the test itself. Unproven.
- Failure 2: the frame-budget check, gated at UI-isolate median ≤ 450 ms. Its largest value was 13.9 ms against 16.7 ms alone; the comparison peaked at 0.097 against 0.25.
- Options: (A) lower the gate (e.g. 375 ms); (B) take BUG-005's option C, drop the absolute check and keep the comparison; (C) treat failure 1 as a harness artefact if the kept outputs show a tool error. Decide once outputs are kept.

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — The cause of each failure kind is recorded, with its output.
- [ ] AC2 — 20/20 under the heavier load; the broken variant (`--dart-define=ACCENT_TIMING_ON_UI=true`) still fails 10/10.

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
| 2026-12-01 | Logged `Proposed` by BUG-005 (owner decision: split off, close BUG-005). Set `Deferred` under the owner rule of 2026-12-01 (bugs are fixed after WI-053); this file written from BUG-005's log. No code changed. |
| 2026-12-01 | **Third failure, on an idle machine.** Verification for the owner-rule session (emulator closed, `adb devices` empty, no other `flutter test` running, right after `dart format` and `flutter analyze`): full `flutter test` → `+1743 -1`, the only failure "quantising runs in a background isolate". The output was cut to its last lines, so the assertion is again unknown. The file then run once on its own passed: UI isolate [156.7 151.5 150.1 146.7 150.8] ms, median 150.8; background [8.0 5.2 7.1 6.6 5.6] ms, median 6.6. So it also fails, rarely, in a normal full run, not only under the heavy load. Keep full output in the bug-fix phase. |

## 9. After (filled when closing)

- Files created:
- Files modified:
- Files deleted:
- Summary of change:
- Verification: format / analyze / test results
- Follow-up WIs created:
