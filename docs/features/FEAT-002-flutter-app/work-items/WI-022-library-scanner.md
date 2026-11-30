# WI-022 — Library scanner (platform channels, permission, artwork)

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | B |
| Status | Ready |
| Depends on | WI-019 (Done, ADR-005 confirmed), WI-020 |
| Prompt | `../prompts/WI-022.prompt.md` |
| Related ADR | ADR-005 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

The app can ask for access to the phone's music, scan it into the database with progress, rescan incrementally, extract artwork thumbnails, find lyrics, and expose all of it through the `MusicSource` interface.

## 2. Scope

**In scope**
- `MusicSource` interface and `FakeMusicSource` for tests
- Android: Kotlin plugin inside the app (MediaStore query with paging, permission request, artwork via MediaMetadataRetriever, folders from relative paths)
- iOS: Swift plugin (MPMediaLibrary authorisation, MPMediaQuery, items with assetURL only, artwork; plus files in the app's Documents folder imported via the Files app)
- Scan pipeline: stream of progress events, batched DB writes, incremental rescan (changed since last scan), removal of deleted items
- Artwork thumbnail cache (two sizes) in the app support folder
- Lyrics: embedded `USLT`/`LYRICS` tag where the platform exposes it, else sidecar `.lrc` next to the file (Android) or in Documents (iOS)
- Manifest and Info.plist keys with user-facing reason strings

**Out of scope**
- The Music access screen (WI-026)
- Search and listings (WI-023)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/library/data/source/**, lib/core/platform/** | New |
| android/app/src/main/kotlin/**/library/**, android/app/src/main/AndroidManifest.xml | New / Modify |
| ios/Runner/Library/**, ios/Runner/Info.plist, ios/Runner/AppDelegate.swift | New / Modify |
| test/features/library/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [ ] AC1 — Scanning 1000 tracks on an Android emulator finishes and stores every track with metadata and artwork thumbnail; time recorded in "After".
- [ ] AC2 — A second scan with no changes writes nothing; a deleted file disappears after rescan (test with the fake source; manual check on Android).
- [ ] AC3 — Permission denied, limited and revoked states are reported as distinct results (test).
- [ ] AC4 — iOS items without an asset URL are skipped and counted (shown later by the empty/partial state).
- [ ] AC5 — Dart side fully tested with `FakeMusicSource`; native code has at least one instrumented or manual test recorded with steps.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: revision row: platform channels
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-022: Library scanner (platform channels, permission, artwork)`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
