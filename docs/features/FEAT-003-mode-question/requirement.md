# FEAT-003 — Two modes in one app: the "Simple or Studio" question

**Status:** Done · **Created:** 2026-11-30 · **Closed:** 2026-11-30

Builds on FEAT-001 (music player UI/UX design). It changes designs made in WI-005 (Variant A "Acoustic") and WI-006 (Variant B "Studio"), and follows from the decision recorded in WI-007 (`../FEAT-001-music-player-ui-design/decision.md` §6). CLAUDE.md §1 treats a change to an existing feature as a new feature request, so it has its own ID.

## 1. Original request (verbatim)

> I liked the varient B most, but Varient A can not be ignored. So do one thing go with both design and add just a simple question to user where he likes studio mode or simple mode. And according to his input proceed further.

## 2. Interpretation

Both designs ship in one app as two **modes**. The app asks each person one simple question, "Simple or Studio?", and then carries on in the mode they picked.

- **Simple mode** is Variant A "Acoustic". **Studio mode** is Variant B "Studio".
- "According to his input proceed further" is read as: *the app* continues in the chosen mode. It is not read as an instruction to start the Flutter build; that stays FEAT-002 and needs its own go-ahead (see §6, Q1).
- A **design-only** feature, like FEAT-001: the work is on the design canvas and in the documents. No Dart code.

## 3. Goals

- G1 — One question screen, shown once during first run, with two choices: Simple and Studio.
- G2 — The choice leads into that mode's screens. The prototype on the canvas works for both choices.
- G3 — The answer is not final: a person can change mode later, in either mode.
- G4 — The canvas and the documents use the owner's names (Simple mode, Studio mode) and show how the two fit into one app.

## 4. Out of scope

- The Flutter build of the two modes and of the question (FEAT-002, still `Proposed`).
- Redesigning any existing screen beyond the links that lead to and from the question, and the one new control in Settings.
- Merging screens that exist twice on the canvas (Launch and Welcome appear in both blocks; see A6).
- Accounts, and syncing the chosen mode between devices.
- Renaming files, artboard file names or closed work items from "Acoustic" to "Simple".

## 5. Assumptions

- A1 — The question comes right after Welcome and before Music access, so the first real screen a person sees already has the layout they chose.
- A2 — Neither choice is pre-selected and neither is marked as recommended. One tap chooses and continues.
- A3 — A mode changes the **layout and which tools are shown**. It does not change the person's music: library, playlists, queue, downloads and history are the same in both modes.
- A4 — Sound settings made in Studio (for example an equalizer preset) keep applying after a switch to Simple; Simple just does not show the controls.
- A5 — Changing mode is done in Settings, takes effect at once and asks for no confirmation, because nothing is lost and it can be undone with one tap.
- A6 — Launch and Welcome come before the question, so the app has one of each. The canvas keeps its two copies (one per block) from the two-variant stage; they differ only in Studio's "I already have an account" link.
- A7 — User-facing names are "Simple" and "Studio".

## 6. Open questions

Non-blocking: each has an assumed default so the design can proceed.

| # | Question | Assumed default | Answer | Date |
|---|---|---|---|---|
| Q1 | (FEAT-001 Q1, still open) Where does the music come from: local files, a streaming service, or both? | Both / undecided | — | — |
| Q2 | If accounts are added (FEAT-001 Q2), is the mode saved to the account and restored at sign-in instead of being asked again? | Yes; ask only when no saved mode exists | — | — |
| Q3 | Should sound settings made in Studio keep applying in Simple (A4)? | Yes | — | — |

Q1 does not affect this design, but it blocks planning the build (FEAT-002).

## 7. Impact analysis (vs. ARCHITECTURE.md v0)

| Area / file | Change | New / Modified / Removed |
|---|---|---|
| `lib/`, `test/`, `pubspec.yaml`, platform folders | None | — |
| `docs/architecture/ARCHITECTURE.md` | None (no code structure changes) | — |
| Design canvas (hosted outside the repo) | One new artboard (S-06 Choose your mode) and one note; links changed on four first-run artboards; one control added to the two Settings artboards; block titles reworded | New / Modified |
| `docs/features/FEAT-001-music-player-ui-design/design/**` | Generator and previews for the above. The generator is the single source of the canvas, so it stays where it is | Modified |
| `docs/features/FEAT-001-music-player-ui-design/screen-inventory.md`, `design-artifact.md` | New screen, changed first-run order, the mode control, the names of the modes. Each change gets a revision-history row | Modified |
| `docs/features/FEAT-003-mode-question/**` | Requirement, design notes, work items, prompts | New |
| `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/features/README.md` | Status and log entries | Modified |

**Existing behaviour that changes** (the previous state is recorded in each work item's "Before" section):

| Where | Now | After |
|---|---|---|
| Welcome (both blocks), "Get started" | Opens Music access | Opens the mode question |
| Music access (both blocks), back | Returns to Welcome | Returns to the mode question |
| Settings (both modes) | No mode to change (each variant was a separate app) | A "Mode" control at the top of the screen; every existing row stays |

Architecture change needed? **No** → no ADR in this feature. The two-mode decision *will* need one in FEAT-002 (where the mode is stored, and how the app shell switches layout), with the owner's approval.

## 8. Work item breakdown

| Order | WI | Title | Depends on | Status |
|---|---|---|---|---|
| 1 | WI-010 | Design the mode question (S-06) and wire it into first run | — (FEAT-001 closed) | Done |
| 2 | WI-011 | Add the mode switch to Settings in both modes | WI-010 | Done |
| 3 | WI-012 | Use the owner's names for the two modes on the canvas and in the documents | WI-010, WI-011 | Done |

Live status is tracked in `docs/work-items/BACKLOG.md`.

## 9. Feature-level definition of done

- [x] All WIs Done (WI-010, WI-011, WI-012; see BACKLOG)
- [x] The prototype on the canvas runs from Welcome through the question into both modes, and from each mode's Settings into the other (followed offline with `design/preview/flow.js`; see WI-010 and WI-011)
- [x] CHANGELOG entries present for every WI
- [x] ARCHITECTURE.md needs no change (design-only feature)

## 10. Process note

No Dart code is touched, so the three Flutter checks in CLAUDE.md §3.4 do not apply. Each WI defines its own verification (automated checks on the rendered artboards, a comparison of the build against the previous build, and a read of the screenshots). The exception is recorded in every WI as CLAUDE.md §6 requires.

## 11. Outcome (added at close, 2026-11-30)

- Delivered on the canvas (version `1795989725-9250`, 74 artboards): the question screen **S-06 Choose your mode** between Welcome and Music access; links from it into both modes and back; a **Mode** switch at the top of Settings in both modes; row titles that say "Simple mode" and "Studio mode".
- Design notes, rules for the build and open points: `mode-question.md`.
- The same request arrived a second time on 2026-11-30 at 03:30 IST, word for word, while WI-011 was in progress. It was classified as this feature, not as a new one (recorded in WI-011's log).
- Found on the way and not fixed here: BUG-001 (a playlist title cut by half a pixel on three Studio artboards), `Proposed`.
- Open: Q1 to Q3 in §6 have no answers yet; the assumed defaults were used. Q1 (where the music comes from) blocks planning FEAT-002, the Flutter build.
- Not confirmed: how the artboards render inside the real canvas runtime. All checks were made with the offline preview tools.
