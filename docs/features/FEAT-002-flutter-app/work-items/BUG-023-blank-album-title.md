# BUG-023 — An album or song with no album tag may show an empty album name (suspected)

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Deferred (owner rule 2026-12-01: fixed in the bug-fix phase, in the owner's order) |
| Depends on | — |
| Related | BUG-010 (the same rule for the artist; found while fixing it), WI-022 (`trackFromMediaStore` stores a missing album blank) |
| Prompt | To be written when the owner orders it |
| Related ADR | none |
| Created | 2026-12-04 |
| Started | — |
| Closed | — |

## 1. Objective

A song without an album tag never shows an empty album name, a row with no title, or a line cut short ("Unknown artist, " in Track info); screens show a placeholder, as WI-022 intends and as BUG-010 did for the artist.

## 2. Steps to reproduce (to be confirmed on the device)

1. Put an audio file with no album tag on the phone and let Offbeat scan it.
2. Library → Albums, Search, Home's "Recently added", Album page, Now Playing ("Playing from" album), Track info's subtitle (`trackInfoSubtitle`, "{artist}, {album}").

## 3. Evidence

- Code only (2026-12-04): `lib/features/library/data/source/media_store_music_source.dart` stores a missing album blank ("screens show their own placeholder"); no string or helper gives an album placeholder (`app_en.arb` has no "Unknown album"); album rows use `album.title` directly (`library_parts.dart`). Not checked on the device: MediaStore may group such files under the folder name, in which case the title is not blank.

## 4. Suspected cause and options

- Options: (A) a `displayAlbum(name, l10n)` next to BUG-010's `displayArtist` with "Unknown album"; (B) confirm first on the device whether MediaStore ever gives a blank album, and close as not a bug if not. Recommended: B, then A if it reproduces.

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — Reproduced (or ruled out) on the API 37 emulator with an untagged file.
- [ ] AC2 — If reproduced: no surface shows an empty album name (tests).

## 6. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no new issues, `flutter test` green
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done

---

## 7. Before (filled when starting)

## 8. Execution log

| Date | Note |
|---|---|
| 2026-12-04 | Logged during BUG-010 from reading the code (owner rule 2026-12-01). No code changed. |

## 9. After (filled when closing)
