# WI-019 — Spike: reading the music library on Android and iOS

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | B |
| Status | Done (Android only, ADR-009) |
| Depends on | WI-014; ADR-005 accepted |
| Prompt | `../prompts/WI-019.prompt.md` |
| Related ADR | ADR-005, ADR-006 |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

Prove, with throwaway code, that the approach in ADR-005 works on both platforms before WI-022 builds it properly: list tracks from the system library, get artwork, and play one item through just_audio.

## 2. Scope

**In scope**
- Minimal Kotlin method channel: permission + `MediaStore.Audio` query (first 50 rows) + one embedded artwork
- Minimal Swift method channel: media library permission + `MPMediaQuery.songs()` (first 50 with `assetURL`) + one artwork
- Playing one Android `content://` URI and one iOS `ipod-library://` URL with just_audio
- A written report

**Out of scope**
- Production code, error handling, database writes
- Background playback

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| spikes/library_access/** (a separate tiny Flutter app or a branch-free folder excluded from the main build) | New |
| docs/features/FEAT-002-flutter-app/spike-WI-019-library-access.md | New |
| docs/decisions/ADR-005-music-source-local-library.md | Modify (a "Spike result" section only) |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [x] AC1 — On an Android emulator or device with ≥ 50 audio files, the spike lists them with title, artist, album, duration and plays one.
- [x] AC2 — N/A (ADR-009). On an iOS device with synced, non-DRM music (the simulator has no music library; if no device is available, say so and stop), the spike lists items with an asset URL and plays one.
- [x] AC3 — The report records: device and OS versions, permissions and plist/manifest keys needed, query time for the items found, what failed, and a recommendation.
- [x] AC4 — If any part of ADR-005 does not hold, the WI stops as `Blocked` and asks the owner to revise ADR-005 before WI-022.

## 5. Definition of done

- [x] All acceptance criteria met with evidence (AC2 N/A, ADR-009)
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-019: Spike: reading the music library on Android and iOS`

---

## 6. Before (filled when starting)

Recorded 2026-11-30 at commit `29b2d3e` (WI-018), working tree clean.

| File / folder | Current state |
|---|---|
| `spikes/library_access/**` | Does not exist. The repo has no `spikes/` folder; the main app has no native library code and no audio package |
| `docs/features/FEAT-002-flutter-app/spike-WI-019-library-access.md` | Does not exist |
| `docs/decisions/ADR-005-music-source-local-library.md` | Accepted; no "Spike result" section |
| `docs/architecture/ARCHITECTURE.md` | v1.5 (WI-018); §6 lists "Music source on the device (ADR-005): spike WI-019" as open |
| `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | WI-019 `Ready`; no WI-019 entry |

Checks before any change:

- `dart format --set-exit-if-changed .`: 86 files, 0 changed, exit 0
- `flutter analyze`: No issues found
- `flutter test`: 450 tests, all passed

Devices available: Android emulator `Pixel_8` (AVD, not running); iOS simulator iPhone 17 Pro (iOS 26.2, booted; has no music library). No physical iOS device connected.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started (session 1 of 3, prompt handed over in chat: spike app and Android library query). Dependencies checked: WI-014 Done, ADR-005 Accepted, no other WI In Progress. |
| 2026-11-30 | Spike app created with `flutter create --empty --platforms android,ios` as `spikes/library_access/` (package `library_access_spike`, own `pubspec.yaml`, no packages added). Kotlin channel `offbeat.spike/library` in `MainActivity.kt`: `requestAccess` (`READ_MEDIA_AUDIO` on API 33+, `READ_EXTERNAL_STORAGE` with `maxSdkVersion="32"` below; both in the manifest), `queryTracks` (`MediaStore.Audio.Media.EXTERNAL_CONTENT_URI`, `IS_MUSIC != 0`, sorted by title, first 50 rows: id, title, artist, album, duration, `content://` URI; timed around query + cursor walk on a worker thread), `artwork` (`MediaMetadataRetriever.embeddedPicture`). Dart: `lib/src/library_channel.dart`, `lib/main.dart`; 9 tests (parsing, channel calls, page) with fictional rows. |
| 2026-11-30 | Test audio: `tool/make_test_audio.sh --push` makes 60 fictional sine-wave MP3s (6 artists × 2 albums × 5 tracks, 3–8 s, ID3v2 tags, embedded JPEG cover on odd albums) in the ignored `build/test_audio/`, pushes them to `/sdcard/Music/OffbeatSpike` and calls MediaProvider `scan_volume`; `content query` then returned all 60 rows. |
| 2026-11-30 | Android result on emulator Pixel 8 AVD (`sdk_gphone16k_arm64`, Android 17, API 37), debug build: the system prompt "access music and audio" appeared, Allow → `READ_MEDIA_AUDIO: granted=true`. Lists **50 of 60** tracks with title, artist, album and duration (rows 1–50 checked on screen). **Query time** (native query + cursor walk, 50 rows): **68.0 ms** first (cold), then **5.2, 8.6, 3.4 ms**. One embedded artwork (Test Song 01, 764-byte JPEG): 50.9 ms cold, 8.0 ms warm. Screenshots in `spikes/library_access/evidence/`. Main project unaffected: root `dart format` 90 files / 0 changed (the 4 spike files included, clean), root `flutter analyze` no issues, root `flutter test` 450 passed, so `analysis_options.yaml` was not changed. Spike: `flutter analyze` no issues, `flutter test` 9 passed. |
| 2026-11-30 | Session 1/3 done: spike app under `spikes/library_access/`, Kotlin channel (permission, `MediaStore.Audio` first 50 rows, one embedded artwork), 60 generated test files on the emulator, 50 of 60 listed with query 68.0 ms cold / 3.4–8.6 ms warm; playback (AC1 second half), iOS (AC2), report (AC3) and ADR-005 note not started by design; next: session 2 — Android playback and iOS library query. |
| 2026-11-30 | Session 2 started: WI-019 In Progress, log said "Session 1/3 done". Devices: Android emulator Pixel 8 AVD (`sdk_gphone16k_arm64`, Android 17, API 37) running; iOS simulator iPhone 17 Pro (iOS 26.2); `flutter devices` and `xcrun devicectl list devices` show **no physical iPhone** (USB or wireless). |
| 2026-11-30 | Android playback: added `just_audio: ^0.10.6` to the spike only (latest stable on pub.dev, published 2026-06-29; named in ADR-005/ADR-006; resolved with `audio_session` and `rxdart` as transitive packages; main app `pubspec.yaml` untouched). Dart: `lib/src/track_player.dart` (`TrackPlayer` interface + `JustAudioTrackPlayer` = `AudioPlayer.setUrl(uri)` then `play()`), tap a row to play, now-playing row with load time, length, position and a Stop button (48 dp `IconButton`); `formatDuration` shared with the track label. 7 new tests (fake player: plays the row's `content://` URI, stop, load failure, dispose; `formatDuration`; iOS `skipped` count parsing and display), spike total 16 passed. |
| 2026-11-30 | Android result (debug build, same emulator, `READ_MEDIA_AUDIO` granted): tapping "Test Song 05" played `content://media/external/audio/media/<id>` through just_audio/ExoPlayer: **load 804 ms cold** (first player and codec init), then **150 ms and 117 ms** for the next two tracks; position advanced to the end (0:08, 0:05, 0:06). Logcat for the app: `c2.android.mp3.decoder` configured, `AudioTrack stop` after 354,240 / 221,760 / 265,536 frames (= 8.03 / 5.03 / 6.02 s at 44.1 kHz, i.e. whole files), audio focus `USAGE_MEDIA/CONTENT_TYPE_MUSIC` requested by `audio_session`; no errors. Stop cleared the now-playing row. No extra manifest key was needed for playback. Query this run: 50 of 60 rows in 143.3 ms cold; artwork 40.4 ms. Evidence: `evidence/android-04-playing-content-uri.png`, `evidence/android-05-playing-warm.png`. **AC1 met** (list + play). |
| 2026-11-30 | iOS channel written (cannot be verified without a device): `ios/Runner/AppDelegate.swift` registers `offbeat.spike/library` in `didInitializeImplicitFlutterEngine` (kept in the existing file so the Xcode project file is not edited): `platformInfo`, `requestAccess` (`MPMediaLibrary.authorizationStatus` / `requestAuthorization`; denied/restricted → false), `queryTracks` (`MPMediaQuery.songs().items` on a background queue, timed; first 50 with an `assetURL`; items without one counted as `skipped`; `persistentID` sent as Int64 bit pattern), `artwork` (item by `MPMediaItemPropertyPersistentID`, `artwork.image(at: 300×300)` as JPEG). `Info.plist`: `NSAppleMusicUsageDescription` added. `flutter build ios --simulator --debug` builds; on the iPhone 17 Pro simulator the channel answers `platformInfo` ("iOS 26.2 · iPhone (arm64)", `evidence/ios-sim-01-channel-only.png`). The library query was not run there: the simulator has no music library, so it would prove nothing for AC2. |
| 2026-11-30 | Checks: spike `dart format .` clean, `flutter analyze` no issues, `flutter test` 16 passed. Root `dart format --set-exit-if-changed .` 91 files / 0 changed, `flutter analyze` no issues, `flutter test` 450 passed. Unfinished by design: iOS listing/playback (AC2), report (AC3), ADR-005 spike result (AC4), ARCHITECTURE.md package note and CHANGELOG (close-out). |
| 2026-11-30 | **Blocked** (AC2): no real iPhone available. Needed to resume: an iPhone (iOS 15.0 or later, the spike's deployment target) with music synced from Finder/Music that is not DRM-protected (purchased iTunes or own imported files, downloaded to the device; Apple Music subscription tracks have no `assetURL`), connected by USB and trusted, Developer Mode on, and a development team selected for the spike's Runner target in Xcode. Then run `flutter run -d <iPhone>` in `spikes/library_access`. Nothing in ADR-005 has failed so far; the Android half holds. |
| 2026-11-30 | Session 2/3 done: Android `content://` playback through just_audio works (804 ms cold / 117–150 ms warm load, whole files played), Swift channel (authorisation, `MPMediaQuery.songs()` first 50 with `assetURL`, one artwork) written and building, `NSAppleMusicUsageDescription` added; iOS listing not verified because no iPhone is connected, WI set to Blocked; next: session 3 — iOS playback, report, ADR-005 result. |
| 2026-11-30 | Resumed: owner decided Android only (ADR-009, 2026-11-30); iOS criteria N/A |
| 2026-11-30 | Session 3: report `spike-WI-019-library-access.md` written; ADR-005 "Spike result" section added (nothing on Android contradicts ADR-005, so no Blocked/owner question); ARCHITECTURE.md v1.6 (snapshot `ARCH-008`, platforms Android only, `spikes/` recorded); BACKLOG Next IDs corrected (ADR-010, ARCH-009). No spike code changed and the emulator was not re-run in this session: AC1 evidence is from sessions 1–2. `devtools_options.yaml` (created by DevTools at the repo root, untracked) is not on the file list and was left untracked. |

## 8. After (filled when closing)

Closed 2026-11-30 (session 3 of 3). Android only (ADR-009): every iOS step skipped from session 3 on.

**Files created**

| File | Purpose |
|---|---|
| `spikes/library_access/**` | Throwaway Flutter app (`library_access_spike`, own `pubspec.yaml`, `just_audio` 0.10.6 spike-only). Kotlin channel `offbeat.spike/library` in `android/app/src/main/kotlin/com/example/library_access_spike/MainActivity.kt`; manifest permissions; Dart `lib/main.dart`, `lib/src/library_channel.dart`, `lib/src/track_player.dart`; tests `test/library_channel_test.dart`, `test/spike_page_test.dart`; `tool/make_test_audio.sh`; `evidence/*.png`. Also the session-2 Swift channel in its `ios/Runner/AppDelegate.swift` + `Info.plist` key (unverified, not pursued, ADR-009). The root `ios/` was not touched |
| `docs/features/FEAT-002-flutter-app/spike-WI-019-library-access.md` | Spike report |
| `docs/architecture/history/ARCH-008-2026-11-30.md` | Snapshot of ARCHITECTURE.md v1.5 |

**Files modified**: `docs/decisions/ADR-005-music-source-local-library.md` ("Spike result" section only), `docs/architecture/ARCHITECTURE.md` (v1.6), `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, this file. **Deleted**: none. Main app `lib/`, `test/`, `pubspec.yaml`, `analysis_options.yaml`: unchanged.

**Summary**: ADR-005 option B works on Android: `READ_MEDIA_AUDIO`, `MediaStore.Audio` query, embedded artwork through `MediaMetadataRetriever`, `content://` playback through just_audio. Recommendation for WI-022 in the report §9.

**Verification (session 3, 2026-11-30)**

| Check | Spike (`spikes/library_access`) | Root (main app) |
|---|---|---|
| `dart format --set-exit-if-changed .` | 5 files, 0 changed, exit 0 | 91 files, 0 changed, exit 0 |
| `flutter analyze` | No issues found | No issues found |
| `flutter test` | 16 passed | 450 passed (unchanged from the Before count) |

The prompt's Verification asks for no screenshots; the Android screenshots from sessions 1–2 are in `spikes/library_access/evidence/`.

**Acceptance criteria evidence**

| AC | Result | Evidence |
|---|---|---|
| AC1 (Android: list ≥ 50 with title, artist, album, duration; play one) | Met | Pixel 8 AVD, Android 17 / API 37, 60 generated tracks: 50 of 60 listed with all four fields (`evidence/android-01-list-cold.png`, `-02-list-end-warm.png`, `-03-warm-queries.png`); `content://` played to the end through just_audio, logcat whole-file frame counts (`evidence/android-04-playing-content-uri.png`, `-05-playing-warm.png`); log rows of sessions 1–2 |
| AC2 (iOS device: list with asset URL, play one) | N/A (ADR-009) | Swift channel written and built for the simulator in session 2 (`evidence/ios-sim-01-channel-only.png`), never run against a library; not pursued |
| AC3 (report: device/OS, permissions and keys, query time, failures, recommendation) | Met | `docs/features/FEAT-002-flutter-app/spike-WI-019-library-access.md` §3 device/OS, §4 permissions and manifest keys, §6 query/artwork/load times, §8 what failed or was not shown, §9 recommendation for WI-022 |
| AC4 (stop as Blocked if ADR-005 does not hold) | Met: ADR-005 holds on Android, no stop needed | ADR-005 "Spike result" section; report §8 "Nothing on Android failed". The earlier Blocked state was for the missing iPhone, resolved by ADR-009 |

**Residual notes**: the API 24–32 `READ_EXTERNAL_STORAGE` path, a full scan of a large library and real-phone codecs were not exercised (report §8); WI-022 should cover them. The BACKLOG Proposed row about reading iOS "Reduce transparency" is moot under ADR-009 (owner to cancel).
