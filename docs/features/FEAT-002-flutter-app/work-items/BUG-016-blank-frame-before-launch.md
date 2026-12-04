# BUG-016 — A blank dark screen shows for about 0.25 s between the system splash and S-01 Launch

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Done (bug-fix phase 4/18) |
| Depends on | WI-053 (bug-fix phase starts after it) |
| Related | WI-026 (splash and S-01 built; BACKLOG Proposed "Native splash hand-over"), WI-053 (found / measured there) |
| Prompt | Owner's session prompt, bug-fix phase 4/18 (2026-12-04): option A first (make Flutter's first frame S-01), option B if a gap is left (hold the system splash until S-01's own first post-frame callback signals over a method channel, with a ~1 s safety timeout) |
| Related ADR | — |
| Created | 2026-12-03 |
| Started | 2026-12-04 |
| Closed | 2026-12-04 |

## 1. Objective

On a cold start the S-01 mark stays on screen from the system splash to S-01 Launch: no frame shows the plain dark window without the mark.

## 2. Steps to reproduce

1. Pixel_8 API 37 emulator, profile build of `com.invospec.offbeatmusic`, a few warm-up launches.
2. `adb shell am force-stop com.invospec.offbeatmusic`, start `adb shell screenrecord --time-limit 5 /sdcard/splash.mp4`, then `adb shell am start -n com.invospec.offbeatmusic/.MainActivity`.
3. Step through the recording at 30 fps: the splash (mark centred) fades out to a plain `#131110` screen with no mark for 7–10 frames, then S-01 (mark 36 dp higher, the name, the glow) appears.

## 3. Evidence (WI-053 session 2, 2026-12-03)

- Recording with WI-053's splash hold in `MainActivity` (pre-draw listener until `onFlutterUiDisplayed`, since removed): splash 0.83–2.70 s, **no mark 2.73–3.07 s (≈ 330 ms)**, S-01 from 3.13 s.
- Same recording without the hold (the code as committed): splash 1.47–3.80 s, **no mark 3.83–4.03 s (≈ 230 ms)**, S-01 from 4.07 s. The hold changed nothing: Android already keeps its splash until the window's first draw.
- Frames: `docs/features/FEAT-002-flutter-app/screenshots/WI-053/s2-splash-android.png`, `s2-splash-gap-android.png`, `s2-s01-launch-android.png`.
- So Flutter's first drawn frame does not contain S-01 yet, although `main()` awaits nothing before `runApp` and `LaunchPage` is meant to show from the first frame.

## 4. Suspected cause and options

- Suspects (not investigated, outside WI-053's files): the router's first frame before `/start` resolves (go_router), a transition or fade on the first page, or the `Theme(OffbeatTheme.dark)` / `OffbeatGlow` page building after an empty first frame; or Flutter reporting "UI displayed" on a frame of the FlutterView's background before content.
- Options: (A) find what the first Flutter frame draws (timeline of the first frames in a profile build) and make it S-01; (B) hold the Android splash until a Dart-side signal that S-01 has painted (a method-channel call from `LaunchPage`'s first post-frame callback; needs `MainActivity` and `lib/app/first_run/`); (C) accept the gap. Recommended: A first, then B if the first frame cannot carry S-01.

## 5. Acceptance criteria (confirmed by the owner's session prompt, 2026-12-04)

- [x] AC1 — Screen recordings (before / after, cold start, profile build, after warm-up) show no blank frame between the splash and S-01 in 5 of 5 launches.
- [x] AC2 — Time to S-01 is not worse than WI-026's measurement (first frame 0.52–0.58 s, "Displayed" 1.40–1.52 s; profile build, settled emulator, `am force-stop` + `am start -W`) by more than 50 ms; compared A/B against the committed code on the same emulator (the emulator's speed varies by day).
- [x] Also (session prompt): BUG-013's widget-tap-after-kill check and BUG-004's link checks still pass after the change.

## 6. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no new issues, `flutter test` green
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

---

## 7. Before (filled when starting)

- Files and their current behaviour:
  - `android/app/src/main/kotlin/com/invospec/offbeatmusic/MainActivity.kt`: no splash-screen code. The system's default Android 12+ exit animation plays when the window first draws (Flutter's own pre-draw hold in `FlutterActivityAndFragmentDelegate.delayFirstAndroidViewDraw` keeps that draw until `onFlutterUiDisplayed`). BUG-013's held link (`onNewIntent` → `onFlutterUiDisplayed`) and BUG-004's push in `onCreate` are there.
  - `android/app/src/main/res/values-v31/styles.xml`: `windowSplashScreenBackground` `#131110`, `windowSplashScreenAnimatedIcon` `splash_mark`.
  - `lib/main.dart`, `lib/app/app.dart`, `lib/app/router.dart`, `lib/app/first_run/launch_page.dart`: `runApp` with nothing awaited; `initialLocation: /start`, built with a plain `builder` (no transition); `LaunchPage` = `Theme(OffbeatTheme.dark)` → `Scaffold` → `OffbeatGlow` → mark and name.
- What happens now (profile build of `602cef1`, Pixel_8 API 37 emulator, after 12 warm-up launches; 60 fps `screenrecord`, every frame classified by the mark's brass pixels, script in the session scratchpad): in **8 of 8** cold starts the splash's mark fades out over ~6 frames, then **14–15 frames (228–251 ms) show no mark or a dimmed one** (brass saturation down to 14–17 of a full 173), then S-01 fades in. Frames: `screenshots/BUG-016/before-handover-android.png` (left to right: splash, mark fading, plain screen with only the top of S-01's mark revealed, S-01 complete but dim, dimmer S-01, S-01). The mark that fades in is already at S-01's place, with the name and glow.
- **Diagnosis (option A's timeline).** Flutter's first displayed frame already *is* S-01: it is complete beneath the splash from the first revealed frame. go_router 18.1.4 resolves `/start` synchronously (`SynchronousFuture`), the route has no transition, and `waitUntilFirstFrameRasterized` comes 583–669 ms after `main()`. The gap is **Android 12+'s default splash exit animation**: it fades the icon out first, then reveals and fades in the app's window. So neither option A (Flutter's first frame) nor option B (holding the splash longer) can remove it, which is why WI-053's hold made no difference. The exit is the app's to choose with `SplashScreen.setOnExitAnimationListener` (`MainActivity`, in the list).
- Current test status: `flutter analyze` no issues; `flutter test` +3317, all passed (emulator closed).

## 7b. After (2026-12-04)

- **Fix.** `MainActivity.onCreate` (Android 12+, `Build.VERSION_CODES.S`) sets `splashScreen.setOnExitAnimationListener`: when the splash is handed over, S-01 is already drawn beneath it (Flutter's pre-draw hold), so the splash view fades to transparent over **120 ms** (`motion-micro`, the design's plain fade, `design-direction.md` §6; Android's animator duration scale applies) and is removed. The system's own icon-out / app-reveal animation no longer runs. Before Android 12 nothing changes (the `launch_background` window, no exit animation). Option B's method channel was not needed: S-01 is already painted when the listener fires, as the recordings show. Deviation from the prompt's "option A first, then B": neither applied to the cause found; the fix stays inside the allowed files (recommended option taken, owner rule).
- Files created: `docs/features/FEAT-002-flutter-app/screenshots/BUG-016/before-handover-android.png`, `after-handover-android.png`. Files modified: `android/app/src/main/kotlin/com/invospec/offbeatmusic/MainActivity.kt` (import `Build`, the listener in `onCreate`, `SPLASH_FADE_MS`). Files deleted: none. `lib/`, resources and tests unchanged. Architecture unchanged (no ARCHITECTURE.md edit).
- **AC1** (profile builds, same emulator, warm, alternating rounds: before ×5, after ×5, before ×3, after ×3):

  | Build | Launches with dim/blank frames | Dim/blank frames per launch | Lowest brass saturation in the hand-over |
  |---|---|---|---|
  | Before (`602cef1`) | 8 / 8 | 14–15 (228–251 ms) | 14–17 |
  | After | **0 / 8** | **0** | 170–171 (full) |

  After: the splash's mark cross-fades into S-01's mark, name and glow at full brightness (`screenshots/BUG-016/after-handover-android.png`; the last frame is Studio Home, as stored). S-01 itself is unchanged, so no new artboard comparison (WI-053's stands).
- **AC2** (same launches; `first frame` = the app's own mark from `main()`, `Displayed` = `am start -W` TotalTime, `S-01 full` = recording, first splash frame → first full-strength S-01 frame):

  | Build | First frame | Displayed | Splash → S-01 at full strength |
  |---|---|---|---|
  | WI-026 (2026-12-01) | 520–580 ms | 1 400–1 520 ms | — |
  | Before today | 583–669 ms (mean 614) | 1 622–1 792 ms (mean 1 680) | 1.75–1.95 s (mean 1.82) |
  | After | 585–643 ms (mean 615) | 1 605–1 749 ms (mean 1 656) | 1.60–1.78 s (mean **1.68**) |

  Time to S-01 (first frame) is unchanged by the fix (A/B means 614 vs 615 ms), and 35 ms above the top of WI-026's range, inside the 50 ms allowed; the committed code measures the same today, so that offset is the emulator's day (memory: the emulator's speed varies by day). S-01 is fully visible ~145 ms sooner, since the system's ~230 ms reveal is replaced by a 120 ms fade over an already-visible S-01.
- **BUG-013 / BUG-004 checks** (after build, profile, Studio + light as stored): real tap on a placed Small widget after Home key + `am kill` (no pid) → Now Playing, session restored paused, twice (once after Back → Home, Home key, kill); the link with the widget's flags after `am kill` → COLD, Now Playing; (a) cold link → Now Playing; (b) Back while playing → WARM, Now Playing, still PLAYING, same pid; (c) background while playing → HOT, Now Playing, still PLAYING; WI-037 notification click from background → Now Playing, still PLAYING; launcher cold → Home; Recents guard (`LAUNCHED_FROM_HISTORY`) cold → Home (not followed). The widget was removed afterwards.
- **Emulator data.** Backed up at the start (`run-as` tar; `offbeat.sqlite` 323 584 bytes, md5 `270dc291…`; `FlutterSharedPreferences.xml` md5 `10439f77…`); restored at the end with a debug build of this code (`pm clear`, `pm grant READ_MEDIA_AUDIO`, the only runtime grant before), all 55 files outside `cache/` and `code_cache/` matching the backup's md5s, `sync`, md5s rechecked, then `adb emu kill`. Two AppleDouble files (`._files`, `._shared_prefs`, 163 bytes) were already in the app's data from an earlier session (not created here; macOS `tar t` hides one of them) and were kept as found.
- Verification (emulator closed): `dart format .` 0 changed (785 files); `flutter analyze` no issues; `flutter test` +3317, all passed. The Kotlin change compiled in the profile and debug APK builds; no Kotlin unit test covers `MainActivity` (an activity lifecycle, checked on the device).
- Follow-up WIs/BUGs: none.

## 8. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Logged in WI-053 session 2 (owner rule 2026-12-01). WI-053's acceptance criteria are not affected: the splash and S-01 are each checked against `A-S01-Launch`. |
| 2026-12-04 | Started (bug-fix phase 4/18); acceptance criteria confirmed from the session prompt. Before: analyze clean, +3317 tests. |
| 2026-12-04 | Recordings: Flutter's first frame is S-01; the gap is the system's default splash exit animation (icon out, then app revealed). Fix in `MainActivity`: own exit listener, 120 ms fade of the splash over S-01. 0 / 8 launches with a gap (before 8 / 8); first frame unchanged; BUG-013 / BUG-004 checks pass; emulator data restored. Done. |
