# WI-035 — Playlists: playlist, new/edit, add to playlist

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Ready |
| Depends on | WI-034 |
| Prompt | `../prompts/WI-035.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

People can create, edit, reorder and delete playlists, add tracks in one tap, and Liked songs works as a playlist.

## 2. Scope

**In scope**
- Playlist page (also Liked songs): cover (mosaic of first 4 sleeves or chosen image), play, shuffle, tracks, reorder, remove; Studio: sort
- New/edit: Simple = name sheet; Studio = cover, name, description
- Add to playlist sheet: recent playlists, search, "New playlist", added confirmation
- Delete playlist with undo snackbar
- Hidden per ADR-008: download, collaborators (Playlist Studio), collaborative switch (New playlist Studio)

**Out of scope**
- Anything not listed above

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (screens of this WI) | New / Modify |
| lib/features/**/{domain,data}/** (only what these screens need) | Modify |
| lib/app/routes/** (replace placeholders) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/features/** | New / Modify |
| pubspec.yaml | Modify (image_picker, for the Studio cover only) |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-035/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Widget tests for create, rename, reorder (drag), remove with undo, add-to-playlist from a track.
- [ ] AC2 — Screenshots of the six artboards compared.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-035: Playlists: playlist, new/edit, add to playlist`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
