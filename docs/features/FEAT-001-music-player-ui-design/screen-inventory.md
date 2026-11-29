# Screen inventory and navigation map

**WI-003 · FEAT-001 · 2026-11-30** · Inputs: [`research.md`](research.md), [`design-direction.md`](design-direction.md)

Every screen, sheet and state a listener expects from a music player, with the variant that includes it.

- **A** = Variant A "Acoustic" (clean, simple, compact), which ships as **Simple mode** · **B** = Variant B "Studio" (feature-rich, advanced), which ships as **Studio mode**
- **Tag** `local` = only needed if the app plays files on the device · `stream` = only needed with an online catalogue or account · blank = needed either way
- ● included · ○ included in a reduced form (described in the row) · — not included

**Totals:** 46 inventory entries. Variant A covers 28 of them (2 in reduced form inside Settings); Variant B covers all 46. One entry, S-06, is a single screen shared by both.

---

## 1. First run

| ID | Screen | Purpose | Key elements | A | B | Tag |
|---|---|---|---|---|---|---|
| S-01 | Launch | Brand moment while the app loads | Mark, name | ● | ● | |
| S-02 | Welcome | Say what the app is and start | Headline, one line, "Get started"; B adds "Sign in" | ● | ● | |
| S-03 | Music access | Ask for access to music on the device, then show the scan | Reason, "Allow access", scan progress | ● | ● | `local` |
| S-04 | Pick your taste | Seed recommendations | Artist and genre picker, "Done" | — | ● | `stream` |
| S-05 | Sign in | Account for sync and backup | Email, continue, skip | — | ● | `stream` |
| S-06 | Choose your mode | Ask once whether the person wants Simple or Studio | Headline "Simple or Studio?", two answers side by side, each with that mode's Home in miniature, a button with the mode's name and one sentence. One screen, shared by both modes | ● | ● | |

First-run order: S-01 Launch → S-02 Welcome → **S-06 Choose your mode** → S-03 Music access → S-10 Home. IDs are never renumbered, so S-06 sits between S-02 and S-03 in the flow. S-04 and S-05 are reached from Welcome's "I already have an account" link in Studio. Design notes: [`../FEAT-003-mode-question/mode-question.md`](../FEAT-003-mode-question/mode-question.md).

## 2. Main destinations

| ID | Screen | Purpose | Key elements | A | B | Tag |
|---|---|---|---|---|---|---|
| S-10 | Home | Resume and find something to play fast | A: greeting, "Jump back in" tiles, one shelf, recent list. B: adds mood chips, daily mixes, new releases, stats teaser | ● | ● | |
| S-11 | Search: browse | Start a search or browse | Search field, recent searches, browse tiles; B adds voice button | ● | ● | |
| S-12 | Search: results | Find a track, album, artist, playlist or lyric | Top result, grouped results, lyric match; B adds filter chips | ● | ● | |
| S-13 | Library | Everything the user owns or saved | Pins, type chips, list; B adds Folders, Downloads, sort and grid toggle | ● | ● | |
| S-14 | Studio | Hub for sound tools | Equalizer preview, crossfade, sleep timer, output, speed, car mode, visualizer | — | ● | |
| S-15 | You | Listening summary and personal settings | Week summary, top artists, links to stats, appearance, settings, account | — | ● | |

## 3. Collections

| ID | Screen | Purpose | Key elements | A | B | Tag |
|---|---|---|---|---|---|---|
| S-20 | Album | Play an album | Sleeve, title, artist, play and shuffle, tracklist; B adds quality badge, download, credits link | ● | ● | |
| S-21 | Playlist | Play and manage a playlist (also Liked songs) | Cover, title, play and shuffle, tracks; B adds sort, download, collaborators | ● | ● | |
| S-22 | Artist | Explore an artist | Photo, name, play, popular tracks, albums; B adds follow, about, similar artists | ● | ● | |
| S-23 | Genre / mood | Browse one genre or mood | Header, playlists, new albums, top tracks | — | ● | `stream` |
| S-24 | Folders | Browse music by folder | Path, folders, files, play folder | — | ● | `local` |
| S-25 | Downloads | Manage offline music | Storage bar, downloading now, downloaded list, quality | — | ● | `stream` |
| S-26 | History | See what was played | Tracks grouped by day | — | ● | |

## 4. Playback

| ID | Screen | Purpose | Key elements | A | B | Tag |
|---|---|---|---|---|---|---|
| S-30 | Now Playing | Control the current track | Sleeve, title, like, seek, transport. A: plus one "Up next" line. B: waveform seek, quality and output chips, tools row, lyric preview | ● | ● | |
| S-31 | Dock | Persistent player and navigation | A: tabs + spinning sleeve with progress ring + play/pause in one bar. B: mini-player row above a five-tab bar. States: playing, paused, track change, nothing queued | ● | ● | |
| S-32 | Up Next | See and edit what plays next | Now playing row, reorderable queue, shuffle, repeat; B adds saved queues and "clear" | ● | ● | |
| S-33 | Lyrics | Follow the words | Synced lines, current line highlighted, tap a line to seek; B adds translation and share | ● | ● | |
| S-34 | Track options | Act on a track | Like, add to playlist, play next, add to queue, go to album or artist, sleep timer, share; B adds track info, edit tags, download | ● | ● | |
| S-35 | Add to playlist | Put a track in a playlist in one tap | Recent playlists, search, "New playlist" | ● | ● | |
| S-36 | Sleep timer | Stop music later | Presets, "End of track"; B adds custom time and fade-out | ● | ● | |
| S-37 | Output device | Choose where sound plays | This phone, Bluetooth, cast targets, volume | — | ● | |
| S-38 | Lyric share card | Share a lyric as an image | Selected lines on a sleeve-coloured card, style choices, share | — | ● | |
| S-39 | Visualizer | Full-screen ambient mode | Animated bars in artwork colours, minimal controls | — | ● | |
| S-40 | Car mode | Safe control while driving | Very large transport buttons, title, next up | — | ● | |

## 5. Sound tools

| ID | Screen | Purpose | Key elements | A | B | Tag |
|---|---|---|---|---|---|---|
| S-50 | Equalizer | Shape the sound | Seven bands (60 Hz to 15 kHz, ±12 dB), five presets, on/off, "Bass boost" and "Wider stereo" switches, reset, saved per output device | — | ● | |
| S-51 | Playback settings | Fine-tune playback | Crossfade length, gapless, normalise volume, speed, mono. In A these are three switches inside Settings | ○ | ● | |
| S-52 | Smart playlist | Build a playlist from rules | Rules (genre, year, plays, added), live count, limit, sort | — | ● | |
| S-53 | Tag editor | Fix track details | Title, artist, album, year, track number, artwork | — | ● | `local` |
| S-54 | Track info | See details and credits | Format, bitrate, sample rate, file path, credits | — | ● | |

## 6. Personal

| ID | Screen | Purpose | Key elements | A | B | Tag |
|---|---|---|---|---|---|---|
| S-60 | Settings | Change how the app behaves | A: one short page (theme, playback switches, library, about). B: grouped sections. Both: a Mode switch (Simple / Studio) in the top bar, which opens Settings in the other mode | ● | ● | |
| S-61 | Appearance | Choose the look | Theme, colour source (artwork or fixed), true black, sleeve corner style. In A a single theme row inside Settings | ○ | ● | |
| S-62 | Listening stats | See listening habits | Minutes, top artists and tracks, listening by day | — | ● | |
| S-63 | New / edit playlist | Create or change a playlist | A: name sheet. B: cover, name, description, collaborative switch | ● | ● | |

## 7. System surfaces and states

| ID | Screen | Purpose | Key elements | A | B | Tag |
|---|---|---|---|---|---|---|
| S-70 | Lock screen player | Control without opening the app | Sleeve, title, seek, transport | ● | ● | |
| S-71 | Home-screen widget | Glance and control from the launcher | A: one small widget. B: small, wide and large | ● | ● | |
| S-72 | Empty library | Guide a new user | What to do next, one action | ● | ● | |
| S-73 | No results | Recover from a failed search | What was searched, suggestions | ● | ● | |
| S-74 | Offline | Keep working without a connection | What still works, "Go to downloads" | ● | ● | `stream` |
| S-75 | Select mode | Act on many tracks | Checkboxes, count, bulk actions bar | — | ● | |
| S-76 | Light theme sample | Show the light theme | Home and Now Playing in light | ● | ● | |

---

## 8. Navigation maps

### First run (before a mode exists)

```
Launch ─▶ Welcome ─▶ Choose your mode ─┬─ Simple ─▶ Music access ─▶ Home   (Variant A screens)
                                        └─ Studio ─▶ Music access ─▶ Home   (Variant B screens)

Back on Music access returns to Choose your mode; back there returns to Welcome.
```

### Variant A "Acoustic"

```
Dock (always visible):  Home · Search · Library · [sleeve → Now Playing] · play/pause

Home ─────────▶ Album / Playlist / Artist ──▶ Track options ──▶ Add to playlist
  └─ gear ────▶ Settings
Search ───────▶ Results ──▶ Album / Playlist / Artist
Library ──────▶ Album / Playlist / Artist      (+ New playlist sheet)
Now Playing ──▶ swipe up: Up Next | Lyrics
            ──▶ ⋯ Track options ──▶ Sleep timer · Add to playlist
```

Three destinations. Everything is at most two taps from the dock.

### Variant B "Studio"

```
Mini-player row (always visible) + bar:  Home · Search · Library · Studio · You

Home ─────▶ Album / Playlist / Artist / Genre / History
Search ───▶ Results (filters, lyric match, voice)
Library ──▶ Album / Playlist / Artist / Folders / Downloads
          ──▶ Select mode · Smart playlist · New playlist editor
Studio ───▶ Equalizer · Playback settings · Sleep timer · Output device · Car mode · Visualizer
You ──────▶ Listening stats · Appearance · Settings · Sign in
Now Playing ─▶ tools row: Lyrics (full) ─▶ Share card · Up Next (queues) · Output · Sleep timer · Equalizer
            ─▶ ⋯ Track options ─▶ Track info · Tag editor · Add to playlist
```

Five destinations. The transport row and dock position match Variant A (principle P7).

---

## 9. Feature matrix

| Area | A "Acoustic" | B "Studio" |
|---|---|---|
| Destinations | 3: Home, Search, Library | 5: Home, Search, Library, Studio, You |
| Persistent player | Fused into the dock (sleeve + ring + play/pause) | Full mini-player row (title, previous, play/pause, next) above the bar |
| Now Playing | Sleeve, title, seek, transport, one "Up next" line | Adds waveform seek, quality and output chips, tools row, lyric preview |
| Queue | One queue: reorder, shuffle, repeat | Adds saved queues, clear, select mode |
| Lyrics | Synced, tap a line to seek | Adds translation and lyric share card |
| Sleep timer | Presets + end of track | Adds custom time and fade-out |
| Equalizer | — | Seven bands, presets, per-device |
| Crossfade, gapless, normalise | Three switches | Full controls with crossfade length and speed |
| Smart playlists | — | Rule builder |
| Folders, tag editor, track info | — | Yes |
| Downloads | Filter chip in Library | Downloads manager with storage |
| Listening stats | — | Yes |
| Appearance | System / dark / light | Adds colour source, true black, sleeve corners |
| Output picker | System picker | In-app sheet with volume |
| Car mode, visualizer | — | Yes |
| Widgets | One small | Small, wide, large |
| Account | — | Optional sign-in |
| Search | Text and lyric line | Adds filters and voice |
| Onboarding | Welcome → mode question → access | The same, plus taste picker and sign-in |

---

## 10. Trace from research to screens

| Implication | Covered by |
|---|---|
| I-1 Dark-first with a real light theme | S-60, S-61, S-76 |
| I-2 True-black option | S-61 |
| I-3 Text never on artwork colour | S-20, S-21, S-22, S-30, S-33 |
| I-4 One accent for primary action and current state | All; shown on S-31 |
| I-5 Primary controls in the lower half | S-30, S-40 |
| I-6 Floating navigation, player always visible | S-31 |
| I-7 Queue and lyrics one gesture away | S-32, S-33 |
| I-8 Calm Now Playing; extras opt-in or grouped | S-30 (A and B) |
| I-9 Large artwork, thick seek bar | S-30 |
| I-10 Pins first in Library | S-13 |
| I-11 Two audiences, two variants | §9 |
| I-12 One-tap add to playlist | S-35 |
| I-13 Forgiving search | S-11, S-12, S-73 |
| I-14 Same skeleton in both variants | S-30, S-31 |
| I-15 Purposeful motion | S-31, S-30 (prototype) |
| I-16 Bar holds destinations only | S-31 |
| I-17 Tablet layouts later | Out of scope (requirement §4) |

---

## Revision history

| Date | Section | Change | Previous value | Reason | WI |
|---|---|---|---|---|---|
| 2026-11-30 | §5 (S-50), §9 (Equalizer row) | The equalizer has seven bands: 60 Hz, 150 Hz, 400 Hz, 1 kHz, 2.4 kHz, 6 kHz, 15 kHz. Key elements now list what is on the artboard | S-50: "Ten bands, presets, bass and treble, on/off, per-device memory". §9: "Ten bands, presets, per-device" | Ten sliders on a 390 px screen are 32 px wide each; seven keep every slider at the 44 px touch target (deviation 1 in `variant-b-studio.md`). "Bass and treble" became the "Bass boost" and "Wider stereo" switches | WI-009 |
| 2026-11-30 | Totals, §1 (new S-06 row and first-run order), §8 (new first-run map), §9 (Onboarding row) | Added the mode question, the one screen shared by both modes | Totals: "45 inventory entries. Variant A covers 27 of them (2 in reduced form inside Settings); Variant B covers all 45." §1 ended at S-05. §8 had no first-run map. §9 Onboarding: "Welcome → access" / "Adds taste picker and sign-in" | The owner decided to ship both designs as modes and to ask each person which one they want (`decision.md` §6, FEAT-003) | WI-010 |
| 2026-11-30 | §6 (S-60) | Settings has a Mode switch in both modes | "A: one short page (theme, playback switches, library, about). B: grouped sections" | The question screen says the choice can be changed in Settings (FEAT-003, goal G3) | WI-011 |
| 2026-11-30 | Legend | The legend says which mode each variant ships as | "**A** = Variant A "Acoustic" (clean, simple, compact) · **B** = Variant B "Studio" (feature-rich, advanced)" | The owner's names for the two designs are "simple mode" and "studio mode" (FEAT-003, goal G4) | WI-012 |
