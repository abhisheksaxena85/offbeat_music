# ADR-005 — Music source: local library through platform channels

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-11-30 |
| Related | FEAT-002, WI-019, WI-022 |
| Approved by user | Yes (2026-11-30, "ADR-001 to ADR-008 accepted") |

> **Amended by ADR-009 (2026-11-30): Offbeat is Android only.** Where this record mentions iOS, iPhone or the iOS simulator, ADR-009 takes precedence.

> **Amended by ADR-015 (2026-12-03, WI-057): WAV files' tags are read by the plugin**, and a WAV song named by its tags joins the artist of that name (else an app-made `wav:<n>` artist) instead of MediaStore's one "unknown" artist.

## Context

Q1 (local files, streaming or both) is still open; the plan assumes **files on the phone** (FEAT-002 A1). Simple and Studio both need: songs, albums, artists, genres, folders, artwork, file paths, and on Android permission to read audio.

The best-known Flutter plugin for this, `on_audio_query`, had its last release (2.9.0) on 2023-05-15 and does not support Swift Package Manager; forks exist but are maintained by individuals.

## Options considered

| Option | Pros | Cons |
|---|---|---|
| A. `on_audio_query` or a fork | Ready-made | No release since May 2023; risk with new Android and iOS versions |
| B. Own thin platform channels: Android `MediaStore` (Kotlin), iOS `MPMediaQuery` (Swift), behind a Dart `MusicSource` interface | Small, under our control, uses the system's own index | Native code to write and test |
| C. Walk the file system and read tags in Dart | One code path | Not possible on iOS (sandbox); slow on Android; misses the system index |

## Decision

**Option B, confirmed by a spike (WI-019) before WI-022 builds it.**

- `MusicSource` (Dart interface): `requestAccess()`, `scan(since:)` (stream of progress and items), `artwork(id, size)`, `lyrics(id)`; one implementation per platform channel; a fake for tests.
- Android: `READ_MEDIA_AUDIO` (API 33+) / `READ_EXTERNAL_STORAGE` (older); `MediaStore.Audio`; `content://` URIs played by just_audio; embedded artwork via `MediaMetadataRetriever`.
- iOS: `NSAppleMusicUsageDescription`; `MPMediaQuery` for items with a playable `assetURL` (DRM-protected Apple Music items have none and are skipped, with a count shown); plus files imported through the Files app into the app's Documents folder.
- Tag edits (S-53) are stored as overrides in the database and shown everywhere in the app; files are not rewritten (Android 11+ requires per-file user consent to write, and iOS media-library items cannot be edited).
- A future streaming source implements the same interface.

The spike must show on a real device or emulator/simulator: a scan of at least 50 tracks, playback of one Android `content://` URI and one iOS `ipod-library://` asset URL through just_audio. If the iOS asset URL cannot be played, the spike stops and this ADR is revised with the owner before WI-022.

## Consequences

- Native code in `android/app/src/main/kotlin/.../library/` and `ios/Runner/Library/`.
- iOS users with only Apple Music streaming items will see fewer songs; the empty and partial states say why.

## Spike result

WI-019, 2026-11-30. Full report: `docs/features/FEAT-002-flutter-app/spike-WI-019-library-access.md`.

- **Android: the decision holds.** On an Android 17 (API 37) emulator (Pixel 8 AVD) with 60 generated test tracks, a throwaway Kotlin channel with `READ_MEDIA_AUDIO` (and `READ_EXTERNAL_STORAGE`, `maxSdkVersion="32"`, declared for older versions) listed 50 of 60 tracks from `MediaStore.Audio` with title, artist, album and duration (query 68–143 ms cold, 3–9 ms warm), read one embedded cover through `MediaMetadataRetriever` (40–51 ms cold, 8 ms warm), and played `content://` URIs through just_audio 0.10.6 (load 804 ms cold, 117–150 ms warm; whole files played). Playback needed no extra manifest key. Nothing failed.
- **iOS: not tested, N/A (ADR-009).** A Swift `MPMediaQuery` channel was written in the spike but never run against a music library, and it is not pursued.
- No revision of this ADR is needed before WI-022.
