# WI-010 — Design the mode question (S-06) and wire it into first run

| Field | Value |
|---|---|
| Feature | FEAT-003 |
| Status | Done |
| Depends on | — (FEAT-001 closed) |
| Prompt | `../prompts/WI-010.prompt.md` |
| Related ADR | none |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

The canvas has one new screen, "S-06 Choose your mode", asked once after Welcome. Picking Simple continues in the Simple screens (Variant A); picking Studio continues in the Studio screens (Variant B).

Origin: the owner's decision of 2026-11-30 (WI-007). References WI-005 and WI-006, whose first-run screens get new links.

## 2. Scope

**In scope**
- A new artboard, `AB-S06-ChooseMode.dc.html`, in a free spot between the two blocks of the first-run row, with one sticky note that explains the fork
- Links: "Get started" on both Welcome artboards opens S-06; the back button on both Music access artboards returns to S-06; the two choices on S-06 open that mode's Music access; back on S-06 returns to Welcome
- The generator in `design/gen/` (the single source of the canvas) and the offline tools in `design/preview/` if they need to know about the new screen
- `screen-inventory.md`: the S-06 row, the first-run order, the navigation maps, the totals, a revision row
- `mode-question.md`: design notes for the question (copy, behaviour, what a mode changes, open points)
- A preview sheet in `design/previews/`; the canvas description in `design-artifact.md`

**Out of scope**
- Changing mode later in Settings (WI-011)
- Renaming block titles and documents to the owner's names (WI-012)
- Any other change to an existing artboard: layout, copy and colours of Welcome and Music access stay as they are
- Moving or resizing any existing frame on the canvas
- Merging the two copies of Launch and Welcome

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| docs/features/FEAT-003-mode-question/mode-question.md | New |
| docs/features/FEAT-001-music-player-ui-design/design/gen/*.js | Modify |
| docs/features/FEAT-001-music-player-ui-design/design/preview/* | Modify (only if the checks need it) |
| docs/features/FEAT-001-music-player-ui-design/design/previews/modes-1-question.png | New |
| docs/features/FEAT-001-music-player-ui-design/design/README.md | Modify |
| docs/features/FEAT-001-music-player-ui-design/screen-inventory.md | Modify |
| docs/features/FEAT-001-music-player-ui-design/design-artifact.md | Modify |
| Canvas: `project/AB-S06-ChooseMode.dc.html` | New |
| Canvas: `project/A-S02-Welcome.dc.html`, `project/B-S02-Welcome.dc.html`, `project/A-S03-MusicAccess.dc.html`, `project/B-S03-MusicAccess.dc.html` | Modify (links only) |
| Canvas: `project/canvas.json` | Modify (one board and one note added) |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` | Modify (status and log only) |

## 4. Acceptance criteria

- [x] AC1 — S-06 asks one question with exactly two choices, Simple and Studio. Neither is pre-selected or marked as recommended. Each choice shows what the mode looks like and says in one sentence what it is. The screen says the choice can be changed later.
- [x] AC2 — The prototype works in both directions: Welcome → "Get started" → S-06 in both blocks; Simple → `A-S03-MusicAccess`; Studio → `B-S03-MusicAccess`; back on either Music access → S-06; back on S-06 → Welcome.
- [x] AC3 — The screen follows Lamplight: only tokens, type styles and components from the kit; no colour outside the palette.
- [x] AC4 — Automated checks pass on every artboard: 0 runtime errors, 0 touch targets under 44 × 44 px, 0 horizontal overflow, 0 contrast failures, 0 truncated text, 0 dead links, 0 off-system colours.
- [x] AC5 — On the canvas no existing frame or note moved or changed: every existing `boards` and `notes` entry in `canvas.json` is identical before and after; exactly one board and one note are added, and the new frame covers nothing.
- [x] AC6 — Apart from the new artboard, only the four first-run artboards named above differ from the previous build, and they differ only in link targets.
- [x] AC7 — `screen-inventory.md` lists S-06 and the new first-run order; `mode-question.md` exists; the preview sheet is in the repo.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] Verification steps from the prompt completed
- [x] CHANGELOG updated
- [x] BACKLOG status = Done

**Verification exception:** No Dart source is touched by this WI, so `dart format`, `flutter analyze` and `flutter test` (CLAUDE.md §3.4) are **not applicable**. They are replaced by the verification steps listed in this WI's prompt. Exception recorded per CLAUDE.md §6.

---

## 6. Before (filled when starting)

- Canvas before this WI: version `1795980417-f880`, 73 artboards and 13 notes; unchanged since it was published in WI-006 (checked against the canvas on 2026-11-30 before starting).
- Files and their current behaviour:
  - `A-S02-Welcome`: "Get started" opens `A-S03-MusicAccess`. `B-S02-Welcome`: "Get started" opens `B-S03-MusicAccess`; "I already have an account" opens `B-S05-SignIn`.
  - `A-S03-MusicAccess`: back opens `A-S02-Welcome`; "Not now" and "Continue" open `A-S10-Home`. `B-S03-MusicAccess`: back opens `B-S02-Welcome`; "Not now" and "Continue" open `B-S10-Home`.
  - There is no screen between Welcome and Music access, and no file named `AB-S06-ChooseMode.dc.html`. The two blocks of the canvas are not connected to each other anywhere.
  - Generator: `gen/kit.js` builds file names per variant only (`A-…`, `B-…`); `gen/build.js` places artboards in two blocks only (A at x = 0, B at x = 3840) and has no place for a screen that belongs to both.
  - `screen-inventory.md` §1 lists S-01 to S-05; totals: 45 entries, A covers 27, B covers 45.
- A copy of the current build (73 artboards and `canvas.json`) is kept for the file-by-file comparison, with a hash of every file.
- Current check status (run before any change): `check.js` on 73 artboards: runtime 0, small targets 0, overflow 0, contrast 0, truncated 0. `lint.js`: 794 links between artboards, 0 dead; 0 off-system colour uses.
- Current test status: not applicable (no code change).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Status → In Progress. |
| 2026-11-30 | Prompt check: the prompt's flow line says "(Studio only: Pick your taste)" follows Music access. In the built prototype Pick your taste follows Sign in, and Music access leads to Home in both modes. Nothing was changed to match the prompt; the real order is recorded in `mode-question.md` §6. |
| 2026-11-30 | Design: three versions of the answer control were rendered and compared (neutral buttons; brass buttons; mode name with a round arrow). Brass buttons chosen; reasons in `mode-question.md` §3. The previews are the real Home screens at 39% size, built with new kit helpers `mini()` and `still()`; `home()` in `s_core.js` was split so the same screen can be reused (the refactor alone left all 73 artboards byte-identical). |
| 2026-11-30 | Added `design/preview/flow.js` (follows links offline and checks where they land); allowed under "design/preview/* (only if the checks need it)". |
| 2026-11-30 | Out-of-scope discovery, not fixed here: the title "Rain on the window" is cut by half a pixel on three Studio artboards (it predates this WI), and the truncation check misses it. Logged as BUG-001 (Proposed). |
| 2026-11-30 | Published to the canvas: version `1795983566-ed19` over `1795980417-f880` (6 files: the new artboard, four changed artboards, `canvas.json`). The canvas index was read again right before publishing and was byte-identical to the previous build, so the new frame was placed on the live copy. |
| 2026-11-30 | Verified and closed. Status → Done. |

## 8. After (filled when closing)

- Files created:
  - Canvas: `project/AB-S06-ChooseMode.dc.html` ("S-06 Choose your mode", 390 × 844, at x 2390, y 1500, between the two blocks of the first-run row)
  - `docs/features/FEAT-003-mode-question/mode-question.md`
  - `docs/features/FEAT-001-music-player-ui-design/design/preview/flow.js`
  - `docs/features/FEAT-001-music-player-ui-design/design/previews/modes-1-question.png`
- Files modified:
  - Canvas: `project/A-S02-Welcome.dc.html`, `project/B-S02-Welcome.dc.html` ("Get started" now opens S-06); `project/A-S03-MusicAccess.dc.html`, `project/B-S03-MusicAccess.dc.html` (back now opens S-06); `project/canvas.json` (one board, one sticky note `n-AB-first`, one `order` entry)
  - Generator: `design/gen/kit.js` (file name for the shared screen, `still()`, `mini()`), `design/gen/s_core.js` (`homePhone()` split out of `home()`), `design/gen/s_shared.js` (`chooseMode()`, two link targets), `design/gen/screens.js`, `design/gen/build.js` (placement of a screen shared by both blocks)
  - Documents: `screen-inventory.md` (totals, S-06 row, first-run order and map, Onboarding row, revision row), `design-artifact.md` (organisation, tools, revision history), `design/README.md`
  - This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md` (status and log; BUG-001 added as Proposed)
- Files deleted: none
- Summary of change: the app now asks "Simple or Studio?" once, between Welcome and Music access. Each answer is one card showing that mode's real Home in miniature, a button with the mode's name and one sentence. One tap answers and continues; nothing is pre-selected. Simple continues in the Variant A screens, Studio in the Variant B screens, and back from Music access returns to the question.
- Verification:
  - `node preview/check.js` on 74 artboards: runtime 0, small targets 0, overflow 0, contrast 0, truncated 0. `node preview/lint.js`: 797 links between artboards, 0 dead; 0 off-system colour uses. (Before: 73 artboards, 794 links.)
  - File-by-file comparison with the previous build: 1 new artboard, 4 changed artboards, `canvas.json`; the other 69 artboards are byte-identical. In each of the 4 changed artboards exactly one tag differs, and only in its `href`.
  - Canvas index: all 73 existing `boards` entries and all 13 existing `notes` entries identical before and after; 1 board and 1 note added; the new frame (with its name strip) and the note (at its tallest) overlap nothing.
  - Links followed offline with `flow.js`: Launch → Welcome → S-06 → Simple → `A-S03-MusicAccess` → back → S-06 → back → Welcome; Welcome (Studio block) → S-06 → Studio → `B-S03-MusicAccess` → back → S-06 → Studio → Allow access → Continue → `B-S10-Home`. Tapping the preview picture answers too.
  - Screenshots of S-06 (alone at 2×, and in the flow next to Welcome and Music access) were inspected.
  - The repo copy of the generator, built in a clean folder, reproduces the published build byte for byte.
  - Not verified: rendering in the real canvas runtime (same limit as the rest of the canvas; see `design-artifact.md`). Flutter checks not applicable (no Dart source touched).
- AC evidence: AC1 `mode-question.md` §2 and the screenshot · AC2 the `flow.js` runs · AC3 lint: 0 off-system colours; only kit tokens and type styles used · AC4 check and lint totals above · AC5 canvas index comparison · AC6 file-by-file comparison · AC7 `screen-inventory.md` §1 and §8, `mode-question.md`, `design/previews/modes-1-question.png`.
- Known gap: the check reports 0 truncated text, but it cannot see overflow under one pixel. One title is cut that way on three existing Studio artboards and therefore inside the Studio preview on S-06, at a size where it cannot be read. Logged as BUG-001.
- Git: repository not initialised, so no commit was made.
- Follow-up WIs created: BUG-001 (Proposed).
