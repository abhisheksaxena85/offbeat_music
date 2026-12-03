# BUG-016 — A blank dark screen shows for about 0.25 s between the system splash and S-01 Launch

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Deferred (owner rule 2026-12-01: fixed in the bug-fix phase after WI-053) |
| Depends on | WI-053 (bug-fix phase starts after it) |
| Related | WI-026 (splash and S-01 built; BACKLOG Proposed "Native splash hand-over"), WI-053 (found / measured there) |
| Prompt | To be written at the start of the bug-fix phase |
| Related ADR | — |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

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

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — In a 30 fps recording of 5 cold starts (profile build, after warm-up), no frame between the splash and S-01 lacks the mark.
- [ ] AC2 — Start-up time to S-01 does not grow by more than 50 ms (WI-052's cold-start method).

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
| 2026-12-03 | Logged in WI-053 session 2 (owner rule 2026-12-01). WI-053's acceptance criteria are not affected: the splash and S-01 are each checked against `A-S01-Launch`. |
