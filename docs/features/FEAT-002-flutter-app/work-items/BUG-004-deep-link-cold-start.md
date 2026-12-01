# BUG-004 — The `offbeat://now-playing` link opens Home on a cold start

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Done |
| Depends on | WI-027 (Done) |
| Related | WI-027 session 1 (found on the API 37 emulator; execution log), ADR-003 (routing, deep links), ADR-006 (audio_service, `AudioServiceActivity`), WI-050 (widgets use the link) |
| Prompt | The owner's instruction of 2026-12-01 "BUG-004 — The `offbeat://now-playing` link opens Home on a cold start" (summarised in §2–§4) |
| Related ADR | ADR-003 |
| Created | 2026-12-01 |
| Started | 2026-12-01 |
| Closed | 2026-12-01 |

**Owner decision (2026-12-01):** the BACKLOG "Proposed / parked" item "Deep link `offbeat://now-playing` on a cold start…" becomes BUG-004 and is fixed now, before WI-028. Reason: the notification and later the widgets rely on this link, the cause is already known, and the fix is one Kotlin file; leaving it to WI-050 would keep a known broken path for 20+ WIs.

## 1. Objective

`offbeat://now-playing` opens the Now Playing placeholder in the stored mode's shell however the app is started: cold start, a new activity on audio_service's running engine, or the app in the background. A normal launcher start and a notification tap without a link behave as before.

## 2. Scope

**In scope**
- `MainActivity` (extends audio_service's `AudioServiceActivity`): on a cold start, give Flutter the full `offbeat://…` URI as the initial route (not only its path); when a new activity attaches to an engine that is already running, push the link as route information.
- Device checks on the API 37 emulator with `adb shell am start -W -a android.intent.action.VIEW -d offbeat://now-playing <package>`: (a) cold start (`am force-stop`), first run complete; (b) app closed with Back, process and engine alive; (c) app in the background; (d) first run not complete → `/start`; (e) normal launcher start → the chosen mode's Home. (a)–(c) in both modes, screenshots saved.

**Out of scope**
- Renaming the package or moving `MainActivity.kt` (app identifier: WI-053).
- The Dart side (`DeepLinks`, redirects) unless the device checks show it needs a change.
- The notification's own tap intent and the widgets (WI-050).

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| `android/app/src/main/kotlin/com/example/offbeat_music/MainActivity.kt` | Modify |
| `lib/app/routes/**`, `test/app/**` | Modify, only if the Dart side needs a change |
| This file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | New / Modify |
| `docs/architecture/ARCHITECTURE.md` (+ history snapshot first) | Modify, only if the start-up or routing structure changes |
| `screenshots/BUG-004/` | New (evidence) |
| Generated from an allowed change; the `README.md` of a folder code is added to | Modify (standing rule) |

Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [x] AC1 — (a), (b) and (c) open the Now Playing placeholder in the current mode's shell in both modes; (d) lands on `/start` (first run is not skipped, as WI-027's redirect decides); (e) a normal launcher start opens the chosen mode's Home.
- [x] AC2 — WI-027's deep link and redirect tests (`test/app/routes/deep_link_test.dart`, `redirects_test.dart`) still pass unchanged.

## 5. Definition of done

- [x] All acceptance criteria met with evidence (screen reached for each check, screenshots in `screenshots/BUG-004/`)
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [x] Tests added/updated for new logic (Kotlin only, no Dart change: the device checks are the evidence; the project has no Android unit tests)
- [x] ARCHITECTURE.md updated (snapshot first) only if the structure changed: it did (how the link reaches the router at start-up): v1.21, snapshot `ARCH-023`
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `BUG-004: The offbeat://now-playing link opens Home on a cold start`

---

## 6. Before (filled when starting)

Started 2026-12-01. No WI or BUG was `In Progress` (BACKLOG: last closed WI-027; next `Ready` WI-028). Git tree clean at `c51e3d8`.

| File | Now |
|---|---|
| `android/app/src/main/kotlin/com/example/offbeat_music/MainActivity.kt` | `MainActivity : AudioServiceActivity()`; only `configureFlutterEngine` (adds `MusicLibraryPlugin`, `SourceCheckPlugin`). No initial route, no deep-link handling of its own |

**Current behaviour** (WI-027 execution log, session 1, Pixel 8 emulator API 37, Studio, first run done):
- App running + `am start -d offbeat://now-playing` → `/x/home/now-playing` ✔ (Flutter's `onNewIntent` pushes the whole URI as route information).
- Cold start (`am force-stop`, then the link) → `/x/home` ✘.
- Activity closed with Back, process alive, then the link → `/x/home` ✘.

**Cause** (from WI-027 and the sources): audio_service 0.18.19 creates its cached engine in `AudioServicePlugin.getFlutterEngine(context)`, called from `AudioServiceActivity.provideFlutterEngine`. It sets the engine's initial route from `activity.getInitialRoute()`, and only when that is null from `intent.data.getPath()` (+ query): for `offbeat://now-playing` the path is empty ("now-playing" is the host), so Dart starts at an empty route and the redirect sees no link. When a new activity attaches to the engine that is already running, Flutter 3.47's `FlutterActivityAndFragmentDelegate.doInitialFlutterViewRun()` returns early (`isExecutingDart()`), so the intent's link is never sent at all. The Dart side handles both a full-URI initial route and a pushed route (`DeepLinks`, tested in `deep_link_test.dart`).

**Checks at start** (emulator closed): `flutter analyze` → No issues found (12.0 s); `flutter test` → 1326 passed, 0 failed (1 min 14 s).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Started (owner decision above). BACKLOG: row added `In Progress`, the Proposed row marked "taken into BUG-004", the open question removed from "Waiting for the owner", next BUG id BUG-005. |
| 2026-12-01 | **Sources read.** audio_service 0.18.19 `AudioServicePlugin.getFlutterEngine` (initial route = `activity.getInitialRoute()`, else `data.getPath()` + query, else `/`; the engine is cached and kept until `AudioService.onDestroy`). Flutter 3.47.2 `FlutterActivityAndFragmentDelegate`: `doInitialFlutterViewRun()` returns when Dart already runs; `onNewIntent()` pushes `data.toString()` (the whole URI) when `shouldHandleDeeplinking()` (default true, no meta-data in the manifest). So only the cold start and the new-activity-on-a-running-engine cases need code; the running case already works. |
| 2026-12-01 | **Fix** (`MainActivity.kt`, the only code change): `getInitialRoute()` returns the whole `offbeat://` URI of the intent (else `super`), which audio_service uses when it creates its engine; `onCreate` notes whether audio_service's engine was already in `FlutterEngineCache` and, if so (and not a recreated activity, `savedInstanceState == null`), pushes the URI with `navigationChannel.pushRouteInformation`, as Flutter does in `onNewIntent`. Only the `offbeat` scheme, only when `shouldHandleDeeplinking()`; not when the intent has `FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY` (a relaunch from Recents hands back the task's first intent, so an old link would open Now Playing again; such a relaunch behaves as before). No Dart change needed. |
| 2026-12-01 | **Device checks**, Pixel 8 emulator API 37 (`sdk_gphone16k_arm64`), debug build installed over the existing data (first run done, 62 tracks); three warm-up launches first. Mode and first run set in `FlutterSharedPreferences.xml` with `run-as` while the app was stopped. The screen reached read with `uiautomator dump` (the placeholder's location) and saved as a screenshot (`screenshots/BUG-004/`). Link command: `adb shell am start -W -a android.intent.action.VIEW -d offbeat://now-playing com.example.offbeat_music`. For (b) with the engine alive, playback was needed: with nothing playing, audio_service stops its service when the activity closes and destroys the engine, so the next activity starts a new engine in the same process (logged as b0; `main()` ran again: start-up lines in logcat). A session row (`playback_sessions`, three test tones) was written as in BUG-003, then `cmd media_session dispatch play` → PLAYING, then Back: no activity left, AudioService running, PLAYING; after the link no start-up lines (same engine) and still PLAYING. Results in §8. |
| 2026-12-01 | Also checked: a notification tap (audio_service's content intent: `MainActivity`, action `com.ryanheise.audioservice.NOTIFICATION_CLICK`, no data, sent with `am start`) while playing, after Back (WARM, same engine) and from the background (HOT) → `/s/home`, as before; a link intent with `FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY` on a cold start → `/s/home`. The app's settings were put back to Studio, first run done; emulator closed before `flutter test`. |
| 2026-12-01 | **Checks** (emulator closed): `dart format --set-exit-if-changed .` 0 of 333 files changed; `flutter analyze` no issues (10.9 s); `flutter test` 1326 passed, 0 failed (1 min 18 s; same count as before: no Dart change); `deep_link_test.dart` + `redirects_test.dart` 19 passed, files unchanged (`git diff test/` empty). `flutter build apk --debug` compiles the Kotlin change. |
| 2026-12-01 | ARCHITECTURE.md v1.21 (snapshot `ARCH-023` first): §3 Android host (`MainActivity.kt`) and the §6 deep-link note, which described the gap as open. |

## 8. After (filled when closing)

Closed 2026-12-01.

**Files**

| File | Change |
|---|---|
| `android/app/src/main/kotlin/com/example/offbeat_music/MainActivity.kt` | `getInitialRoute()` (whole `offbeat://` URI), `onCreate` (push the link when attaching to a running engine), `deepLink(intent)` (scheme, `shouldHandleDeeplinking()`, not from Recents) |
| `docs/architecture/ARCHITECTURE.md` (+ new `history/ARCH-023-2026-12-01.md`) | v1.21: §3 Android host, §6 deep-link note, revision row |
| `screenshots/BUG-004/` (new, 15 PNGs) | Evidence below |
| This file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | Records |

Nothing in `lib/` or `test/` changed; nothing deleted; package not renamed, `MainActivity.kt` not moved.

**Summary.** `offbeat://now-playing` now opens Now Playing in the stored mode's shell on a cold start and when a new activity attaches to audio_service's running engine, as it already did while the app ran. A launcher start, a notification tap and a relaunch from Recents behave as before.

**Device results** (Pixel 8 emulator API 37; screen = the placeholder's location)

| Check | Studio | Simple | Screenshots |
|---|---|---|---|
| (a) cold start (`am force-stop`), first run done | COLD → `/x/home/now-playing` ✔ (Back → `/x/home`) | COLD → `/s/home/now-playing` ✔ (Back → `/s/home`) | `a-cold-studio.png`, `a-cold-studio-back.png`, `a-cold-simple.png` |
| (b) closed with Back while playing: process, service and engine alive | WARM, same engine, still playing → `/x/home/now-playing` ✔ | WARM, same engine, still playing → `/s/home/now-playing` ✔ | `b-back-engine-alive-studio.png`, `b-back-engine-alive-simple.png` |
| (b0) closed with Back, nothing playing: process alive, engine destroyed by audio_service | WARM, new engine → `/x/home/now-playing` ✔ | WARM, new engine → `/s/home/now-playing` ✔ | `b0-back-engine-recreated-studio.png`, `b0-back-engine-recreated-simple.png` |
| (c) in the background (HOME key, app on its Home) | HOT → `/x/home/now-playing` ✔ | HOT → `/s/home/now-playing` ✔ | `c-background-studio.png`, `c-background-simple.png` |
| (d) first run not finished (no mode / Simple chosen) | — | COLD → `/start`, then Launch → S-02 Welcome both times ✔ (first run not skipped; the link is dropped as WI-027 decided) | `d-first-run-no-mode.png`, `d-first-run-mode-chosen.png` |
| (e) launcher start | `/x/home` ✔ | `/s/home` ✔ | `e-launcher-studio.png`, `e-launcher-simple.png` |
| Notification tap, no link (after Back while playing; from background) | — | `/s/home` both ✔ (unchanged) | `notification-tap-after-back-simple.png` |
| Link from Recents (`FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY`), cold | — | `/s/home` ✔ (old link not followed) | `recents-guard-simple.png` |

**Acceptance criteria — evidence**

| AC | Result | Evidence |
|---|---|---|
| AC1 | ✔ | Table above: (a), (b) (and b0), (c) in both modes → Now Playing in the stored mode's shell; (d) → `/start` → Welcome; (e) → the mode's Home |
| AC2 | ✔ | `test/app/routes/deep_link_test.dart` and `redirects_test.dart` unchanged, 19 passed; full suite 1326 passed |
| iOS | N/A (ADR-009) | — |

**Verification** (emulator closed): `dart format --set-exit-if-changed .` 0 changed; `flutter analyze` no issues; `flutter test` 1326 passed, 0 failed.

**Follow-up WIs created:** none. Note for WI-050: a widget's `PendingIntent` should not add `FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY` (it never does by default).
