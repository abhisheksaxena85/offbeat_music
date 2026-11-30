# WI-043 — Crossfade

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | F |
| Status | Ready |
| Depends on | WI-042 |
| Prompt | `../prompts/WI-043.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-006, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Crossfade blends the end of one track into the next over the chosen length using a second player, without breaking gapless playback when it is off, and the lock screen and queue stay correct.

## 2. Scope

**In scope**
- Dual-player handler mode: preload next, equal-power volume ramps, hand-over of metadata and position streams
- Length 1–12 s (Studio slider), Simple switch uses the default length
- Rules: no crossfade between consecutive tracks of the same album when gapless is on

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
| `docs/features/FEAT-002-flutter-app/screenshots/WI-043/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Handler tests with fake players: ramp timing, skip during fade, pause during fade, queue edits during fade.
- [ ] AC2 — Manual listening check on both platforms recorded.
- [ ] AC3 — With crossfade off, the gapless test from WI-024 still passes.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-043: Crossfade`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
