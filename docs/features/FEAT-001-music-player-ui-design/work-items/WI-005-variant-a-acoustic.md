# WI-005 — Design Variant A "Acoustic" — all screens + prototype

| Field | Value |
|---|---|
| Feature | FEAT-001 |
| Status | Done |
| Depends on | WI-004 |
| Prompt | `../prompts/WI-005.prompt.md` |
| Related ADR | none |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

Every screen scoped to Variant A is designed on the canvas with the shared foundation, plus a clickable prototype of the core flow.

## 2. Scope

**In scope**
- All A-scoped screens from `screen-inventory.md`
- Interactive prototype (tabs, player open/close, play/pause, like, queue and lyrics)
- Variant notes

**Out of scope**
- B-only screens
- New tokens or off-system colours

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| Claude Design artifact | Modify |
| docs/features/FEAT-001-music-player-ui-design/design/** | Modify |
| docs/features/FEAT-001-music-player-ui-design/variant-a-acoustic.md | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | Modify (status and log only) |

## 4. Acceptance criteria

- [x] AC1 — Every A-scoped screen in `screen-inventory.md` is on the canvas, labelled with its S-nn ID.
- [x] AC2 — Prototype works: tab navigation, open/close player, play/pause, like, queue and lyrics.
- [x] AC3 — Only shared tokens and components are used.
- [x] AC4 — Rendered check at 390 × 844: no clipped or overlapping text; primary controls in the lower half.
- [x] AC5 — `variant-a-acoustic.md` records the screen list, navigation model and rationale.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] Verification steps from the prompt completed
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

**Verification exception:** No Dart source is touched by this WI, so `dart format`, `flutter analyze` and `flutter test` (CLAUDE.md §3.4) are **not applicable**. They are replaced by the verification steps listed in this WI's prompt. Exception recorded per CLAUDE.md §6.

---

## 6. Before (filled when starting)

- Files and their current behaviour: the canvas holds only the Foundations board (version `1795978839-9814`). The kit (`design/gen/kit.js`) and trial builds of Home and Now Playing exist locally but are not on the canvas. `variant-a-acoustic.md` does not exist. No Dart source is touched.
- Current test status: not applicable (no code change).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Status → In Progress. |
| 2026-11-30 | Verified and closed. Status → Done. |

## 8. After (filled when closing)

- Files created: 26 Variant A artboards on the canvas (version `1795979501-9c79`); `variant-a-acoustic.md`; `design/gen/s_shared.js`; `design/preview/check.js`, `lint.js`, `sheets.sh`; six contact sheets `design/previews/acoustic-*.png`.
- Files modified: canvas layout (`canvas.json` on the canvas); `design/gen/kit.js`, `s_core.js`, `screens.js`; this WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` (status and log only).
- Files deleted: none
- Summary of change: Variant A "Acoustic" designed in full: first run, main destinations, collections, playback (interactive player with queue and lyrics sheet), settings, system surfaces, states, and two light-theme samples. Every artboard links to the others so the set plays as a prototype.
- Verification: see the table in `variant-a-acoustic.md`. Automated checks over 26 artboards: 0 runtime errors, 0 small touch targets (30 fixed), 0 overflow, 0 contrast failures, 0 truncated text (2 fixed), 263 links with 0 dead, 0 off-system colours. Screens inspected as screenshots; interaction tested offline by clicking through the player, sleep timer and access screens. **Not verified:** rendering inside the live canvas. Flutter checks not applicable (no Dart source touched).
- AC evidence: AC1 screen table · AC2 interaction test · AC3 colour lint · AC4 `check.js` results and contact sheets · AC5 `variant-a-acoustic.md`.
- Git: repository not initialised, so no commit was made.
- Follow-up WIs created: none.
