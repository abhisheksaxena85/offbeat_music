# Variant decision

**WI-007 · FEAT-001 · 2026-11-30**

Both variants use the same design language ("Lamplight": see [`design-direction.md`](design-direction.md)). The choice is about how much the app does, not about colour or style.

- Canvas: <https://claude.ai/artifact/UrkoyVsCinFLgGomhLyTeC> — Acoustic on the left of every row, Studio on the right
- Offline previews: [`design/previews/`](design/previews/)
- Detail: [`variant-a-acoustic.md`](variant-a-acoustic.md), [`variant-b-studio.md`](variant-b-studio.md)

## 1. Side by side

| | A "Acoustic" | B "Studio" |
|---|---|---|
| In one line | Open, press play, nothing in the way | The same player with the whole hi-fi rack |
| Destinations | 3: Home, Search, Library | 5: Home, Search, Library, Studio, You |
| Persistent player | Fused into the dock: turning sleeve with progress ring, play/pause | Full mini-player row: title, previous, play/pause, next |
| Bottom chrome | 64 px | About 120 px |
| Now Playing | Sleeve, title, seek bar, transport, one "Up next" line | Adds waveform seek, quality and output chips, lyric line, tools row |
| Queue | One queue: reorder, shuffle, repeat | Adds saved queues, clear, select mode |
| Lyrics | Synced, tap a line to seek | Adds translate and a share card |
| Sound | Three switches: crossfade, gapless, normalise | 7-band equalizer with presets, crossfade length, speed, mono, per-device memory |
| Library | Pins, playlists, albums, artists, songs | Adds folders, downloads manager, sort, grid, multi-select, smart playlists, tag editor |
| Personal | Settings on one page | Listening stats, history, appearance options, optional account |
| Extras | Sleep timer presets, one widget | Custom timer with fade-out, output picker, car mode, visualizer, three widgets |
| Artboards | 26 | 46 |
| List row height | 60 px | 52 px |

Identical in both: the design language, the transport row position, the dock position, the queue-and-lyrics sheet, colour that follows the artwork, dark and light themes.

## 2. The case for each

**Acoustic**

- The research found a clear group of listeners asking for a player that simply plays (N1 in `research.md`), and complaints about crowded player screens.
- Less to build and test: 26 screens, and no audio effects chain, download manager, tag writing or stats storage.
- It does not depend on the open questions (music source, accounts): every screen works for local files or a catalogue.
- Main cost: listeners who want an equalizer or queue tools have nowhere to go, and the track title is hidden in the dock most of the time.

**Studio**

- The research also found listeners who choose a player for its tools: equalizer, crossfade, several queues, folders, tags, formats (N8, N11).
- A simple player is a crowded space; the tools are what would set this app apart for keen listeners.
- Main cost: 21 more screens and several hard pieces of engineering (equalizer and crossfade in the audio pipeline, downloads, smart-playlist rules, tag writing, stats). About 120 px of permanent chrome. Several screens only make sense for one music source, so the source question must be answered first.

## 3. A third path: Acoustic first, Studio tools added later

Because the two share one skeleton, the choice does not have to be all-or-nothing. Acoustic's screens are the core of Studio's. A route that keeps both doors open:

1. Build Acoustic as the first release.
2. Add Studio tools one at a time, in the order listeners ask for them. A sensible first three: equalizer, full queue tools, listening stats.
3. Move to five tabs only when there are enough tools to fill the Studio tab.

The cost of this route: the dock has to change from the fused form to the mini-player form at step 3, which existing users will notice.

## 4. Recommendation

> **This is a recommendation, not the decision.**
>
> Take the third path: ship **Acoustic** first, then add Studio's tools on top of it.
>
> Reasons: the project is at the starting template, so the shortest path to a working, good-looking player matters most; Acoustic does not need the open questions answered; and nothing built for Acoustic is thrown away if Studio follows.
>
> Choose **Studio** outright instead if the app is aimed mainly at listeners with large local libraries, where the tools are the reason to install it.

## 5. Questions the decision depends on

| # | Question | Why it matters |
|---|---|---|
| Q1 | Local files, a streaming catalogue, or both? | Decides whether Folders, Tag editor, Downloads, Genre, Pick your taste and Sign in are needed at all |
| Q2 | Are accounts needed? | Sign-in and sync exist only in Studio |

## 6. Decision

| Field | Value |
|---|---|
| Decision | **Both. Offbeat is one app with two modes, and it asks each person which one they want.** |
| Chosen variant | A and B together: **Simple mode** is Variant A "Acoustic", **Studio mode** is Variant B "Studio" |
| Owner's words | "I liked the varient B most, but Varient A can not be ignored. So do one thing go with both design and add just a simple question to user where he likes studio mode or simple mode. And according to his input proceed further." |
| Date | 2026-11-30 |

What the decision means:

- Studio is the owner's favourite, and Simple stays as an equal choice. Neither design is dropped.
- The app needs one new thing that neither variant has: a question ("Simple or Studio?") and a way to change the answer later. That is new design work, planned as its own feature (FEAT-003) because CLAUDE.md §1 treats a change to an existing feature as a new feature request.
- The decision is different from the recommendation in §4 (Acoustic first, Studio tools later). The owner's decision stands. Its cost is stated here so it is not a surprise later: both sets of screens are now in scope for the build, which is the largest of the three options compared above.
- From here on the documents use the owner's names: **Simple mode** and **Studio mode**. "Acoustic" stays as the design name of the Simple layout in the files that already use it.

## 7. What happens after the decision

1. The owner's words are recorded above and WI-007 is closed, which closes FEAT-001.
2. If Studio (or any Studio tool) is chosen: run WI-009 to bring `screen-inventory.md` and `design-direction.md` in line with the built design (7-band equalizer, chart colour rule).
3. Plan FEAT-002, the Flutter implementation of the chosen variant. Its first work items will be ADRs for folder structure, state management, routing and theming, each needing the owner's approval.

## 8. What follows from this decision (added 2026-11-30)

Section 7 was written before the decision and assumed one variant would be picked. With both chosen, the steps are:

1. WI-007 is closed with the owner's words recorded in §6.
2. WI-009 runs, because Studio is in: `screen-inventory.md` and `design-direction.md` are brought in line with the built design. That closes FEAT-001.
3. FEAT-003 designs the mode question and the Mode setting on the same canvas.
4. FEAT-002 (still `Proposed`) becomes "build both modes and the mode question in Flutter". It cannot be planned until the music-source question (§5, Q1) is answered, and its first work items are decisions (ADRs) that need the owner's approval.
