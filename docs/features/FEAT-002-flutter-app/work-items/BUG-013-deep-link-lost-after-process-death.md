# BUG-013 — offbeat://now-playing is not followed when the app's process died with its task still in Recents

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Deferred (owner rule 2026-12-01: fixed in the bug-fix phase after WI-053) |
| Depends on | WI-053 (bug-fix phase starts after it) |
| Related | BUG-004 (the link from cold start, background and after Back), WI-027 (the link), WI-037 (notification tap), WI-050 (found there: the widgets open the link) |
| Prompt | To be written at the start of the bug-fix phase |
| Related ADR | ADR-003 |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

A tap on a home-screen widget (or any `offbeat://now-playing` intent) opens Now Playing also when Android ended the app's process while its task stayed in Recents (low memory, or killed in the background).

## 2. Steps to reproduce

1. Pixel_8 API 37 emulator, app installed, a session to restore. Open the app, leave it on Home (or any screen but Now Playing), press Home.
2. Kill the process as low memory would: `adb shell "run-as com.example.offbeat_music kill -9 $(adb shell pidof com.example.offbeat_music)"`.
3. `adb shell am start -W -f 0x10000000 -a android.intent.action.VIEW -d offbeat://now-playing -n com.example.offbeat_music/.MainActivity` (what a widget tap sends), or tap a WI-050 widget twice (the first tap redraws it as "open the app", see WI-050).
4. The app opens where its task was (Home), not on Now Playing.

## 3. Evidence (WI-050, 2026-12-03)

- `am start` prints "Warning: Activity not started, its current task has been brought to the front": Android recreates the activity from the task's saved state and first intent; the new intent (with the link) is never handed to `MainActivity` (neither `getIntent()` in `getInitialRoute()` nor `onNewIntent`).
- Same command after `am force-stop` (no task): Now Playing opens (BUG-004's cold start works).
- Widget tap after the kill: focus `MainActivity`, the session restored paused (Scan Song 0014), screen Home ("Good evening").

## 4. Suspected cause and options

- Cause: `MainActivity` is `singleTop` with `taskAffinity=""`; an intent with `FLAG_ACTIVITY_NEW_TASK` for a task that still exists only brings that task forward. BUG-004 covered a live engine and a fresh task, not a recreated task in a new process.
- Options: (A) the widget's (and notification's) PendingIntent adds `FLAG_ACTIVITY_CLEAR_TOP` / `CLEAR_TASK` so the activity gets the new intent (check that a live engine still keeps playing, BUG-004 path); (B) `MainActivity` reads a "pending link" stored by the sender (e.g. the widget writes it before launching) on restore; (C) use a separate trampoline-free entry activity for links (`documentLaunchMode` / its own affinity) that forwards to `MainActivity`; (D) accept: the widget already shows the session paused and the app restores it.

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — After the steps above, the link (and a widget tap) opens Now Playing in the stored mode's shell, with the session restored paused.
- [ ] AC2 — BUG-004's three cases (cold start, background, after Back) and the notification tap still open Now Playing.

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
| 2026-12-03 | Logged during WI-050 (owner rule 2026-12-01); WI-050's acceptance criteria (the app in the background) are not affected. |
