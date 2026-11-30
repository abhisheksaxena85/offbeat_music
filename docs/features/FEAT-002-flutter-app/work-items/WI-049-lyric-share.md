# WI-049 — Lyric share card

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | F |
| Status | Ready |
| Depends on | WI-048 |
| Prompt | `../prompts/WI-049.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

People select lyric lines and share them as an image on a sleeve-coloured card in one of the drawn styles.

## 2. Scope

**In scope**
- Line selection from the lyrics sheet
- Card styles from the artboard; rendered with `RepaintBoundary` to PNG at 3×
- System share sheet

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
| pubspec.yaml | Modify (share_plus if not added yet) |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-049/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Widget test renders each style to an image of the expected size; screenshot compared.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-049: Lyric share card`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
