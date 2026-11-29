# FEAT-001 — Music player UI/UX design (research → direction → all screens → two variants)

**Status:** Done · **Created:** 2026-11-30 (request received 2026-11-29 23:56 IST) · **Closed:** 2026-11-30

## 1. Original request (verbatim)

> Prepare a unique and interactive and most modern clean and attractive design for music player. Do not just design first research about the possible designs and prepare a best one color and ux,ui wise. Then design all the possible screens for the music players which users wants in their app. Then design two varients one clean and simple and compact in design, and other is bit loaded with features like bit advance, and let me decide which one should be final.

## 2. Interpretation

A **design-only** feature. Research comes first; from it we derive one recommended design language (colour, typography, shape, motion, UX rules). We then list every screen users expect from a music player and design them twice on a shared design language:

- **Variant A — "Acoustic"**: clean, simple, compact.
- **Variant B — "Studio"**: feature-rich, advanced.

The user picks the final variant. No Flutter code is written in this feature; implementation is a follow-up feature created after the decision.

## 3. Goals

- G1 — Sourced research on current music-player design: trends, patterns that work, pitfalls, what users ask for.
- G2 — One recommended design direction: colour system (dark + light), typography, shape, motion, UX principles, with tokens.
- G3 — Inventory of every screen, sheet and state users expect.
- G4 — Variant A designed for all its screens.
- G5 — Variant B designed for all its screens.
- G6 — Each variant is interactive (clickable prototype), not only static pictures.
- G7 — Side-by-side comparison and the user's decision recorded.

## 4. Out of scope

- Flutter implementation (theme, widgets, audio engine, state management, routing).
- Choosing a music backend / streaming provider; real catalogue content.
- Tablet, desktop and web layouts (phone portrait first; adaptive layouts are a later feature).
- Final logo, brand identity and store assets.
- Podcasts, audiobooks, video.

## 5. Assumptions

- A1 — Phone-first, reference frame 390 × 844 pt.
- A2 — Content source is undecided, so the designs cover a library that can hold **local files and an online catalogue**. Screens that only make sense for one source are tagged `local` or `stream` in the screen inventory so they can be dropped later.
- A3 — Dark theme is primary; a light theme is defined in tokens and shown on sample screens.
- A4 — All placeholder content is fictional (no real artists, albums, artwork or third-party brands).
- A5 — Fonts must be usable in Flutter (Google Fonts or bundled).
- A6 — Both variants share one design language. They differ in density, navigation and feature set, so the choice between them is about product scope rather than colour taste.
- A7 — "Offbeat" (from the project name) is used as the working product name.

## 6. Open questions

Non-blocking: each has an assumed default so work can proceed. Answers will be recorded here.

| # | Question | Assumed default | Answer | Date |
|---|---|---|---|---|
| Q1 | Where does the music come from: local files, a streaming API, or both? | Both / undecided (A2) | — | — |
| Q2 | Are user accounts needed (sign-in, sync)? | Optional; sign-in designed only in Variant B | — | — |
| Q3 | Which platforms ship first? | Android + iOS phones | — | — |
| Q4 | Is "Offbeat" the final app name? | Working name | — | — |

## 7. Impact analysis (vs. ARCHITECTURE.md v0)

| Area / file | Change | New / Modified / Removed |
|---|---|---|
| `lib/`, `test/`, `pubspec.yaml`, platform folders | None | — |
| `docs/features/FEAT-001-music-player-ui-design/**` | Requirement, research, design direction, screen inventory, variant notes, decision, work items, prompts, design sources | New |
| `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/features/README.md` | Status and log entries | Modified |
| `docs/architecture/ARCHITECTURE.md` | None (no code structure changes) | — |
| Claude Design artifact (hosted outside the repo) | Design canvas with both variants | New |

Architecture change needed? **No** → no ADR. The chosen design will later drive ADRs (theming, state management, routing) in the implementation feature.

## 8. Work item breakdown

| Order | WI | Title | Depends on | Status |
|---|---|---|---|---|
| 1 | WI-001 | Research the music-player design landscape and user needs | — | Done |
| 2 | WI-002 | Define the design direction (colour, type, shape, motion, UX principles) | WI-001 | Done |
| 3 | WI-003 | Screen inventory and navigation map | WI-001, WI-002 | Done |
| 4 | WI-004 | Build the design canvas foundation (tokens, frame, components) | WI-002, WI-003 | Done |
| 4a | WI-008 | Reconcile the icon family in design-direction.md (added 2026-11-30, found during WI-004) | WI-004 | Done |
| 5 | WI-005 | Design Variant A "Acoustic" — all screens + prototype | WI-004, WI-008 | Done |
| 6 | WI-006 | Design Variant B "Studio" — all screens + prototype | WI-005 | Done |
| 7 | WI-007 | Comparison and variant decision | WI-005, WI-006 | Done |
| 8 | WI-009 | Reconcile documents with Variant B details (added 2026-11-30, found during WI-006; made Ready by the decision) | WI-007 | Done |

Live status is tracked in `docs/work-items/BACKLOG.md`.

## 9. Feature-level definition of done

- [x] All WIs Done (WI-001 to WI-009, see BACKLOG)
- [x] User's variant decision recorded in `decision.md` (§6, 2026-11-30)
- [x] CHANGELOG entries present for every WI
- [x] Follow-up implementation feature logged in BACKLOG (FEAT-002, Proposed)
- [x] ARCHITECTURE.md needs no change (design-only feature)

## 10. Process note

This feature touches no Dart code, so the three Flutter checks in CLAUDE.md §3.4 (`dart format`, `flutter analyze`, `flutter test`) do not apply to its work items. Each WI defines its own verification instead (source checks for research, computed contrast for colour, rendered-screen checks for design). The exception is recorded in every WI as CLAUDE.md §6 requires, and a proposal to cover non-code work items in CLAUDE.md is parked in the BACKLOG for the user's approval.

## 11. Outcome (added at close, 2026-11-30)

- Delivered: research (39 sources), the "Lamplight" design direction, a 45-entry screen inventory, and a design canvas with 73 artboards: Foundations, 26 for Variant A "Acoustic" and 46 for Variant B "Studio", linked as clickable prototypes.
- The owner's decision (`decision.md` §6): **keep both**. Offbeat is one app with two modes, Simple (Variant A) and Studio (Variant B), and it asks each person which one they want.
- G7 asked for one final variant to be chosen. The owner chose both, so the closing condition is met by the recorded decision rather than by a single pick.
- Follow-ups: FEAT-003 designs the mode question and the Mode setting. FEAT-002 (the Flutter build of both modes) stays `Proposed` until the music-source question (Q1) is answered.
- Still open from §6: Q1 to Q4 have no answers yet; the assumed defaults were used throughout.
