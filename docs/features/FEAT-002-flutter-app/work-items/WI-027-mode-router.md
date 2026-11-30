# WI-027 — Mode-aware router and mode switching

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | D |
| Status | Ready |
| Depends on | WI-026 |
| Prompt | `../prompts/WI-027.prompt.md` |
| Related ADR | ADR-003 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

The router builds the Simple or the Studio shell from the stored mode, first run redirects work, every detail route exists under both shells, and switching mode moves the person to the same screen in the other shell without touching playback.

## 2. Scope

**In scope**
- Redirect rules from ADR-003
- Two `StatefulShellRoute.indexedStack` placeholders (tabs: Simple = Home, Search, Library; Studio = Home, Search, Library, Studio, You)
- Route table for every screen in `screen-inventory.md` (placeholder pages until each screen WI)
- Mode switch service: set mode → navigate to the equivalent location; Settings stays Settings
- Deep links: `offbeat://now-playing` (used by the notification and widgets)

**Out of scope**
- Dock and mini-player (WI-028, WI-029)
- The Settings screen (WI-039)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/app/router.dart, lib/app/routes/**, lib/app/shell/** | New / Modify |
| test/app/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [ ] AC1 — Tests: first run incomplete → any location redirects to `/start`; mode simple + `/x/...` → `/s/...` (and reverse) for every route that exists in both.
- [ ] AC2 — Test: start playback (fake handler), switch mode, assert the handler received no stop/pause and the queue is unchanged.
- [ ] AC3 — Switching from Settings lands on Settings in the other shell (test).
- [ ] AC4 — Studio-only routes (e.g. Equalizer) opened in Simple redirect to Simple Home (or to Settings for settings pages), per a table written in the WI.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: revision row: routing
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-027: Mode-aware router and mode switching`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
