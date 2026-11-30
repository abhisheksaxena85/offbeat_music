# ADR-005 — Music source: local library through platform channels

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-11-30 |
| Related | FEAT-002, WI-019, WI-022 |
| Approved by user | Yes (2026-11-30, "ADR-001 to ADR-008 accepted") |

> **Amended by ADR-009 (2026-11-30): Offbeat is Android only.** Where this record mentions iOS, iPhone or the iOS simulator, ADR-009 takes precedence.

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
