# WI-051 — Light theme and accessibility pass

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | G |
| Status | Ready |
| Depends on | WI-050 |
| Prompt | `../prompts/WI-051.prompt.md` |
| Related ADR | ADR-007 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Every screen works in the light theme and passes the accessibility floor: screen reader order and labels, text scale 2.0, contrast, 44 × 44 targets, reduce motion and reduce transparency.

## 2. Scope

**In scope**
- Audit of every route in both modes, dark and light
- TalkBack and VoiceOver walkthrough of first run, Home, Now Playing, Library, Settings in both modes
- Fixes found by the audit (within the existing screens)
- Script fallback check (owner decision 2026-11-30): a Devanagari and a Tamil track title shown on Android and iOS, in a list row and on Now Playing, rendered by the platform's font fallback (nothing bundled)

**Out of scope**
- New features

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/** (fixes only) | Modify |
| test/** (regression tests for each fix) | New / Modify |
| docs/features/FEAT-002-flutter-app/accessibility-audit.md | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-051/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — The audit document lists every route with result per check; every failure is fixed or logged as a `Proposed` BUG.
- [ ] AC2 — Flutter's accessibility guideline tests (`meetsGuideline(androidTapTargetGuideline)`, `iOSTapTargetGuideline`, `textContrastGuideline`, `labeledTapTargetGuideline`) pass for every screen in both themes.
- [ ] AC3 — Screenshots of every screen in light saved; `A-S76*` and `B-S76*` compared.
- [ ] AC4 — A Devanagari and a Tamil track title render without missing glyphs (no boxes) on Android and iOS; screenshots saved as `script-fallback-<platform>.png` and the result recorded in the audit. If either fails, it is logged as a `Proposed` BUG (bundling Noto subsets needs its own WI; the fallback stays in this WI).

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-051: Light theme and accessibility pass`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Scope amended before execution (owner decision, BACKLOG Proposed table): keep the platform script fallback for now and check a Devanagari and a Tamil track title on both platforms here. Added to scope and as AC4, in this file and the prompt. Status stays Ready. |

## 8. After (filled when closing)

_Not closed._
