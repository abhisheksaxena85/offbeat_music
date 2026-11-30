# WI-038 — Track options and sleep timer

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Ready |
| Depends on | WI-037 |
| Prompt | `../prompts/WI-038.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Every track has its options sheet, and the sleep timer stops music after a preset, at the end of the track, or (Studio) after a custom time with fade-out.

## 2. Scope

**In scope**
- Track options: like, add to playlist, play next, add to queue, go to album, go to artist, sleep timer, share (system share of "Title — Artist" text); Studio: track info, edit tags (placeholders until WI-046)
- Sleep timer: presets, end of track, cancel, remaining time shown in Now Playing; Studio: custom time and fade-out (volume ramp over the last 30 s)
- Hidden per ADR-008: download (Track options Studio)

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
| pubspec.yaml | Modify (share_plus) |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-038/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Unit tests for the timer (presets, end of track, fade ramp, cancel, survives app backgrounding via the handler).
- [ ] AC2 — Widget tests for every option; screenshots of the four artboards compared.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-038: Track options and sleep timer`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
