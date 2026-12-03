# WI-053 — Release readiness: identity, icon, splash, store builds

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | G |
| Status | Done |
| Depends on | WI-052 |
| Prompt | `../prompts/WI-053.prompt.md` |
| Related ADR | ADR-001 |
| Created | 2026-11-30 |
| Started | 2026-12-03 |
| Closed | 2026-12-03 |

## 1. Objective

The app has its final identity and builds for release on both platforms: name, identifier chosen by the owner, icon, splash, permission texts, version, licences, README.

## 2. Scope

**In scope**
- Ask the owner for the app identifier (FEAT-002 Q3); apply it on Android and iOS
- App icon from the Offbeat mark on the Launch artboard (generated with `flutter_launcher_icons` or by hand)
- Native splash matching S-01
- Permission reason texts reviewed against `design-direction.md` §8 (voice)
- Release build configs; signing left to the owner (documented)
- README: what the app is, how to build, how the docs process works

**Out of scope**
- Publishing to the stores

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| android/**, ios/** (identity, icons, splash, configs) | Modify |
| pubspec.yaml | Modify |
| README.md | Modify |
| assets/branding/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [x] AC1 — `flutter build appbundle --release` (unsigned or debug-signed) and `flutter build ipa --no-codesign` succeed. (Android ✔; ipa N/A, ADR-009)
- [x] AC2 — No `com.example` remains anywhere (`grep -r com.example android ios` is empty). (android ✔; ios N/A, ADR-009)
- [x] AC3 — Icon and splash screenshots on both platforms compared with `A-S01-Launch`. (Android ✔; iOS N/A, ADR-009)
- [x] AC4 — README updated.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-053: Release readiness: identity, icon, splash, store builds`

---

## 6. Before (filled when starting)

Recorded 2026-12-03 at the start of session 1 (`git status` clean at `2df8859`, WI-052; no other WI In Progress; WI-052 Done; ADR-001 Accepted, amended by ADR-009).

- **Files that will change and what they do now**
  - `android/app/build.gradle.kts`: `namespace` and `applicationId` = `com.example.offbeat_music` (template TODO comment); release build signed with the debug key (template TODO), no way to give an upload key.
  - `android/app/src/main/kotlin/com/example/offbeat_music/**` (11 files: `MainActivity.kt`; `library/` MusicLibraryPlugin, MediaStoreReader; `player/` Output, Screen, SourceCheck, Waveform plugins; `widgets/` WidgetActionReceiver (intent actions `com.example.offbeat_music.widgets.PLAY_PAUSE` / `NEXT` / `PREVIOUS`), OffbeatWidgetProviders, WidgetState, OffbeatWidgetViews): package `com.example.offbeat_music…`. Method channels (`offbeat/...`) and the notification channel (`offbeat.playback`) do not contain the id.
  - `android/app/src/main/AndroidManifest.xml`: `android:label="offbeat_music"`; activity and receivers named relatively (`.MainActivity`, `.widgets.*`), so they follow `namespace`.
  - `lib/features/widgets/data/widget_store.dart`: `OffbeatWidgetProviders._package = 'com.example.offbeat_music.widgets'` (the provider class names home_widget redraws).
  - `android/app/src/main/res/mipmap-*/ic_launcher.png`: Flutter's template icon; no adaptive icon. `res/drawable/ic_stat_offbeat.xml`: the mark in one colour, marked "placeholder until WI-053". Splash (WI-026): `splash_mark.xml`, `launch_background.xml`, `values(-v31)/styles.xml`; on Android 12+ the system splash goes before Flutter's first frame (BACKLOG Proposed "Native splash hand-over", owner to decide in WI-026 or WI-053).
  - `README.md`: Flutter's template text. `assets/branding/`: does not exist. `pubspec.yaml`: `name: offbeat_music`, `version: 1.0.0+1`.
- **Current test status**: `flutter analyze` → No issues found (12.6 s). `flutter test` (emulator closed, `adb devices` empty) → **All tests passed, +3077**. `dart format`: clean.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Session 1 — docs: BUG-015 logged `Deferred` (daily-mix recomputation slows Studio's first scan of 10 000 tracks to 14–18 s against Simple's 8–9 s; owner's fix recorded) and the BACKLOG Proposed row "Daily mixes on large libraries" closed as "taken into BUG-015". FEAT-002 Q3 answered by the owner (2026-12-03): `com.invospec.offbeatmusic`, name Offbeat; recorded in BACKLOG "Waiting for the owner" and `requirement.md` §6 (owner's instruction; `requirement.md` is outside §3's list). |
| 2026-12-03 | Session 1 — identity: `namespace` and `applicationId` = `com.invospec.offbeatmusic` (`build.gradle.kts`); the 11 Kotlin files moved with `git mv` to `kotlin/com/invospec/offbeatmusic/` with their `package` / `import` lines and the widget intent actions (`com.invospec.offbeatmusic.widgets.PLAY_PAUSE` / `NEXT` / `PREVIOUS`); manifest label `Offbeat` (the manifest names classes relatively, so nothing else changed there). The Dart side names the widget providers for home_widget, so `lib/features/widgets/data/widget_store.dart` (`OffbeatWidgetProviders._package`) changed too — outside §3's list, taken as covered by the owner's "update every reference" (owner instruction: no questions, recommended option); guard test added: `test/features/widgets/data/widget_provider_names_test.dart` (the Dart names are under the Gradle id and are classes in the Kotlin package). Dart package `offbeat_music` kept. `grep -r com.example android` → empty. |
| 2026-12-03 | Session 1 — emulator (Pixel_8 API 37, debug build): `com.example.offbeat_music` was no longer installed for the user (WI-052's integration run had removed it; `run-as` "unknown package", so no data to keep); `adb uninstall com.example.offbeat_music` → Success, then `com.invospec.offbeatmusic` installed. First run from a fresh install: Welcome → Studio → Music access → system dialog "Allow **Offbeat** to access music and audio" → scan 142 songs in 21 albums → Home ✔. Playback from Library → Songs: media session `PLAYING`, notification on channel `offbeat.playback` from `com.invospec.offbeatmusic` with the mark ✔. `offbeat://now-playing` with the app in the background and on a cold start (`am force-stop`) → Now Playing ✔. Widgets: the picker lists "Offbeat — Small, Wide, Large, with the queue" (with the new icon); Wide placed → shows the current song; its play / pause drives the session (PLAYING → PAUSED) ✔. Screenshots: `docs/features/FEAT-002-flutter-app/screenshots/WI-053/s1-*.png`. |
| 2026-12-03 | Session 1 checks (emulator closed): `dart format .` 0 changed; `flutter analyze` No issues found; `flutter test` All tests passed (+3079). |
| 2026-12-03 | Session 1/3 done: BUG-015 logged, app id `com.invospec.offbeatmusic` and name Offbeat applied on Android (Gradle, Kotlin package move, widget actions and provider names), checked on the emulator (first run, playback with the notification, the now-playing link, widgets); next: session 2 — Icon, splash, permission texts. Not finished by design: the icon / splash files already drafted in this sitting (`assets/branding/`, adaptive icon, `MainActivity` splash hold, README, signing config) are verified and logged in sessions 2 and 3. |
| 2026-12-03 | Session 2 — icon (by hand, no new package): the S-01 mark (`A-S01-Launch`: 140 × 92, record `#F2C14E` circle 92 at x 48, sleeve `#F4EEE6` 92 × 92 corners 12, bg `#131110`; the same geometry as `OffbeatMark` and `splash_mark.xml`). Adaptive icon (API 26+): `mipmap-anydpi-v26/ic_launcher.xml` (bg `@color/offbeat_bg`, `drawable/ic_launcher_foreground.xml`, `drawable/ic_launcher_monochrome.xml` for Android 13 themed icons, the one-colour shape of `ic_stat_offbeat.xml`). Scale tried on the launcher: 0.45 and 0.42 crowded the 72 dp circle → **0.36** (50.4 × 33.1 dp, about Material's 48 dp logo keyline; farthest point 25.2 dp, safe zone 33 dp). Legacy PNGs (`mipmap-*dpi/ic_launcher.png`, 48–192 px) and the Play icon `assets/branding/offbeat-icon-512.png` drawn by `assets/branding/generate_icons.py` (pure Python, 4 × 4 supersampling); `assets/branding/offbeat-mark.svg` + `README.md`. `ic_stat_offbeat.xml` kept as the final notification icon (comment updated). |
| 2026-12-03 | Session 2 — splash: S-01 compared with `A-S01-Launch` on the API 37 emulator (profile build): mark, name and glow match (`s2-s01-launch-android.png` against `design/previews/acoustic-1-first.png`); the system splash (WI-026) shows the same mark at the same size on `#131110` (Android's splash takes a flat colour, so no glow) (`s2-splash-android.png`). Tried the BACKLOG option "Native splash hand-over" (a pre-draw hold in `MainActivity` until `onFlutterUiDisplayed`, 3 s limit): 30 fps recordings with and without it both show the splash fading to a plain dark window for ≈ 230–330 ms before S-01 → the hold had no effect (Android already holds its splash until the first draw) and was **removed** (`MainActivity.kt` differs from WI-052 only by its package); the gap is Flutter's first frame lacking S-01 → **BUG-016 logged `Deferred`** (`s2-splash-gap-android.png`); the Proposed row closed as "taken into BUG-016". |
| 2026-12-03 | Session 2 — permission texts reviewed against `design-direction.md` §8 (plain verbs, sentence case, say what happened and how to fix it): Android has no manifest reason strings; the app's own texts already pass — S-03 "Let Offbeat find your music" / "Offbeat reads the songs stored on this phone so you can play them here. Nothing leaves your phone." / "Allow access" / "Not now"; refused: "Offbeat can't read the songs on this phone. Open settings, choose Permissions, and allow Music and audio."; notification channel "Playback" / "What's playing, with controls"; the system dialog now names the app "Offbeat". No text changed. Merged manifest checked: `INTERNET` comes only from `src/debug` / `src/profile` (Flutter tooling; release checked in session 3); `ACCESS_NETWORK_STATE` (media3 1.4.1) and `RECEIVE_BOOT_COMPLETED` (WorkManager 2.11.2) are normal permissions brought by those libraries, grant no network access, and stay (removing them risks the libraries). |
| 2026-12-03 | Session 2 checks (emulator closed): `dart format .` 0 changed; `flutter analyze` No issues found; `flutter test` All tests passed (+3079). |
| 2026-12-03 | Session 2/3 done: adaptive + themed + legacy launcher icon and Play icon from the S-01 mark, splash checked against S-01 (hand-over gap → BUG-016, hold removed), permission texts reviewed (no change needed); next: session 3 — release build config, README, store builds, close-out. |
| 2026-12-03 | Session 3 — release config: `build.gradle.kts` signs release builds with the upload key in `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`; already ignored by `android/.gitignore` with `*.jks` / `*.keystore`) when present, else the debug key (as before). **Not verified:** a check of the `key.properties` path with a throwaway keystore in the scratchpad was blocked by the session's permission classifier; not worked around. Owner to confirm once with the real upload key (`keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab` should name it). |
| 2026-12-03 | Session 3 — store builds: `flutter build appbundle --release` → `build/app/outputs/bundle/release/app-release.aab` (72.9 MB), signer "CN=Android Debug" (no `key.properties`); release merged manifest: package `com.invospec.offbeatmusic`, label Offbeat, versionName 1.0.0 / versionCode 1, **no `INTERNET`**. `flutter build apk --release` installed on the API 37 emulator over the session-2 build (same debug key): launches (TotalTime 1093 ms), Library → Songs → plays, notification shown, `offbeat://now-playing` on a cold start → Now Playing, the Wide widget's play starts playback; logcat has no FATAL / ClassNotFound / MissingPlugin (R8 keeps the plugins). `flutter build ipa`: N/A (ADR-009). |
| 2026-12-03 | Session 3 — README rewritten (what the app is, identity table, build, checks, release signing, icon and splash, code map, how the docs process works, licences — the app's own licence is the owner's to choose; bundled licences are on the in-app licence page). ARCHITECTURE v1.57 (snapshot `history/ARCH-059-2026-12-03.md`; BACKLOG's "Next IDs" said ARCH-058, already used by WI-052, corrected to ARCH-060). CHANGELOG entry. Files outside §3's list, taken under the owner's instructions (no questions, recommended option): `lib/features/widgets/data/widget_store.dart` and its new test (session 1), `requirement.md` (session 1, owner asked), `docs/features/FEAT-002-flutter-app/screenshots/WI-053/` (evidence), BUG-015 / BUG-016 files. No generated file changed; `pubspec.yaml` unchanged (name `offbeat_music`, version `1.0.0+1` kept). |
| 2026-12-03 | Session 3 checks (emulator closed): `dart format --set-exit-if-changed .` exit 0; `flutter analyze` No issues found; `flutter test` All tests passed (+3079); `grep -r com.example android` empty. Session 3/3 done: release signing config, store builds (appbundle + release APK run), README, ARCHITECTURE v1.57, CHANGELOG; WI-053 closed. |

## 8. After (filled when closing)

**Closed 2026-12-03** (three sessions in one sitting; owner instruction: no questions, recommended options taken and logged above).

**Files**
- Modified: `android/app/build.gradle.kts` (namespace / applicationId, release signing from `key.properties`), `android/app/src/main/AndroidManifest.xml` (label Offbeat), `android/app/src/main/res/drawable/ic_stat_offbeat.xml` (comment: final), `android/app/src/main/res/mipmap-{m,h,xh,xxh,xxxh}dpi/ic_launcher.png` (new legacy icon), `lib/features/widgets/data/widget_store.dart` (provider names), `README.md`, `docs/architecture/ARCHITECTURE.md` (v1.57), `docs/changelog/CHANGELOG.md`, `docs/work-items/BACKLOG.md`, `docs/features/FEAT-002-flutter-app/requirement.md` (Q3 answer), this file.
- Moved (`git mv`, package lines only): the 11 Kotlin files `android/app/src/main/kotlin/com/example/offbeat_music/**` → `android/app/src/main/kotlin/com/invospec/offbeatmusic/**`.
- New: `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml`, `res/drawable/ic_launcher_foreground.xml`, `res/drawable/ic_launcher_monochrome.xml`, `assets/branding/{offbeat-mark.svg, offbeat-icon-512.png, generate_icons.py, README.md}`, `test/features/widgets/data/widget_provider_names_test.dart`, `docs/architecture/history/ARCH-059-2026-12-03.md`, `docs/features/FEAT-002-flutter-app/work-items/BUG-015-daily-mix-recompute-slows-scan.md`, `BUG-016-blank-frame-before-launch.md`, `docs/features/FEAT-002-flutter-app/screenshots/WI-053/*.png` (12).
- Deleted: none (the old Kotlin folder is moved).

**Summary.** Offbeat now has its final Android identity (`com.invospec.offbeatmusic`, "Offbeat"), a launcher icon made from the S-01 mark (adaptive, themed, legacy and Play), the splash checked against S-01, permission texts reviewed, a release configuration that signs with the owner's upload key when one is set up, and a README. iOS: N/A throughout (ADR-009; `ios/` untouched).

**Acceptance criteria**
- [x] AC1 — `flutter build appbundle --release` succeeds (debug-signed, 72.9 MB; release APK run on the emulator, see log). `flutter build ipa --no-codesign`: **N/A (ADR-009)**.
- [x] AC2 — `grep -r com.example android` is empty (exit 1; checked at close). The `ios` half (`ios/Runner.xcodeproj/project.pbxproj` still has `com.example.offbeatMusic`): **N/A (ADR-009)**, `ios/` not touched.
- [x] AC3 — Android: launcher icon (`s2-launcher-icon-android.png`, `s2-launcher-icon-crop-android.png`), splash (`s2-splash-android.png`) and S-01 (`s2-s01-launch-android.png`) compared with `A-S01-Launch` (`design/previews/acoustic-1-first.png`, `.dc.html` values): same mark geometry and colours; the splash has no glow (Android limitation) and the hand-over gap is BUG-016. iOS screenshots: **N/A (ADR-009)**.
- [x] AC4 — README updated.

**Verification (final, emulator closed)**: `dart format --set-exit-if-changed .` exit 0 (0 changed); `flutter analyze` No issues found; `flutter test` All tests passed (+3079; 3077 at the start plus the 2 new widget-name tests).

**Residual / for the owner**
- Confirm release signing once with the real upload key (the `key.properties` path was not exercised here, see log).
- Choose the app's own licence (README "Licences").
- BUG-015, BUG-016 (and the earlier Deferred bugs) for the bug-fix phase; WI-052 §9 phone checks before release.
