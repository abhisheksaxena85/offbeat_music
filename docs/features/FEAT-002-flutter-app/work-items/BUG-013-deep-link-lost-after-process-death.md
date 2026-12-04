# BUG-013 — offbeat://now-playing is not followed when the app's process died with its task still in Recents

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Done (bug-fix phase 3/18) |
| Depends on | WI-053 (bug-fix phase starts after it) |
| Related | BUG-004 (the link from cold start, background and after Back), WI-027 (the link), WI-037 (notification tap), WI-050 (found there: the widgets open the link) |
| Prompt | Owner's session prompt, bug-fix phase 3/18 (2026-12-04): option A first, option B if A cannot work |
| Related ADR | ADR-003 |
| Created | 2026-12-03 |
| Started | 2026-12-04 |
| Closed | 2026-12-04 |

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

## 5. Acceptance criteria (confirmed by the owner's session prompt, 2026-12-04)

- [x] AC1 — On the emulator: process killed with the task in Recents (`am kill` after Home), then a widget tap → Now Playing (in the stored mode's shell, session restored paused); same for the notification if it applied.
- [x] AC2 — BUG-004's checks (cold, Back, background, first run, launcher, Recents) all still behave as before; playback is not interrupted when the engine is alive.

Files allowed to change: `android/app/src/main/kotlin/com/invospec/offbeatmusic/**`, `android/app/src/main/AndroidManifest.xml`, `lib/app/routes/**` / `test/app/**` only if the Dart side needs it; this file, BACKLOG, CHANGELOG, ARCHITECTURE.md only if the structure changes.

## 6. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no new issues, `flutter test` green
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

---

## 7. Before (filled when starting)

- Files and their current behaviour:
  - `widgets/OffbeatWidgetViews.kt` `openNowPlaying()`: `PendingIntent.getActivity` of `ACTION_VIEW offbeat://now-playing` with `MainActivity`'s component and no launch flags (the widget host adds `FLAG_ACTIVITY_NEW_TASK`). With the task still in Recents and the process dead, Android brings the task forward and drops the intent (§3).
  - `MainActivity.kt`: `singleTop`, `taskAffinity=""` (manifest). `onCreate` pushes the link when the cached engine was already running and there is no saved state (BUG-004, Back case); `getInitialRoute()` gives the link on a cold start; `onNewIntent` pushes a data-less notification click as the link (WI-037), Flutter pushes links with data itself; `deepLink()` ignores `FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY` (Recents guard).
  - Notification tap: audio_service's own content intent (`NOTIFICATION_CLICK`, `AudioService.java:401-406`, a pub package, not in this BUG's files). The media notification belongs to the foreground service in the same process, so it should be gone once the process dies (checked on the emulator below).
- Current test status (2026-12-04, emulator closed): `flutter analyze` → No issues found; `flutter test` → +3317, All tests passed.

## 7b. After (2026-12-04)

- **Root cause (corrected).** §3/§4's diagnosis was wrong. `am start`'s "its current task has been brought to the front" hides it, but Android *does* hand `MainActivity` the link. A temporary log line in `onCreate` / `onNewIntent` (removed before commit) showed this, with the widget's flags unchanged: `onCreate saved=true engine=false intent=MAIN/LAUNCHER`, then about 1.7 s later `onNewIntent VIEW offbeat://now-playing flg=0x10400000`. Flutter's `onNewIntent` pushes the link on the navigation channel at once. On the engine the recreated activity has just started, that is ~4 s before Dart's first frame, before the router listens, so the push is lost and start-up lands on Home. BUG-004 never had this case: a cold start uses the initial route, and a live engine has a router.
- **What was tried (option A first).** `FLAG_ACTIVITY_NEW_TASK | FLAG_ACTIVITY_CLEAR_TOP` (`0x14000000`, singleTop kept) via `am start -f`: `onNewIntent` arrives (flags `0x14400000`) and the app still opens Home, just as with the plain flags (`0x10000000`, also delivered). Flags decide whether the intent is delivered, and it already is. So option A cannot fix this. `CLEAR_TASK` was not used: it would destroy the activity even when the app is alive in the background, for no gain. Option B (a link stored by the sender) was not needed either: the link already reaches `MainActivity`, so `MainActivity` keeps it itself. The widgets' `PendingIntent` is unchanged.
- **Fix (recommended option taken, owner rule 2026-12-02/04).** `MainActivity.kt` only: a link (or notification click) that comes into `onNewIntent` before this activity's Flutter view has shown a frame is kept. It is pushed in `onFlutterUiDisplayed()`, when the router exists. `DeepLinks.redirect` then does what it already does for an early link: `/start`, S-01 Launch, then Now Playing over the mode's Home. Once a frame has shown, the flag stays set (it is not reset in the background), so BUG-004's and WI-037's pushes happen exactly as before. When Flutter's own early push does get through, the second push is a `go` to the same place. The Recents guard (`FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY`) is untouched: `deepLink()` still returns null for it.
- Files created: none. Files modified: `android/app/src/main/kotlin/com/invospec/offbeatmusic/MainActivity.kt` (`onNewIntent`, new `onFlutterUiDisplayed`, two fields). Files deleted: none. Manifest, widget providers, `lib/` and tests unchanged. Architecture unchanged (no ARCHITECTURE.md edit).
- **Notification (AC1's "if it applied"): it does not apply.** `androidStopForegroundOnPause: false` keeps the service in the foreground while paused, so `am kill` after Home leaves the process alive (pid unchanged, notification still shown). A hard `kill -9` removes the notification with the process (`NO_CLEAR|FOREGROUND_SERVICE` record gone). There is no notification left to tap after the process died.
- **Device checks** (Pixel_8 API 37 emulator, debug build; Studio + light as stored, Simple and first run set in prefs for their rows). The screen was read from the UI tree ("Playing from" = Now Playing) and screenshots; playback from `dumpsys media_session`.

  | Case | Before the fix | After |
  |---|---|---|
  | AC1: app on Home, Home key, `am kill` (no pid), the link with the widget's flags | Home | Now Playing (Studio), session restored paused |
  | AC1: same, then a real tap on a placed Small widget | (WI-050: Home) | Now Playing (Studio), paused, `MainActivity` focused. Done twice; Back → the app's Home |
  | AC1 in Simple: widget tap after `am kill` | — | Simple's Now Playing |
  | (a) cold (`force-stop`, link), Studio / Simple | — | COLD → Now Playing / Now Playing |
  | (b) Back while playing (engine alive) | — | WARM, same pid, Now Playing; still PLAYING, position moving with the clock (18 096 → 27 251 → 35 088 ms over ~20 s) |
  | (b0) Back, nothing playing | — | WARM → Now Playing |
  | (c) background (Home key) while playing | — | HOT → Now Playing, still PLAYING, same pid |
  | (d) first run not finished | — | COLD → S-02 Welcome ("Just press play."), link dropped as WI-027 decided |
  | (e) launcher, Studio / Simple | — | Home / Simple Home |
  | WI-037 notification tap: from background / after Back, playing | — | Now Playing both, playback uninterrupted (same pid, PLAYING) |
  | Recents guard: link with `LAUNCHED_FROM_HISTORY`, cold | — | Home (not followed) |
  | Recents relaunch after AC1 (Back to Home, Home key, `am kill`, tap in Recents) | — | Home (old link not followed again) |

- **Emulator data.** At the start of the session the app's data on the emulator was all zero-length files (`offbeat.sqlite`, all three prefs files, Flutter assets). This came from before this session: BUG-010's backup at 04:54 already had a 0-byte database, and the prefs were truncated after it. Most likely the emulator was shut down before the restored files reached its disk. The last intact data was rebuilt from the two earlier session backups: the database from 03:48 (323 584 bytes; integrity ok; same mtime, 00:58, as the later empty copy) and the prefs from 04:54 (Studio + light; `FlutterSharedPreferences.xml` md5 `10439f77…`, the same as BUG-010's "before"). It was used for the checks and restored at the end, with the same file list, matching md5s, the widget placed for the test removed, and `sync` run before `adb emu kill`.
- Verification (emulator closed): `dart format .` 0 changed (785 files); `flutter analyze` no issues; `flutter test` +3317, all passed. The Kotlin change compiled in the debug APK builds; no Kotlin unit test covers `MainActivity` (an activity lifecycle, checked on the device).
- Follow-up WIs/BUGs: none.

## 8. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Logged during WI-050 (owner rule 2026-12-01); WI-050's acceptance criteria (the app in the background) are not affected. |
| 2026-12-04 | Started (bug-fix phase 3/18). Owner added BUG-022 and BUG-023 to the bug order after BUG-017. |
| 2026-12-04 | Reproduced on the unfixed build (`am kill` after Home, then the link: Home). Option A tried with `am start -f` (`CLEAR_TOP`): no change. A temporary log showed `onNewIntent` already gets the link; the cause is the push reaching a just-started engine before the router. Deviation from the prompt's A/B: neither fits, so the recommended fix (keep the link in `MainActivity` until the first frame) was taken under the owner's standing rule (take the recommended option, log it). Options considered: A (flags: no effect), B (sender-stored link: extra state in the widgets and SharedPreferences for a link that already arrives), keep-until-first-frame (chosen: one file, BUG-004 paths unchanged). |
| 2026-12-04 | Emulator app data found as zero-length files (from before this session); last intact data rebuilt from earlier backups, used and restored (§7b). |
| 2026-12-04 | Fix in, device checks (AC1, AC2 in both modes), full verification. Done. |
