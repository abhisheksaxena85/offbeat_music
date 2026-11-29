# WI-003 — Screen inventory and navigation map

| Field | Value |
|---|---|
| Feature | FEAT-001 |
| Status | Done |
| Depends on | WI-001, WI-002 |
| Prompt | `../prompts/WI-003.prompt.md` |
| Related ADR | none |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

A complete list of the screens, sheets and states users expect from a music player, scoped to Variant A and/or B, with a navigation map for each variant.

## 2. Scope

**In scope**
- Screen list with ID, purpose and key elements
- Scope per variant; `local` / `stream` tags
- Navigation maps
- Feature matrix A vs B

**Out of scope**
- Visual design of screens (WI-005, WI-006)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| docs/features/FEAT-001-music-player-ui-design/screen-inventory.md | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | Modify (status and log only) |

## 4. Acceptance criteria

- [x] AC1 — Every screen, sheet and key state has an ID (S-nn), purpose and key elements.
- [x] AC2 — Each is scoped A, B or both, and tagged `local` / `stream` where it depends on the content source.
- [x] AC3 — A navigation map exists for each variant.
- [x] AC4 — A feature matrix compares A and B.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] Verification steps from the prompt completed
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

**Verification exception:** No Dart source is touched by this WI, so `dart format`, `flutter analyze` and `flutter test` (CLAUDE.md §3.4) are **not applicable**. They are replaced by the verification steps listed in this WI's prompt. Exception recorded per CLAUDE.md §6.

---

## 6. Before (filled when starting)

- Files and their current behaviour: `screen-inventory.md` does not exist yet. Inputs: `research.md` (WI-001), `design-direction.md` (WI-002). No Dart source is touched.
- Current test status: not applicable (no code change).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Status → In Progress. |
| 2026-11-30 | Verified and closed. Status → Done. |

## 8. After (filled when closing)

- Files created: `docs/features/FEAT-001-music-player-ui-design/screen-inventory.md`
- Files modified: this WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` (status and log only)
- Files deleted: none
- Summary of change: inventory of 45 screens, sheets and states in 7 groups, each with ID, purpose, key elements, variant scope and `local` / `stream` tag; navigation map for each variant; 19-row feature matrix; trace table from the 17 research implications to screens.
- Verification (script): 45 entries, none without a variant scope; Variant A covers 27 (25 as their own screens, 2 folded into Settings); Variant B covers 45; 17 of 17 implications traced (I-17 is explicitly out of scope). Flutter checks not applicable (no Dart source touched).
- AC evidence: AC1 §1–§7 · AC2 A / B / Tag columns · AC3 §8 · AC4 §9.
- Git: repository not initialised, so no commit was made.
- Follow-up WIs created: none.
