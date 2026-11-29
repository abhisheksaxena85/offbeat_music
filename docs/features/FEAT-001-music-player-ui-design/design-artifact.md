# Design artifact

**WI-004 · FEAT-001 · 2026-11-30**

The designs live on a Claude Design canvas. This file records where it is and how it is built.

| | |
|---|---|
| Canvas | <https://claude.ai/artifact/UrkoyVsCinFLgGomhLyTeC> (private to the owner until shared) |
| Title | Offbeat music player: two design variants |
| First artboard | Foundations: Lamplight (`Main.dc.html`) |
| Sources in this repo | [`design/`](design/) |

## Names

The owner decided on 2026-11-30 to ship both designs as two modes of one app (`decision.md` §6). The canvas and the documents use the mode names:

| Name used now | What it is | Where the older name still appears |
|---|---|---|
| **Simple mode** | Variant A, designed under the name "Acoustic" (WI-005) | Artboard files starting `A-`, `variant-a-acoustic.md`, the "Dock, Acoustic" label on Foundations, closed work items |
| **Studio mode** | Variant B, designed under the name "Studio" (WI-006) | Artboard files starting `B-`, `variant-b-studio.md`, closed work items |

Files and closed records keep the older names on purpose: renaming them would break links and rewrite history.

## How the canvas is organised

- **Foundations** sits at the top: colour tokens for dark and light, colour derived from five sample sleeves, the type scale, and the core components.
- Below it, one row per screen group from [`screen-inventory.md`](screen-inventory.md). In every row the **Simple mode** screens are on the left and the **Studio mode** screens are on the right, so the same group can be compared side by side. The row titles on the canvas use these names.
- Between the two blocks, level with the first-run row, sits **S-06 Choose your mode**: the one screen that belongs to both. A note beside it says where each answer leads. Its file is `AB-S06-ChooseMode.dc.html`; every other artboard file starts with `A-` or `B-`.
- Each artboard is named with its inventory ID, for example "S-30 Now Playing".
- Artboards marked interactive can be played: tabs and rows link to other artboards, and the player screens respond to taps.

## How the artboards are made

Each artboard is one self-contained file in the canvas format (literal markup with inline styles, so text and styles stay editable on the canvas). The files are generated from a small kit so that both variants share exactly the same tokens and components:

| Path | What it is |
|---|---|
| `design/gen/kit.js` | Tokens (identical to `design-direction.md`), type styles, icons, and shared components: dock, rows, tiles, cards, chips, buttons, sheets, seek bar |
| `design/gen/data.js` | The fictional catalogue used in every screen (artists, albums, tracks, one original lyric) |
| `design/gen/sleeves.js` | Generates the two-colour sleeves as SVG files in `design/assets/` |
| `design/gen/s_*.js`, `screens.js` | The screens |
| `design/gen/build.js` | Writes the artboards and the canvas layout |
| `design/preview/` | Offline preview tools used for checking: a local stand-in for the canvas runtime, a screenshot script, the automated checks, and `flow.js`, which follows links through the prototype |
| `design/previews/` | Contact sheets of the screens, for reading without the canvas |

The two previews on S-06 are not pictures. The generator places the real Home screen of each mode inside the card at 39% size, with its links and buttons turned into plain boxes (`mini()` and `still()` in `kit.js`), so the previews always match the Home artboards.

Rebuild: `npm install`, then `node gen/sleeves.js` and `node gen/build.js` inside `design/`.

## Notes and known limits

- **Icons.** The canvas requires inline stroke icons, so the artboards use the open-source Lucide set. `design-direction.md` §5 named Material Symbols Rounded. Reconciling the document is logged as WI-008.
- **Fonts.** Bricolage Grotesque loads from Google Fonts on the canvas.
- **Images.** The 24 sleeve and artist images are uploaded to the canvas as assets; `design/assets/urls.json` maps each to its canvas address.
- **How it was checked.** Screens were rendered offline with the preview tools and inspected as screenshots. The live canvas could not be opened from the working session (the browser needs the owner's approval for claude.ai), so behaviour inside the real canvas runtime is not yet confirmed by a screenshot.

## Revision history

| Date | Change | Previous state | WI |
|---|---|---|---|
| 2026-11-30 | Canvas version `1795983566-ed19`: 74 artboards. Added S-06 Choose your mode between the two blocks, with one note. "Get started" on both Welcome artboards and the back button on both Music access artboards now lead to S-06. No existing frame moved | Version `1795980417-f880`: 73 artboards (Foundations, 26 Acoustic, 46 Studio); the two blocks were not connected | WI-010 |
| 2026-11-30 | Canvas version `1795984016-d989`: Settings in both modes has a Mode switch (Simple / Studio) in the top bar. Only the two Settings artboards changed | Version `1795983566-ed19`: Settings had a back button only in the top bar | WI-011 (row added in WI-012, which is the next work item allowed to edit this file) |
| 2026-11-30 | Canvas version `1795989725-9250`: the thirteen row titles read "Simple mode: …" and "Studio mode: …". Added the "Names" section above. The paragraph about the S-06 previews moved below the table it had split (wording unchanged) | Version `1795984016-d989`: row titles read "Acoustic: …" and "Studio: …"; this document called the blocks Acoustic and Studio | WI-012 |
