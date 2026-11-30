# WI-039 — Settings (with the Mode switch) and appearance

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Ready |
| Depends on | WI-038 |
| Prompt | `../prompts/WI-039.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Settings works in both modes with the Mode switch in the top bar, and Appearance (Studio) and the inline theme control (Simple) change the look live.

## 2. Scope

**In scope**
- Mode switch (Simple | Studio) in the top bar, same position in both; switching uses WI-027's service and keeps the person on Settings
- Simple: Theme segment, three playback switches, Music folders, Scan for new music, Version, Open-source licences
- Studio: Appearance, Playback, Equalizer, Sleep timer, Music folders, Storage (replaces "Downloads and storage", ADR-008), Scan for new music, Car mode, About Offbeat
- Appearance: theme, colour source (artwork / fixed), true black, sleeve corner style
- Open-source licences page (Flutter's `LicensePage`, styled)
- Hidden per ADR-008: Account row (Studio)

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
| `docs/features/FEAT-002-flutter-app/screenshots/WI-039/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Widget tests: every row acts; the Mode switch switches and playback continues (fake handler); theme changes apply without restart.
- [ ] AC2 — Screenshots of the three artboards compared.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-039: Settings (with the Mode switch) and appearance`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
