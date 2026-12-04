# BUG-023 — An album or song with no album tag may show an empty album name (suspected)

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Done — not reproducible (bug-fix phase 7/19) |
| Depends on | — |
| Related | BUG-010 (the same rule for the artist; found while fixing it), WI-022 (`trackFromMediaStore` stores a missing album blank) |
| Prompt | Owner's session prompt, 2026-12-04 (bug-fix phase 7/19): confirm on the emulator with a pushed untagged tone first; if an empty album name shows, add `displayAlbum` ("Unknown album") beside `displayArtist` and use it everywhere an album name is shown (stored data stays blank); else close as not reproducible. Files allowed: album-name screens (`lib/features/**`, `lib/app/shells/**`, `lib/design/components/music/**`), `app_en.arb`, their tests, `display_names.dart`, this file, BACKLOG, CHANGELOG |
| Related ADR | none |
| Created | 2026-12-04 |
| Started | 2026-12-04 |
| Closed | 2026-12-04 |

## 1. Objective

A song without an album tag never shows an empty album name, a row with no title, or a line cut short ("Unknown artist, " in Track info); screens show a placeholder, as WI-022 intends and as BUG-010 did for the artist.

## 2. Steps to reproduce (to be confirmed on the device)

1. Put an audio file with no album tag on the phone and let Offbeat scan it.
2. Library → Albums, Search, Home's "Recently added", Album page, Now Playing ("Playing from" album), Track info's subtitle (`trackInfoSubtitle`, "{artist}, {album}").

## 3. Evidence

- Code only (2026-12-04): `lib/features/library/data/source/media_store_music_source.dart` stores a missing album blank ("screens show their own placeholder"); no string or helper gives an album placeholder (`app_en.arb` has no "Unknown album"); album rows use `album.title` directly (`library_parts.dart`). Not checked on the device: MediaStore may group such files under the folder name, in which case the title is not blank.

## 4. Suspected cause and options

- Options: (A) a `displayAlbum(name, l10n)` next to BUG-010's `displayArtist` with "Unknown album"; (B) confirm first on the device whether MediaStore ever gives a blank album, and close as not a bug if not. Recommended: B, then A if it reproduces.

## 5. Acceptance criteria (confirmed by the owner 2026-12-04)

- [x] AC1 — Evidence of what the device (API 37 emulator, a pushed test tone with no album tag) shows, before and after.
- [x] AC2 — If fixed: tests for every surface that shows an album name. (Not applicable: not reproducible, nothing fixed.)

## 6. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no new issues, `flutter test` green
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

---

## 7. Before (filled when starting)

2026-12-04, commit `5badcf6`:

- Code: `trackFromMediaStore` (`lib/features/library/data/source/media_store_music_source.dart:510`) stores `album: _text(row, 'album') ?? ''`; `_text` treats blank and `<unknown>` as missing. `applyWavTags` keeps the MediaStore album when a WAV's album tag is blank or absent. The Studio tag editor never blanks a field: an empty field falls back to the file's tag (`tag_editor_controller.dart:45`, `:114`). No "Unknown album" string exists.
- So a blank album can only come from MediaStore giving a blank or `<unknown>` album. Whether it does is what the device check below settles.
- `flutter analyze`: No issues found. `flutter test`: 3323 passed at `5badcf6` (BUG-022's closing run, emulator closed; the code is unchanged since). A second run started at this BUG's start overlapped the emulator session, so it was stopped and not counted.

## 8. Execution log

| Date | Note |
|---|---|
| 2026-12-04 | Logged during BUG-010 from reading the code (owner rule 2026-12-01). No code changed. |
| 2026-12-04 | Started (bug-fix phase 7/19, owner's prompt); ACs confirmed as the owner wrote them. Device check on the Pixel_8 API 37 emulator (app data backed up first with `run-as tar`: `offbeat.sqlite` 323 584 B md5 `270dc291…`, prefs 811 B md5 `10439f77…`). A 40 s 440 Hz mono WAV made with Python's `wave` (no `LIST`/`INFO` or `id3 ` chunk, so no tags at all) was pushed twice: `/sdcard/Music/bug023/notag023.wav` and `/sdcard/notag023root.wav` (the storage root), then `MEDIA_SCANNER_SCAN_FILE`. **MediaStore** (`content query … audio/media`): `album=bug023` and `album=0` (the folder name; `0` is `/storage/emulated/0`), `artist=<unknown>`. **The app** (relaunched, rescanned; `offbeat.sqlite` pulled): `tracks` row `ms:24294 notag023 artist '' album 'bug023'`; `select count(*) from tracks where trim(album)=''` → 0, and the same for `albums.title` → 0 over the emulator's whole library. **Screens**: Studio Home "New for you" shows tiles "0 / Unknown artist" and "bug023 / Unknown artist"; the album page reads "bug023", "Unknown artist", "1 song, 1 min" (screenshots `docs/features/FEAT-002-flutter-app/screenshots/BUG-023/device-home-untagged-albums.png`, `device-album-page-untagged.png`; uiautomator labels "Album cover: bug023", "0&#10;Unknown artist"). **Not reproducible**: Android names an untagged file's album after its folder, so the app never receives a blank album, and none of its own paths (WAV tags, tag editor) blank one. Per the owner's prompt, closed with no code change; no `displayAlbum` added. Clean-up: both tones removed (`content delete` + `rm`; query for `notag023` → "No result found"); `pm clear`, `READ_MEDIA_AUDIO` granted, backup restored, `adb shell sync`; md5s and sizes match the backup, and the whole data tree matches it (85 entries, the same sizes, no empty files); then `adb emu kill`. Done. |

## 9. After (filled when closing)

2026-12-04 — **closed as not reproducible, no code change.**

- Device (AC1), before and after are the same, as nothing was changed. On the API 37 emulator, a WAV with no tags at all gets its album from MediaStore as its folder's name (`bug023`; `0` at the storage root). The app stores that name and shows it on Home ("New for you") and the album page. No track or album in the emulator's library has a blank album. Evidence: §8, and `docs/features/FEAT-002-flutter-app/screenshots/BUG-023/` (`device-home-untagged-albums.png`, `device-album-page-untagged.png`).
- The app's own paths never blank an album: `applyWavTags` keeps MediaStore's album when the WAV tag is blank, and the tag editor falls back to the file's tag. AC2 does not apply, so no `displayAlbum` was added.
- Files created: the two screenshots. Files modified: this file, BACKLOG, CHANGELOG. No code or test changed.
- Emulator app data restored and checked (md5s, sizes, 85-entry tree identical to the backup), `adb shell sync`, then shut down.
- Verification (emulator closed): `dart format --set-exit-if-changed .` → 0 changed; `flutter analyze` → No issues found; `flutter test` → first run: one failure, the waveform cache test (`test/features/player/data/waveform_test.dart`, "made once from the file, scaled, then read from the cache"). That is the known load-sensitive test (BUG-019), and the machine was busy right after the emulator shut down. The second full run: 3323 passed, All tests passed.
- Residual: a MediaStore provider on another phone or Android version could in theory return `<unknown>` or a blank album (the app would then store `''`). Not seen here; the code path would show an empty name. If a phone report shows it, reopen as a new BUG with option A.
