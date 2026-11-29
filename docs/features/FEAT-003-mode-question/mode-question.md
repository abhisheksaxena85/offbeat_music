# The mode question: design notes

**FEAT-003 · started in WI-010 · 2026-11-30**

Offbeat ships both designs as two modes of one app. This file records how a person chooses between them: what the screen says, why it looks the way it does, and the rules the build has to follow.

- On the canvas: [S-06 Choose your mode](https://claude.ai/artifact/UrkoyVsCinFLgGomhLyTeC#artboard-AB-S06-ChooseMode) · [play it](https://claude.ai/artifact/UrkoyVsCinFLgGomhLyTeC#play-AB-S06-ChooseMode)
- Offline preview: [`modes-1-question.png`](../FEAT-001-music-player-ui-design/design/previews/modes-1-question.png)
- Source: `chooseMode()` in `../FEAT-001-music-player-ui-design/design/gen/s_shared.js`

## Names

| Name | Meaning |
|---|---|
| **Simple mode** ("Simple" in the app) | Variant A of the design, made under the name "Acoustic": three tabs, the fused dock, the essentials |
| **Studio mode** ("Studio" in the app) | Variant B of the design: five tabs, the mini-player, and the sound and library tools |
| **Mode** | Which of the two the app is showing. One setting, chosen at first run and changeable in Settings |

"Acoustic" remains the design name of the Simple layout in file names and closed records. "Studio" is also the name of one tab inside Studio mode (the tab with the sound tools); the two are told apart by context: the tab only exists in Studio mode.

## 1. Where the question sits

```
Launch ─▶ Welcome ─▶ S-06 "Simple or Studio?" ─┬─ Simple ─▶ Music access (Simple) ─▶ Home (Simple)
                                               └─ Studio ─▶ Music access (Studio) ─▶ Home (Studio)
```

- It is asked once, right after Welcome and before Music access, so the first real screen already has the layout the person chose.
- Back on S-06 returns to Welcome. Back on Music access returns to S-06, so a person can change their mind straight away.
- Launch and Welcome come before the question, so the app has one of each. The canvas still shows them twice (once per block) from the two-variant stage.

## 2. The screen

| Part | Text | Notes |
|---|---|---|
| Headline | Simple or Studio? | The headline is the question. Largest type style (display-xl) |
| Line under it | Choose a mode to start. You can switch any time in Settings. | Tells the person the choice is not final |
| Answer 1 (left) | Button: **Simple**. "Play, search and your library. Nothing else in the way." | Opens Music access in Simple |
| Answer 2 (right) | Button: **Studio**. "All of Simple, plus an equalizer, stats and more tools." | Opens Music access in Studio |

How it behaves:

- **One tap answers and continues.** There is no separate "Continue" step.
- **Nothing is pre-selected**, and neither answer is marked as recommended. The two answers have the same size, colour and weight.
- **The whole card is the control.** Tapping the picture, the button or the sentence does the same thing.
- Each answer shows that mode's Home screen in miniature, so the person sees what they are choosing: the fused dock with three tabs for Simple, the mini-player and five tabs for Studio.

## 3. Design choices

| Choice | Why |
|---|---|
| The headline asks the question in three words | The owner asked for "just a simple question". The two names appear in the same order as the two answers below |
| The previews are the real Home screens, scaled down | A drawing would have to be redrawn whenever Home changes, and a screenshot goes stale and needs one per theme and language. The generator places the actual Home markup at 39% size, so the preview can never disagree with the design. In Flutter the same idea is the real Home widget inside a scaled, non-interactive box |
| Simple on the left, Studio on the right | Same order as the headline and as the two blocks on the canvas; from less to more |
| Brass buttons, brass previews | Nothing is playing during first run, so the accent is the brass fallback (design-direction §2.1). The two previews "play" Second Summer, the brass sleeve, so the screen has one accent and not two near-identical ones |
| Two filled buttons on one screen | Principle P3 allows one primary action per screen. Here the one action is answering, and it has two equal answers. Making either one quieter would recommend the other |
| Cards use the kit's card radius (14), buttons are full pills, previews keep artwork corners (10) | "Square is music, round is control" (P8) |

Alternatives that were tried or considered:

| Alternative | Verdict | Reason |
|---|---|---|
| Neutral (grey) answer buttons | Rejected | Rendered and compared: they read as secondary buttons next to the brass "Get started" and "Allow access" on the neighbouring screens |
| Mode name as a title with a round arrow button | Rejected | Rendered and compared: elegant, but an arrow can read as "more about this" where a named button reads as "choose this" |
| Hand-drawn schematic of each mode | Rejected | Would need redrawing with every design change (see above) |
| Select a card, then press "Continue" | Rejected | One more tap for a choice that is undone in one tap |
| A default selection | Rejected | A pre-selected answer is a recommendation; the owner wants the person to decide |
| Asking after Music access | Rejected | The person would see one layout during setup and possibly another after it |

## 4. What a mode changes

| | Changes with the mode | Stays the same |
|---|---|---|
| Layout | Dock, number of tabs, density, the Now Playing tools | The design language, the transport row position, the queue and lyrics sheet |
| Tools | Studio shows the equalizer, playback tools, stats, folders, tags, downloads manager and the rest of the Studio screens | Play, search, library, playlists, queue, lyrics, sleep timer presets |
| The person's music | Nothing | Library, playlists, queue, downloads, history |
| Sound settings | Nothing: a setting made in Studio keeps applying in Simple (assumption A4, open as Q3) | — |

The full list of what each mode contains is the feature matrix in `../FEAT-001-music-player-ui-design/screen-inventory.md` §9.

## 5. Changing mode later (WI-011)

- On the canvas: Settings in [Simple](https://claude.ai/artifact/UrkoyVsCinFLgGomhLyTeC#artboard-A-S60-Settings) and in [Studio](https://claude.ai/artifact/UrkoyVsCinFLgGomhLyTeC#artboard-B-S60-Settings)
- Source: `K.modeSwitch()` in `../FEAT-001-music-player-ui-design/design/gen/kit.js`, used by `settings()` in `s_shared.js` in the same folder

Settings has one new control in both modes: the word "Mode" and a two-way switch, **Simple | Studio**, in the top bar across from the back button.

| Choice | Why |
|---|---|
| In the top bar | Both Settings screens were nearly full (Studio had about 6 px to spare). The top bar had an empty slot, so the control costs no height and no existing row had to be removed, renamed or moved |
| Same component, same place, same words in both modes | Switching opens Settings in the other mode, and the control is exactly where the finger already is. It feels like the screen changing around a control that stays put |
| A two-way switch, not a row that opens another screen | There are only two modes; one tap is enough |
| Neutral colours, same look as the Theme control one size down | It is a setting, not the primary action. The mode that is on has the darker pill, as in the Theme control |
| No confirmation | Nothing is lost by switching (§4) and it is undone with one tap (assumption A5) |
| Uses the names from the question | Same words all the way through the flow (design-direction §8) |

What happens on a switch, for the build: the app shell is rebuilt in the other mode and the person stays in Settings. Playback does not stop.

## 6. Rules for the build (input to FEAT-002)

1. Ask once. Store the answer on the device. Do not ask again after an update if an answer is stored.
2. If the app is closed on this screen before an answer is given, show the question again at the next launch.
3. The answer decides which app shell is built: three tabs with the fused dock, or five tabs with the mini-player.
4. Each answer is one control for assistive technology: its name is the mode, its description is the sentence. The previews are decoration and are hidden from screen readers.
5. The previews are the real Home of each mode, not images.

## 7. Open points

| # | Point | Status |
|---|---|---|
| 1 | Studio's copy of Welcome has an "I already have an account" link; Simple's copy does not. Since Welcome comes before the question, the app needs one answer | Open: depends on whether accounts exist at all (FEAT-001 Q2) |
| 2 | If accounts exist, restore the saved mode at sign-in and skip the question | Open (FEAT-003 Q2); assumed yes |
| 3 | "Pick your taste" (S-04) is reached from Sign in, not from Music access, in the Studio prototype | Unchanged by this feature; noted because the first-run order is described here |
| 4 | The question is designed in the dark theme only, like the other first-run screens | Light samples exist for Home and Now Playing only (S-76) |

## 8. How it was checked

- WI-010: automated checks on all 74 artboards: 0 runtime errors, 0 touch targets under 44 × 44 px, 0 horizontal overflow, 0 contrast failures, 0 truncated text; 797 links between artboards, 0 dead; 0 colours outside the palette.
- WI-010: one thing the automated check does not catch. A finer measurement made during WI-010 found the playlist title "Rain on the window" cut to "Rain on the windo…" by half a pixel on three Studio artboards (Home, Genre, light Home). It was there before this feature. Because the Studio preview on S-06 is the real Studio Home, the same cut-off is in the preview, at a size where it cannot be read. Logged as BUG-001; not fixed in this feature because it is outside its work items.
- WI-010: the first-run links were followed offline with `design/preview/flow.js` in both blocks, forwards and back. The four changed first-run artboards differ from the previous build in exactly one link target each.
- WI-011: the same automated checks pass on all 74 artboards after the Mode switch was added (799 links, 0 dead). Only the two Settings artboards differ from the previous build, and in each of them everything from the "Settings" heading down is byte-identical, so no existing row changed. The switch was followed offline in both directions. Canvas version after WI-011: `1795984016-d989`.
- WI-012: the thirteen row titles on the canvas were reworded to "Simple mode: …" and "Studio mode: …". Only `canvas.json` changed, and in it only the text of those thirteen notes. Canvas version after WI-012: `1795989725-9250`.
- As with the rest of the canvas, behaviour inside the real canvas runtime has not been confirmed by a screenshot from this session (see `design-artifact.md`, "Notes and known limits").
