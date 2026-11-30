# Spike report — WI-019: reading the music library (Android)

| Field | Value |
|---|---|
| Work item | WI-019 (FEAT-002) |
| Decision under test | ADR-005 (music source: local library through platform channels), as amended by ADR-009 (Android only) |
| Sessions | 3, all 2026-11-30 |
| Code | `spikes/library_access/` (throwaway Flutter app, package `library_access_spike`; the main app does not import it) |
| Evidence | `spikes/library_access/evidence/android-01…05-*.png`; execution log in `work-items/WI-019-spike-library-access.md` |
| Result | **ADR-005 holds on Android.** WI-022 can build it as written |

## 1. Question

Can Offbeat list the phone's music library, read embedded artwork and play a track through just_audio, using its own thin platform channel (ADR-005 option B) instead of `on_audio_query`?

## 2. Scope after ADR-009

The owner decided on 2026-11-30 that Offbeat is Android only (ADR-009). The iOS half of the spike is not pursued:

- A Swift channel was written in session 2 (`spikes/library_access/ios/Runner/AppDelegate.swift`: `MPMediaLibrary` authorisation, `MPMediaQuery.songs()` first 50 items with an `assetURL`, one artwork; `NSAppleMusicUsageDescription` in the spike's `Info.plist`). It compiles for the simulator and answers `platformInfo` there, but it was **never run against a music library and is not pursued** (ADR-009). It stays in the throwaway folder only.
- iOS acceptance criterion AC2 and the `ipod-library://` playback check are N/A (ADR-009).

## 3. Test setup

| Item | Value |
|---|---|
| Device | Android emulator, Pixel 8 AVD (`sdk_gphone16k_arm64`, arm64, 16 KB pages) |
| OS | Android 17, API 37 |
| Build | Debug (`flutter run`), Flutter 3.47.2, Dart 3.13.2 |
| Spike SDK levels | `minSdk` / `targetSdk` / `compileSdk` = Flutter defaults (`flutter.minSdkVersion` = 24) |
| Library | 60 fictional sine-wave MP3s made by `spikes/library_access/tool/make_test_audio.sh --push`: 6 artists × 2 albums × 5 tracks, 3–8 s each, ID3v2 tags, embedded JPEG cover on odd albums. Pushed to `/sdcard/Music/OffbeatSpike`, indexed with MediaProvider `scan_volume`. No real music was used or committed |
| Packages (spike only) | `just_audio` 0.10.6 (latest stable, published 2026-06-29), with `audio_session` 0.2.4, `just_audio_platform_interface` 4.6.0, `rxdart` 0.28.0 as transitive packages. The main app's `pubspec.yaml` is unchanged |

No physical Android phone was used; AC1 allows an emulator.

## 4. Permissions and manifest keys

| Key | Where | Needed for |
|---|---|---|
| `android.permission.READ_MEDIA_AUDIO` | `AndroidManifest.xml`, requested at run time on API 33+ | Reading `MediaStore.Audio` and opening `content://` audio URIs |
| `android.permission.READ_EXTERNAL_STORAGE` with `android:maxSdkVersion="32"` | `AndroidManifest.xml`, requested at run time on API 24–32 | Same, on older Android (not exercised: the emulator is API 37) |

- The system's "access music and audio" permission dialog appeared; Allow → `READ_MEDIA_AUDIO: granted=true`.
- **Playback needed no extra key.** `content://media/external/audio/media/<id>` plays with only `READ_MEDIA_AUDIO`. No `INTERNET` permission is needed (offline app).
- Not needed by the spike, needed later by other WIs: foreground-service / notification permissions for background playback (out of scope here; ADR-006, WI-024).

## 5. Channel (what was built)

Method channel `offbeat.spike/library` in `MainActivity.kt`; Dart side `lib/src/library_channel.dart`, player `lib/src/track_player.dart`.

| Method | Implementation |
|---|---|
| `platformInfo` | OS release, API level, device, which permission applies |
| `requestAccess` | `checkSelfPermission`, else `requestPermissions`; answers in `onRequestPermissionsResult` |
| `queryTracks(limit)` | `MediaStore.Audio.Media.EXTERNAL_CONTENT_URI`, projection `_ID, TITLE, ARTIST, ALBUM, DURATION`, selection `IS_MUSIC != 0`, order `TITLE COLLATE NOCASE ASC`; first `limit` rows → `content://` URI via `ContentUris.withAppendedId`. Runs on a single worker thread, timed around query + cursor walk |
| `artwork(id)` | `MediaMetadataRetriever.setDataSource(context, uri)` → `embeddedPicture`, released in `finally`; on the worker thread |
| Playback (Dart) | `AudioPlayer.setUrl(contentUri)` then `play()` (just_audio → ExoPlayer) |

16 unit/widget tests with a fake channel, a fake player and fictional rows.

## 6. Measurements

All times from the debug build on the emulator above.

| Measurement | Cold (first call) | Warm |
|---|---|---|
| Query + cursor walk, 50 of 60 rows (session 1) | 68.0 ms | 5.2, 8.6, 3.4 ms |
| Query + cursor walk, 50 of 60 rows (session 2, new launch) | 143.3 ms | — |
| One embedded artwork (764-byte JPEG) | 50.9 ms (session 1), 40.4 ms (session 2) | 8.0 ms |
| just_audio load (`setUrl` until ready) of a `content://` URI | 804 ms (first player and codec start-up) | 150 ms, 117 ms |

Playback: three tracks played to the end (0:08, 0:05, 0:06). Logcat shows `c2.android.mp3.decoder` configured, `AudioTrack stop` after 354,240 / 221,760 / 265,536 frames (8.03 / 5.03 / 6.02 s at 44.1 kHz, i.e. whole files), and audio focus `USAGE_MEDIA / CONTENT_TYPE_MUSIC` requested by `audio_session`. No errors. Stop cleared the now-playing row.

## 7. What worked

- Permission flow on API 33+ with `READ_MEDIA_AUDIO`.
- `MediaStore.Audio` lists tracks with title, artist, album and duration (rows 1–50 checked on screen; `evidence/android-01`, `-02`, `-03`).
- Embedded artwork through `MediaMetadataRetriever` (`evidence/android-01`).
- just_audio plays `content://` URIs directly, no file path or copy needed (`evidence/android-04`, `-05`).
- Query and artwork work comfortably off the main thread; the UI never stalled.

## 8. What failed or was not shown

- **Nothing on Android failed.**
- iOS: not run (ADR-009). The Swift channel is unverified and dropped.
- `READ_EXTERNAL_STORAGE` path (API 24–32): declared but not exercised; no older emulator was run.
- Only the first 50 rows were walked; a full scan of a large library (thousands of tracks) was not timed.
- Emulator only, debug build, short generated files. Real phones with OEM media scanners, long files, other codecs (FLAC, AAC/M4A, OGG/Opus) and SD-card volumes were not tried.
- Fresh files are only listed after MediaProvider has indexed them (the spike forced this with `scan_volume`); a real user's files are normally indexed by the system already.
- Tracks without embedded artwork return `null` from `embeddedPicture` (expected; even albums in the test set have no cover).

## 9. Recommendation for WI-022

**Build ADR-005 option B on Android as written.** Concretely:

1. Keep the spike's shape: `MusicSource` (Dart interface) → one Kotlin method channel under `android/app/src/main/kotlin/.../library/`; all `ContentResolver` and `MediaMetadataRetriever` work on a background executor, answers posted to the main thread.
2. Permission: `READ_MEDIA_AUDIO` (API 33+) and `READ_EXTERNAL_STORAGE` with `maxSdkVersion="32"`, exactly as the spike's manifest. Test the API 24–32 path on an older emulator in WI-022.
3. Scan: query `MediaStore.Audio` with `IS_MUSIC != 0`, page through the cursor and stream batches to Dart (the spike's 3–9 ms per 50 warm rows suggests a few thousand rows fit in well under a second, but WI-022 must measure a full scan). Add `ALBUM_ID`, `ARTIST_ID`, `TRACK`, `YEAR`, `DATE_MODIFIED`, `GENRE` (API 30+), `RELATIVE_PATH` for folders, and use `DATE_MODIFIED` (all levels) or `MediaStore.getGeneration` (API 30+) for `scan(since:)`. None of these columns were tried in the spike.
4. Store the `content://` URI (or the `_ID`) per track; just_audio plays it as is.
5. Artwork: ~40–50 ms cold per file is too slow to call per row while scrolling. Extract once per album, on demand, cache the bytes on disk, and decode thumbnails at display size (the component kit already does this). Albums without embedded art fall back to the placeholder.
6. Expect ~0.8 s for the first `setUrl` (player and codec start-up) and ~0.1–0.15 s after; WI-024 should create the player early (at app start or first screen) so the first tap feels fast.
7. Delete `spikes/library_access/` in a later WI once WI-022 is Done (prompt constraint), recorded there.

No revision of ADR-005 is needed for Android. Its iOS parts are already superseded by ADR-009.
