# BUG-010 — An album whose artist tag is missing reads "Album by" with nothing after it

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Deferred (owner rule 2026-12-01: fixed in the bug-fix phase after WI-053) |
| Depends on | WI-053 (bug-fix phase starts after it) |
| Related | WI-033 (found in session 3 on the API 37 emulator), WI-032 (Search shows the same line), WI-022 (`trackFromMediaStore` stores a missing artist blank) |
| Prompt | To be written at the start of the bug-fix phase |
| Related ADR | none |
| Created | 2026-12-01 |
| Started | — |
| Closed | — |

## 1. Objective

An album without an artist tag never shows a sentence cut short: the Library's rows and tiles, and Search's album rows and top-result card, show a placeholder for the missing artist (or leave the artist out), as WI-022 intends ("a missing artist or album is stored blank; screens show their own placeholder").

## 2. Steps to reproduce

1. Put an audio file with no artist tag on the phone (the API 37 emulator's dev library has one: album "a004") and let Offbeat scan it.
2. Library (either mode) → Albums: its row reads "a004" / "Album by". Studio's grid tile and a pinned album tile with a sub-line do the same.
3. Search for "a004": the album row and the top-result card read "Album by".

## 3. Evidence

- WI-033 session 3 device check (2026-12-01, Pixel_8 API 37 emulator, debug build): `docs/features/FEAT-002-flutter-app/screenshots/WI-033/device-android-library-simple.png` (row "a004 — Album by") and `device-android-grid-studio.png` (tile "a004 — Album by").
- Code: `lib/features/library/data/source/media_store_music_source.dart` (`trackFromMediaStore` doc comment: a missing artist is stored blank, "screens show their own placeholder"); `lib/features/library/presentation/shared/library_parts.dart` (`l10n.libraryAlbumBy(album.artist)` in `pinnedEntries` / `listEntries`); `lib/features/search/presentation/shared/search_parts.dart` (`l10n.searchAlbumBy(album.artist)`, two places). Home's "Recently added" shelf already leaves a blank artist out (no sub-line under "a004").
- Song rows with a blank artist show an empty sub-line (not checked on the device in this session).

## 4. Suspected cause and options

- Cause: the "Album by {artist}" strings were written for tagged albums; no screen applies WI-022's placeholder rule.
- Options: (A) a shared "Unknown artist" string, used wherever an artist name is shown (Library, Search, rows, cards, dock, Now Playing) — one helper, e.g. `displayArtist(name, l10n)`; (B) leave the artist out: "Album" alone, as Home's shelf does; (C) store a placeholder at scan time (rejected by WI-022's rule: stored data stays the tag's). A or B; A covers song rows too.

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — An album with a blank artist shows no "Album by" without a name in the Library (rows, tiles, Pinned) and in Search (rows, top result).
- [ ] AC2 — Song rows with a blank artist show the same placeholder (or no sub-line) everywhere.
- [ ] AC3 — Tests with a blank-artist album and track; screenshots of tagged albums unchanged.

## 6. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no new issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done

---

## 7. Before (filled when starting)

- Files and their current behaviour:
- Current test status:

## 8. Execution log

| Date | Note |
|---|---|
| 2026-12-01 | Opened `Deferred` under the owner rule of 2026-12-01 (found in WI-033 session 3 on the emulator). No code changed. |

## 9. After (filled when closing)

- Files created:
- Files modified:
- Files deleted:
- Summary of change:
- Verification: format / analyze / test results
- Follow-up WIs created:
