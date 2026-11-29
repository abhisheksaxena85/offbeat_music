# WI-011 — Add the mode switch to Settings in both modes

| Field | Value |
|---|---|
| Feature | FEAT-003 |
| Status | Done |
| Depends on | WI-010 |
| Prompt | `../prompts/WI-011.prompt.md` |
| Related ADR | none |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

A person can change mode after first run. Settings in both modes shows the same "Mode" control in the same place; choosing the other mode opens Settings in that mode.

Origin: goal G3 of FEAT-003: the question screen promises "you can switch any time in Settings". References WI-005 and WI-006, whose Settings artboards (S-60) gain the control.

## 2. Scope

**In scope**
- The two Settings artboards, `A-S60-Settings` and `B-S60-Settings`: one new control each
- The generator: the Settings screen in `design/gen/s_shared.js`, and the kit if the control needs a new shared component
- `screen-inventory.md`: the S-60 row and a revision row
- `mode-question.md`: the section on changing mode later
- The two preview sheets that show Settings

**Out of scope**
- Removing, renaming or reordering any existing Settings row
- The Appearance screen and every other artboard
- A confirmation dialog (assumption A5: nothing is lost, and the switch is undone with one tap)
- How the app keeps the chosen mode (FEAT-002)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| docs/features/FEAT-001-music-player-ui-design/design/gen/kit.js, docs/features/FEAT-001-music-player-ui-design/design/gen/s_shared.js | Modify |
| docs/features/FEAT-001-music-player-ui-design/design/previews/acoustic-6-personal.png, docs/features/FEAT-001-music-player-ui-design/design/previews/studio-6-personal.png | Modify (regenerated) |
| docs/features/FEAT-001-music-player-ui-design/screen-inventory.md | Modify |
| docs/features/FEAT-003-mode-question/mode-question.md | Modify |
| Canvas: `project/A-S60-Settings.dc.html`, `project/B-S60-Settings.dc.html` | Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | Modify (status and log only) |

## 4. Acceptance criteria

- [x] AC1 — Both Settings artboards show which mode is on and offer the other one, with the same component at the same position on the screen.
- [x] AC2 — The prototype switches both ways: on `A-S60-Settings` choosing Studio opens `B-S60-Settings`; on `B-S60-Settings` choosing Simple opens `A-S60-Settings`.
- [x] AC3 — No existing Settings row is removed, renamed or reordered in either mode, and the content still fits the screen without being cut off.
- [x] AC4 — Automated checks pass on every artboard: 0 runtime errors, 0 touch targets under 44 × 44 px, 0 horizontal overflow, 0 contrast failures, 0 truncated text, 0 dead links, 0 off-system colours.
- [x] AC5 — Only the two Settings artboards differ from the previous build; `canvas.json` is unchanged.
- [x] AC6 — The inventory, `mode-question.md` and the two preview sheets show the control.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] Verification steps from the prompt completed
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

**Verification exception:** No Dart source is touched by this WI, so `dart format`, `flutter analyze` and `flutter test` (CLAUDE.md §3.4) are **not applicable**. They are replaced by the verification steps listed in this WI's prompt. Exception recorded per CLAUDE.md §6.

---

## 6. Before (filled when starting)

- Canvas before this WI: version `1795983566-ed19`, 74 artboards (published in WI-010).
- Files and their current behaviour:
  - `A-S60-Settings` (Simple): top bar with a back button to `A-S10-Home` and nothing on the right. Text on the screen, in order: Settings · Theme · System · Dark · Light · Playback · Crossfade between songs · Gapless playback · Normalise volume · Keeps every song at a similar loudness · Library · Music folders · 2 folders · Scan for new music · Today, 6:40 pm · About · Version · 1.0.0 · Open-source licences. The last row ends about 40 px above the bottom safe area.
  - `B-S60-Settings` (Studio): top bar with a back button to `B-S15-You` and nothing on the right. Text on the screen, in order: Settings · Appearance · Dark · Playback · Crossfade, gapless, speed · Equalizer · Warm · Sleep timer · Off · Library · Music folders · 2 · Downloads and storage · 4.2 GB · Scan for new music · Today, 6:40 pm · More · Car mode · Account · Not signed in · About Offbeat · 1.0.0. The last row ends about 6 px above the bottom safe area, so there is no room for another row.
  - Neither screen has any way to change mode, and neither links to the other block.
  - Generator: `settings(v)` in `gen/s_shared.js`; the kit's `topBar()` takes an optional `right` slot; `segment()` makes a full-width radio group of buttons (no links).
- A copy of the current build (74 artboards and `canvas.json`) is kept for the file-by-file comparison, with a hash of every file.
- Current check status: `check.js` on 74 artboards: runtime 0, small targets 0, overflow 0, contrast 0, truncated 0. `lint.js`: 797 links, 0 dead; 0 off-system colour uses.
- Current test status: not applicable (no code change).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Status → In Progress. |
| 2026-11-30 | Design: the switch sits in the top bar's empty right slot, so it costs no height. A row in the list was considered and dropped: Studio's Settings had about 6 px to spare, so a row would have meant removing or shrinking an existing one. New kit component `modeSwitch()`: the Theme control's look one size down (44 px targets, 36 px visible pill). |
| 2026-11-30 | Published to the canvas: version `1795984016-d989` over `1795983566-ed19` (2 files: the two Settings artboards; `canvas.json` not sent). |
| 2026-11-30 | `design-artifact.md` is not in this WI's file list, so its revision table is not touched here. The new canvas version is recorded in `mode-question.md` §8 and will be added to `design-artifact.md` in WI-012, which is allowed to edit that file. |
| 2026-11-30 | New input at 03:30 IST while this WI was in progress: the owner re-sent the request of FEAT-003 word for word. Rule scan done (CLAUDE.md unchanged; the canvas still at the version published above; no edits to the project documents on the computer). Classified per CLAUDE.md §1 as the request already being worked on, so no new feature or work item was created and this WI continues. |
| 2026-11-30 | Verified and closed. Status → Done. |

## 8. After (filled when closing)

- Files created: none
- Files modified:
  - Canvas: `project/A-S60-Settings.dc.html`, `project/B-S60-Settings.dc.html` (the top bar's empty right slot now holds the Mode switch)
  - Generator: `design/gen/kit.js` (new component `modeSwitch()`), `design/gen/s_shared.js` (`settings()` passes it to the top bar in both modes)
  - Previews: `design/previews/acoustic-6-personal.png`, `design/previews/studio-6-personal.png` (regenerated)
  - Documents: `screen-inventory.md` (S-60 row, revision row), `docs/features/FEAT-003-mode-question/mode-question.md` (new §5 "Changing mode later"; later sections renumbered; check results added)
  - This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` (status and log only)
- Files deleted: none
- Summary of change: Settings in both modes has the word "Mode" and a two-way switch, Simple | Studio, in the top bar across from the back button. The mode that is on is shown pressed; the other is a link that opens Settings in the other mode. Same component, same position and same words on both screens. No existing row was touched.
- Verification:
  - `node preview/check.js` on 74 artboards: runtime 0, small targets 0, overflow 0, contrast 0, truncated 0. `node preview/lint.js`: 799 links between artboards (797 before, plus the two new ones), 0 dead; 0 off-system colour uses.
  - File-by-file comparison with the previous build: exactly `A-S60-Settings.dc.html` and `B-S60-Settings.dc.html` differ; `canvas.json` and the other 72 artboards are byte-identical.
  - Rows unchanged: in both files, everything from the "Settings" heading to the end of the file is byte-identical to the previous build; the only new text is "Mode", "Simple", "Studio"; all earlier text is present in the same order. The only markup that changed is the top bar's right slot (an empty 44 px spacer before).
  - Fit: the list did not move, so the content ends where it did before (Simple about 40 px, Studio about 6 px above the bottom safe area).
  - Switch followed offline with `flow.js`: `A-S60-Settings` → Studio → `B-S60-Settings` → Simple → `A-S60-Settings` → back → `A-S10-Home`; and `B-S15-You` → Settings → `B-S60-Settings` → Simple → `A-S60-Settings`.
  - Screenshot of both Settings screens side by side at 2× inspected.
  - Not verified: rendering in the real canvas runtime (same limit as the rest of the canvas). Flutter checks not applicable (no Dart source touched).
- AC evidence: AC1 screenshot and `K.modeSwitch()` (one component used by both) · AC2 the two `flow.js` runs · AC3 the byte comparison from the heading down · AC4 check and lint totals · AC5 file-by-file comparison · AC6 `screen-inventory.md` S-60 row, `mode-question.md` §5, the two preview sheets.
- Git: repository not initialised, so no commit was made.
- Follow-up WIs created: none.
