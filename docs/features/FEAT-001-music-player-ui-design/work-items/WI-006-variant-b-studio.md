# WI-006 — Design Variant B "Studio" — all screens + prototype

| Field | Value |
|---|---|
| Feature | FEAT-001 |
| Status | Done |
| Depends on | WI-005 |
| Prompt | `../prompts/WI-006.prompt.md` |
| Related ADR | none |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

Every screen scoped to Variant B is designed on the canvas with the shared foundation, plus a clickable prototype of the core flow and the advanced tools.

## 2. Scope

**In scope**
- All B-scoped screens from `screen-inventory.md`
- Interactive prototype including advanced tools
- Variant notes

**Out of scope**
- Changes to Variant A
- New tokens or off-system colours

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| Claude Design artifact | Modify |
| docs/features/FEAT-001-music-player-ui-design/design/** | Modify |
| docs/features/FEAT-001-music-player-ui-design/variant-b-studio.md | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | Modify (status and log only) |

## 4. Acceptance criteria

- [x] AC1 — Every B-scoped screen in `screen-inventory.md` is on the canvas, labelled with its S-nn ID.
- [x] AC2 — Prototype works: tab navigation, open/close player, play/pause, like, queue, lyrics, equalizer.
- [x] AC3 — Only shared tokens and components are used.
- [x] AC4 — Rendered check at 390 × 844: no clipped or overlapping text; dense screens stay legible.
- [x] AC5 — `variant-b-studio.md` records the screen list, navigation model and rationale.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] Verification steps from the prompt completed
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

**Verification exception:** No Dart source is touched by this WI, so `dart format`, `flutter analyze` and `flutter test` (CLAUDE.md §3.4) are **not applicable**. They are replaced by the verification steps listed in this WI's prompt. Exception recorded per CLAUDE.md §6.

---

## 6. Before (filled when starting)

- Files and their current behaviour: the canvas holds Foundations and the 26 Variant A artboards (version `1795979501-9c79`). The shared screen builders already accept the Studio variant; Studio-only screens do not exist yet. `variant-b-studio.md` does not exist. No Dart source is touched.
- Current test status: not applicable (no code change).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Status → In Progress. |
| 2026-11-30 | Verified and closed. Status → Done. |

## 8. After (filled when closing)

- Files created: 46 Variant B artboards on the canvas (version `1795980417-f880`); `variant-b-studio.md`; `design/gen/s_studio.js`, `design/gen/datatone.js`; seven contact sheets `design/previews/studio-*.png`.
- Files modified: canvas layout (`canvas.json`) and the Foundations board (the Studio dock sample follows a kit fix); `design/gen/kit.js`, `s_core.js`, `s_shared.js`, `screens.js`; `design/preview/lint.js`; `design/previews/foundations.png`; this WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` (status and log only).
- Files deleted: none
- Summary of change: Variant B "Studio" designed in full: the 25 shared artboards in denser form plus 21 Studio-only screens (taste picker, sign-in, Studio hub, You, genre, folders, downloads, history, output, lyric share, visualizer, car mode, equalizer, playback settings, smart playlist, tag editor, track info, appearance, listening stats, playlist editor, select mode).
- Deviations recorded (details in `variant-b-studio.md`): 7-band equalizer instead of 10 (touch targets); chart marks use a derived "data tone" of the accent (palette validator); storage shown as a single meter; one Variant A artboard title corrected (S-76 light Home), which is outside this WI's stated scope and was done because the same one-line fix produced both files. WI-009 logged as Proposed to bring `screen-inventory.md` and `design-direction.md` in line.
- Verification: see the table in `variant-b-studio.md`. Automated checks over all 73 artboards: 0 runtime errors, 0 small touch targets, 0 overflow, 0 contrast failures, 0 truncated text, 794 links with 0 dead, 0 off-system colours; 12 of 12 chart tones pass the palette validator. Screens inspected as screenshots; interactions tested offline. **Not verified:** rendering inside the live canvas. Flutter checks not applicable (no Dart source touched).
- AC evidence: AC1 screen tables · AC2 interaction test · AC3 colour lint · AC4 `check.js` results and contact sheets · AC5 `variant-b-studio.md`.
- Git: repository not initialised, so no commit was made.
- Follow-up WIs created: WI-009 (Proposed).
