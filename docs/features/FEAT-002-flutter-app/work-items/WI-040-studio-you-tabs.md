# WI-040 — Studio tab and You tab

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | F |
| Status | Ready |
| Depends on | WI-039 |
| Prompt | `../prompts/WI-040.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-006, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

The two Studio-only tabs work: the Studio hub with live previews of the sound tools, and You with the week summary, top artists and links.

## 2. Scope

**In scope**
- Studio: equalizer preview (or the iPhone unavailable state), crossfade, sleep timer, output, speed, car mode tiles, each opening its screen (placeholders until their WIs)
- You: week summary (minutes, tracks), top artists, links to Listening stats, Appearance, Settings
- Hidden per ADR-008: visualizer tile, account link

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
| `docs/features/FEAT-002-flutter-app/screenshots/WI-040/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Widget tests for each tile and link; the iOS variant hides the EQ preview (platform override in test).
- [ ] AC2 — Screenshots of both artboards compared.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-040: Studio tab and You tab`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
