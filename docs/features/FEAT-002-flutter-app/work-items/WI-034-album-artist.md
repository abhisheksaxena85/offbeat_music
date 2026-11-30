# WI-034 — Album and artist

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Ready |
| Depends on | WI-033 |
| Prompt | `../prompts/WI-034.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Album and artist pages work in both modes with play, shuffle, tracklists and the Studio additions that have local data.

## 2. Scope

**In scope**
- Album: sleeve, glow, title, artist link, year, play, shuffle, tracklist with current track; Studio: quality badge (from file format/bitrate), credits link → Track info (WI-046 placeholder until then)
- Artist: photo (album art collage when no photo), play, popular tracks (by play count), albums; Studio: follow (= pin), similar artists (shared genres)
- Hidden per ADR-008: download button (Album Studio), artist "About"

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
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-034/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Widget tests for play/shuffle, track tap, navigation to artist/album, Studio additions.
- [ ] AC2 — Screenshots of the four artboards compared.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-034: Album and artist`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
