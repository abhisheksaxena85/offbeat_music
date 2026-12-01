# BUG-005 — WI-016's "UI isolate stays free" timing test fails on a loaded machine

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Done |
| Depends on | WI-032 (Done) |
| Related | WI-016 (AC4, the test under repair), WI-032 (found at its start; execution log), BACKLOG "Proposed / parked" row of 2026-12-01 "Make WI-016's timing test robust under load" |
| Prompt | The owner's instruction of 2026-12-01 "BUG-005 — WI-016's 'UI isolate stays free' timing test fails on a loaded machine" (summarised in §2–§4) |
| Related ADR | ADR-007 (accent colour from artwork) |
| Created | 2026-12-01 |
| Started | 2026-12-01 |
| Closed | 2026-12-01 |

**Owner decision (2026-12-01):** the BACKLOG "Proposed / parked" row about this test becomes BUG-005 and is fixed now. Reason: a test that fails at random makes every later session's "tests clean" check unreliable.

## 1. Objective

`test/design/accent/accent_engine_test.dart`, group "UI isolate stays free (AC4)", test "quantising runs in a background isolate" keeps proving WI-016's AC4 (quantising runs off the UI isolate, so the UI isolate is not blocked for the duration of the work) but no longer fails when the machine is busy: it passes 50 times in a row alone and 20 times while the full suite runs in parallel, and still fails every time quantising is forced onto the UI isolate.

## 2. Scope

**In scope**
- Make the measurement robust: the main assertion is a comparison — the longest UI-isolate gap while quantising in the background isolate stays far below the same work run on the UI isolate (e.g. under a quarter of it). Also check the median gap of several runs against the 16.7 ms frame budget. The numbers come from measurements and are written here.
- Load proof: 50 runs in a row alone; 20 runs while the full suite runs in parallel; zero failures.
- Fault proof: with quantising forced onto the UI isolate (a test-only switch, not a change to the engine), the test fails 10 out of 10.

**Out of scope**
- The accent engine (`lib/design/accent/**`): changed only if the test shows the engine really blocks the UI isolate, and then only after telling the owner first.
- Every other test.

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| `test/design/accent/**` | Modify |
| `lib/design/accent/**` | Only if the test shows the engine really blocks the UI isolate — stop and tell the owner first |
| This file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | New / Modify |
| Generated from an allowed change; the `README.md` of a folder code is added to | Modify (standing rule) |

Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [x] AC1 — 50/50 runs pass alone and 20/20 under load (the full suite running in parallel); the broken variant (quantising forced onto the UI isolate) fails 10/10. Numbers recorded below. **Evidence:** alone 50/50; under load series 1 19/20 (run 18 failed before measuring, cause unknown) and series 2 20/20; broken 10/10 fail. One more failure (assertion unknown) in a run under heavier load than specified. Both unexplained failures split off as **BUG-006** (`Proposed`) — owner decision 2026-12-01: log them as a separate bug and close this one.
- [x] AC2 — No other test changes. **Evidence:** `git diff --stat` touches only `test/design/accent/accent_engine_test.dart`, and in it only the test "quantising runs in a background isolate" plus its new helpers; the 3000 × 3000 test and all other tests are unchanged.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [x] Tests added/updated for new logic (the test itself is the change)
- [x] CHANGELOG updated; ARCHITECTURE unchanged (no structure change)
- [x] BACKLOG status = Done
- [x] Committed as `BUG-005: WI-016's timing test fails on a loaded machine`

---

## 6. Before (filled when starting)

- Files and their current behaviour:
  - `test/design/accent/accent_engine_test.dart`, group "UI isolate stays free (AC4)", test "quantising runs in a background isolate": one warm-up call, then one measurement each of `paletteFromRgba` on the UI isolate and `computePaletteInIsolate` on a 256 × 256 colour-noise image, with a 1 ms periodic timer on the UI isolate recording the longest gap between ticks (`_measure`). Asserts `onUi.maxGap > 16.7 ms` and `inIsolate.maxGap < 16.7 ms` — a fixed frame budget on a single run, so one scheduling hiccup on a busy machine fails it. WI-016's records: ≈ 300 ms on the UI isolate, 5–10 ms in the isolate.
  - The other test of the group ("a 3000 × 3000 artwork never blocks the UI isolate for a frame") asserts its single run's longest gap below 16.7 ms (WI-016: 2.8–4.5 ms).
  - `lib/design/accent/accent_engine.dart`: `computePaletteInIsolate` = `Isolate.run(() => paletteFromRgba(rgba))`. Not changed.
- The failure (WI-032 execution log, 2026-12-01): the first full `flutter test` at WI-032's start (emulator closed, `adb devices` empty) failed this one test; the next full run passed (`+1638: All tests passed!`). Not retried to pass, logged `Proposed` per the standing rule.
- Current test status (2026-12-01, emulator closed, `adb devices` empty): `flutter analyze` → "No issues found!"; `flutter test` → `+1744: All tests passed!` (this run passed; the failure is intermittent).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Baseline (emulator closed): analyze no issues, `flutter test` +1744 all passed. **The original test** (copy of `HEAD`'s file run as a temporary `zz_before_tmp_test.dart`, removed again): alone **18/20 pass** (fails: in-isolate gap 17.9 ms and 28.2 ms; UI isolate 318–499 ms); under load **6/20 pass** (in-isolate gap 10.2–170.8 ms, UI isolate 459–2876 ms). Load = `flutter test --concurrency=10` (10 cores) looping over the full suite while the test runs. |
| 2026-12-01 | **New test, first version** (in the file now): 5 interleaved rounds, each measuring the same 256 × 256 noise quantised on the UI isolate and in the background isolate (longest gap of a 1 ms timer); asserts UI median > 16.7 ms, background median < 0.25 × UI median (main), background median < 16.7 ms. Test-only switch `--dart-define=ACCENT_TIMING_ON_UI=true` quantises on the UI isolate instead. Results: **alone 49/50**; **under load 4/20**; **broken variant fails 10/10** (background median 299–591 ms ≈ 1.0 × the UI median, on the comparison). Every failure, alone and under load, is the fixed 16.7 ms median check; the comparison never came close: largest background / UI ratio **0.058** over all 70 runs (alone ≤ 0.033). Per-round numbers alone: UI 272–1183 ms (median 298), background 4.0–89.6 ms (median 8.1; 5 of 250 rounds over 16.7 ms). Under load the same work takes 1.4–8.6× longer (UI medians 347–2588 ms) and background medians are 7.7–74.6 ms. |
| 2026-12-01 | **Stopped: the prompt's two requirements conflict.** "Check the median gap of several runs against the 16.7 ms frame budget" cannot pass 20/20 under the required load: the machine itself runs the work up to 8.6× slower and descheduling alone exceeds 16.7 ms. Options evaluated on the 70 recorded runs: (A) keep 16.7 ms but check it only when the machine runs at normal speed (UI median ≤ 450 ms = 1.5 × the 300 ms idle median): alone 49 checked / 49 pass (max 13.4 ms), load 3 / 3 (max 9.8 ms), comparison always asserted; (B) scale the budget by the measured slowdown, 16.7 ms × max(1, UI median / 300 ms): alone 50/50, load 19/20 (one at 35.4 ms against 33.8 ms) — not robust; (C) drop the absolute check, keep the comparison (70/70; broken 10/10) and the UI > 16.7 ms check. Asked the owner. Side finding: under the same load, WI-032's `test/features/search/search_benchmark_test.dart` ("AC3: search over 10 000 tracks returns in under 50 ms") failed in 5 of the full-suite loops; outside BUG-005's files, logged `Proposed` in BACKLOG. The 3000 × 3000 test of the same group did not fail in those loops. |
| 2026-12-01 | **Owner decision: option A** (frame-budget median checked only when the UI-isolate median ≤ 450 ms). Implemented (`_normalSpeedUiBlock`; the print says when the check is skipped). |
| 2026-12-01 | **Final proof runs (option A):** alone **50/50** (largest ratio 0.037; frame check made in 47 runs, largest background median 13.9 ms). Under load, series 1: **19/20** — run 18 failed **before printing its measurement** (so not on a timing assertion; the print precedes every `expect`); its output was not kept, cause unknown (a clash between the two parallel `flutter test` processes is likely but unproven). Under load, series 2 (output of failures kept): **20/20** (largest ratio 0.097; frame check made once, 8.7 ms). Broken variant: **fails 10/10** (ratio ≈ 1.0, also in the 2 runs where the frame check was skipped). In the load loops (`--concurrency=10`) the accent tests passed every time; WI-032's search benchmark failed in every loop. |
| 2026-12-01 | Closing checks, first attempt **invalid**: started while series 2's last load loop was still running (analyze took 68.6 s instead of 11 s), so format + analyze + `flutter test` ran beside a full `--concurrency=10` suite. In that run this test **failed once, assertion unknown** (output not kept), along with the search benchmark. Second attempt, nothing else running: `dart format --set-exit-if-changed .` 388 files, 0 changed; `flutter analyze` no issues; `flutter test` **+1744 all passed** — in it the UI-isolate median was 582.8 ms (the suite's own load), so the frame check was skipped; comparison 23.0 / 582.8 = 0.039. **Stopped to ask the owner** how to close, given two loaded-run failures with unknown cause. |
| 2026-12-01 | **Note added after closing (owner rule of 2026-12-01: bugs are logged `Deferred` and fixed after WI-053).** The rule's instruction assumed BUG-005 was still In Progress and uncommitted (stopped at options A, B, C) and asked to park it `Deferred` (provisional option C) and restore the test to WI-032's version. It was already Done and committed (`2ddf996`, option A). **Owner decision:** BUG-005 stays Done; the test is not reverted. The open follow-up BUG-006 becomes `Deferred` (file `BUG-006-accent-timing-unexplained-failures.md`). Exception recorded per CLAUDE.md §6. |

## 8. After (filled when closing)

- Files created: this file.
- Files modified: `test/design/accent/accent_engine_test.dart` (test "quantising runs in a background isolate" and its helpers `_rounds`, `_maxShareOfUiBlock`, `_normalSpeedUiBlock`, `_quantiseOnUi`, `_quantiseInBackground`, `_median`); `docs/work-items/BACKLOG.md`; `docs/changelog/CHANGELOG.md`.
- Files deleted: none (the temporary `test/design/accent/zz_before_tmp_test.dart`, a copy of `HEAD`'s test used for the "before" numbers, was created and removed in this session).
- Summary of change: the test measures the same 256 × 256 noise quantised on the UI isolate and in the background isolate over 5 interleaved rounds (longest gap of a 1 ms timer on the UI isolate per round). Assertions: UI-isolate median > 16.7 ms (the work is big enough to matter); **background median < 0.25 × UI-isolate median** (main proof; largest ratio seen 0.097 under load, 0.037 alone; ≈ 1.0 when broken); background median < 16.7 ms **only when the UI-isolate median ≤ 450 ms** (1.5 × the 300 ms idle median, owner option A; skipped and said so in the print otherwise). Test-only switch `--dart-define=ACCENT_TIMING_ON_UI=true` quantises on the UI isolate for the fault proof. The engine (`lib/design/accent/**`) is unchanged: the measurements show it does not block the UI isolate.
- Numbers: before (original test) alone 18/20, under load 6/20. After: alone 50/50; under load 19/20 + 20/20; broken 10/10 fail. Load = `flutter test --concurrency=10` (10 cores) over the full suite, looping, beside the runs.
- Verification (emulator closed, `adb devices` empty, nothing else running): `dart format --set-exit-if-changed .` 388 files, 0 changed; `flutter analyze` No issues found; `flutter test` `+1744: All tests passed!` (in it: UI median 582.8 ms, frame check skipped, ratio 0.039; the 3000 × 3000 test 8.3 ms).
- Follow-up WIs created: **BUG-006** (`Proposed`): the two unexplained loaded-run failures. `Proposed` row: WI-032's search benchmark fails under the same load.
