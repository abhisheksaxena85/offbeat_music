# BUG-015 — Studio's first scan of a large library is slowed by daily-mix recomputation

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Deferred (owner rule 2026-12-01: fixed in the bug-fix phase after WI-053) |
| Depends on | WI-053 (bug-fix phase starts after it) |
| Related | WI-031 (daily mixes built), WI-052 (measured there) |
| Prompt | To be written at the start of the bug-fix phase |
| Related ADR | — |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

Studio's first scan of a 10 000-track library takes about as long as Simple's: Home's daily mixes are rebuilt only when their inputs change, and at most once after a scan batch finishes.

## 2. Steps to reproduce

1. Run WI-052's large-library integration test (10 000 fictional tracks, Dart side) in Simple mode, then in Studio mode.
2. Compare the first-scan times: Simple 8–9 s, Studio 14–18 s.
3. Alternatively, on the Pixel_8 API 37 emulator with 10 000 files, Studio Home open during a first scan: `homeDailyMixesProvider` recomputes on each library write.

## 3. Evidence

- WI-052 session 2 (2026-12-03): Studio's first scan 14–18 s against Simple's 8–9 s (Dart side, integration test); `docs/features/FEAT-002-flutter-app/performance.md` "Studio's first scan…" and WI-052 §8 "Residual".
- WI-031 (2026-12-01): `dailyMixes` over 10 000 tracks costs about 25 ms on the development Mac (JIT, after warm-up), on the UI isolate.
- BACKLOG Proposed row "Daily mixes on large libraries" (2026-12-01, WI-031), taken into this item.

## 4. Suspected cause and options

- Cause: `homeDailyMixes` (`lib/features/home/presentation/shared/home_sections_controller.dart`) watches `trackPlaysProvider(before: day)`, which emits on every library write (each scan batch, a tag edit, every counted play). Each emission re-runs `dailyMixes(library, day)` (`lib/features/home/presentation/shared/daily_mixes.dart`) on the UI isolate, although the result only changes with the tracks, the plays before today, or the day.
- Options: (A) skip the work when the tracks and the plays before today are unchanged (compare a cheap key of the inputs), and during a scan rebuild at most once after a batch finishes; (B) run `dailyMixes` with `Isolate.run`; (C) both.
- **Owner's chosen fix (2026-12-03):** rebuild the mixes only when the tracks or the plays before today change, and at most once after a scan batch finishes (option A).

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — A play counted today, or a library write that leaves the tracks unchanged, does not re-run `dailyMixes` (unit test with a counting fake).
- [ ] AC2 — During a scan, the mixes are rebuilt at most once per finished batch (test).
- [ ] AC3 — Studio's first scan in WI-052's integration test is within ~10 % of Simple's (evidence in the log).
- [ ] AC4 — The mixes for a given library and day are unchanged (existing WI-031 tests stay green).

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
| 2026-12-03 | Logged in WI-053 session 1 (owner rule 2026-12-01) from the BACKLOG Proposed row "Daily mixes on large libraries" (WI-031, measured in WI-052); owner's chosen fix recorded in §4. WI-053's acceptance criteria are not affected. |
