# WI-009 — Reconcile documents with Variant B details

| Field | Value |
|---|---|
| Feature | FEAT-001 |
| Status | Done |
| Depends on | WI-007 |
| Prompt | `../prompts/WI-009.prompt.md` |
| Related ADR | none |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

`screen-inventory.md` and `design-direction.md` describe the Studio design as it was actually built: a 7-band equalizer, and the "data tone" rule for chart colours. The earlier wording is kept in a revision table so nothing is lost.

Origin: discovered during WI-006 and logged as `Proposed` (deviations 1 and 2 in `variant-b-studio.md`). It became `Ready` on 2026-11-30 when the owner decided that Studio ships (WI-007, `decision.md` §6).

## 2. Scope

**In scope**
- The equalizer wording in `screen-inventory.md` (S-50 row and the comparison row in §9)
- A new sub-section in `design-direction.md` §2 for the chart data tone
- A revision-history row in each of the two documents

**Out of scope**
- The canvas and the generator (already built this way in WI-006)
- Any other row or section of the two documents
- `variant-b-studio.md` (closed under WI-006; its deviation table stays as the record of why)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| docs/features/FEAT-001-music-player-ui-design/screen-inventory.md | Modify |
| docs/features/FEAT-001-music-player-ui-design/design-direction.md | Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | Modify (status and log only) |

## 4. Acceptance criteria

- [x] AC1 — `screen-inventory.md` describes S-50 with seven bands and the controls that are on the artboard; the §9 comparison row matches.
- [x] AC2 — `design-direction.md` has a sub-section that states the data-tone rule (same hue, OKLCH lightness 0.69, chroma at least 0.11), where it applies, and the tone for each sample sleeve.
- [x] AC3 — Both documents have a revision-history row with the date, the previous value, the reason and this WI.
- [x] AC4 — No other part of either document changed.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] Verification steps from the prompt completed
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

**Verification exception:** No Dart source is touched by this WI, so `dart format`, `flutter analyze` and `flutter test` (CLAUDE.md §3.4) are **not applicable**. They are replaced by the verification steps listed in this WI's prompt. Exception recorded per CLAUDE.md §6.

---

## 6. Before (filled when starting)

- Files and their current behaviour:
  - `screen-inventory.md`, S-50 row, key elements: "Ten bands, presets, bass and treble, on/off, per-device memory". §9 comparison, Equalizer row: "Ten bands, presets, per-device". The document has no revision-history section.
  - `design-direction.md` §2 ends with §2.4 "Accent alternatives considered"; chart colour is not mentioned anywhere. Its revision table has one row (WI-008).
  - The canvas (version `1795980417-f880`) already shows a 7-band equalizer and charts in the data tone, so the two documents are behind the design.
- Current test status: not applicable (no code change).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Status → In Progress. |
| 2026-11-30 | Verified and closed. Status → Done. |

## 8. After (filled when closing)

- Files created: `prompts/WI-009.prompt.md` and this WI file (the item had only a BACKLOG row while it was `Proposed`)
- Files modified: `docs/features/FEAT-001-music-player-ui-design/screen-inventory.md` (S-50 row, §9 Equalizer row, new "Revision history" section); `docs/features/FEAT-001-music-player-ui-design/design-direction.md` (new §2.5, one revision row); this WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` (status and log only)
- Files deleted: none
- Summary of change: the inventory now says the equalizer has seven bands and lists the controls that are on the artboard; the direction document states the data-tone rule for chart marks, where it applies, and the tone for each of the twelve sample sleeves. The earlier wording is preserved in each document's revision table and in "Before" above.
- Verification: `diff` against the pre-change copies shows, for the inventory, lines 68 and 143 changed and the revision section appended; for the direction document, §2.5 inserted before §3 and one revision row appended. Nothing else differs. Bands and presets compared with `BANDS` and `PRESETS` in `design/gen/s_studio.js`; the twelve tones were written from the output of `node gen/datatone.js` by script, with each accent checked against `gen/data.js`. Flutter checks not applicable (no Dart source touched).
- AC evidence: AC1 inventory lines 68 and 143 · AC2 `design-direction.md` §2.5 · AC3 revision rows in both documents · AC4 the two diffs.
- Git: repository not initialised, so no commit was made.
- Follow-up WIs created: none.
