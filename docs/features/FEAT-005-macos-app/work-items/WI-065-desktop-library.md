# WI-065 — macOS library: music folders, tags, artwork, changes

> Platforms: Android and macOS (ADR-014, once Accepted); Windows withdrawn by the owner (2026-12-03). Never touch `ios/`, `windows/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-005 |
| Status | Paused (owner, 2026-12-04: "Skip the macos implementation for now"; not started) |
| Depends on | WI-064 |
| Prompt | `../prompts/WI-065.prompt.md` |
| Related ADR | ADR-014, ADR-005 |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

On macOS the library is built from the folders the person chose: tags, artwork, lyrics and ReplayGain are read in Dart, changes are picked up, and folder access survives restarts.

## 2. Scope

**In scope**
- `FolderMusicSource` implementing the existing `MusicSource` interface (ADR-005), ids with a `file:` prefix (WI-020's source prefix rule).
- Tag reader: choose between `audio_metadata_reader` and `metadata_audio` (latest stable) by a short spike on generated MP3, FLAC, M4A, Ogg/Opus and WAV files (fields, ReplayGain, embedded pictures, speed on 10 000 files); record the choice in ADR-014's consequences.
- Artwork: embedded picture, else `cover.jpg` / `folder.jpg` in the folder; lyrics: sidecar `.lrc` and embedded; ReplayGain as on Android (WI-042).
- Change detection by size + modified time; deletions; a file-system watcher while the app runs (debounced) and a rescan at launch.
- Security-scoped bookmarks for each chosen folder, refreshed when stale, with a "Folder needs access again" state.
- Music folders (Studio S-24 and Simple's sheet, WI-045) add and remove folders on macOS; include / exclude still works.

**Out of scope**
- Network drives that disappear (they show as unavailable, no special handling).
- Writing tags.

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| pubspec.yaml, pubspec.lock | Modify |
| lib/features/library/** (folder source, scanner, watcher) | New / Modify |
| lib/features/settings/** (folders on macOS) | Modify |
| lib/core/platform/** | Modify |
| macos/Runner/*.entitlements | Modify |
| test/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-005-macos-app/screenshots/WI-065/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [ ] AC1 — Tests on generated files in a temp folder: every field per format, artwork fallback, lyrics, ReplayGain, change detection, deletion, watcher, excluded folder.
- [ ] AC2 — macOS: choose a folder, quit, relaunch: the library is there without asking again (bookmark); a moved folder shows the re-access state.
- [ ] AC3 — 10 000 generated files scan in under 60 s on the development Mac (recorded).

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [ ] Tests added/updated for new logic
- [ ] CHANGELOG updated; ARCHITECTURE updated (with history snapshot) if structure changed
- [ ] BACKLOG status = Done

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Planned in FEAT-005 (3 sessions). |

## 8. After (filled when closing)

_Not closed._
