# Variant B — "Studio"

**WI-006 · FEAT-001 · 2026-11-30** · Feature-rich, advanced.

Canvas: <https://claude.ai/artifact/UrkoyVsCinFLgGomhLyTeC> (right-hand block of every row) · Previews: [`design/previews/`](design/previews/) (`studio-*.png`)

## The idea

The same room and the same record on the turntable, with the whole hi-fi rack plugged in. Everything in Acoustic is here in the same place; Studio adds the tools a keen listener reaches for: equalizer, queue management, lyric tools, folders and tags, downloads, stats.

## Navigation model

- **Five destinations:** Home, Search, Library, **Studio** (sound tools), **You** (stats, appearance, settings).
- **Full mini-player** above the bar: sleeve, title, artist, previous, play/pause, next, and a progress line.
- **Now Playing** keeps Acoustic's skeleton (the transport row sits at exactly the same height) and adds a waveform seek bar, quality and output chips, a line of the current lyric, and a tools row: Up next, Output, Timer, Equalizer, Visualizer.
- **Queue and lyrics** use the same swipe-up sheet as Acoustic, with "Save queue", "Clear", "Share lines" and "Translate" added.

## Screens (46 artboards)

Shared with Acoustic, in a denser form (25 artboards): S-01, S-02, S-03, S-10, S-11, S-12, S-13, S-20, S-21, S-22, S-30, S-31, S-32, S-33, S-34, S-35, S-36, S-60, S-70, S-71, S-72, S-73, S-74, S-76 (two artboards).

Studio only (21 artboards):

| ID | Screen | Artboard | Interactive |
|---|---|---|---|
| S-04 | Pick your taste | `B-S04-PickTaste` | Links |
| S-05 | Sign in | `B-S05-SignIn` | Links |
| S-14 | Studio | `B-S14-Studio` | Links to every tool |
| S-15 | You | `B-S15-You` | Links |
| S-23 | Genre and mood | `B-S23-Genre` | Links |
| S-24 | Folders | `B-S24-Folders` | Links |
| S-25 | Downloads | `B-S25-Downloads` | Links |
| S-26 | History | `B-S26-History` | Links |
| S-37 | Output device | `B-S37-OutputDevice` | Link |
| S-38 | Lyric share card | `B-S38-LyricShare` | Four card styles to switch between |
| S-39 | Visualizer | `B-S39-Visualizer` | Animated bars |
| S-40 | Car mode | `B-S40-CarMode` | Links |
| S-50 | Equalizer | `B-S50-Equalizer` | Presets move the sliders; on/off switch; reset |
| S-51 | Playback settings | `B-S51-PlaybackSettings` | Links |
| S-52 | Smart playlist | `B-S52-SmartPlaylist` | Links |
| S-53 | Tag editor | `B-S53-TagEditor` | Editable fields |
| S-54 | Track info | `B-S54-TrackInfo` | Links |
| S-61 | Appearance | `B-S61-Appearance` | — |
| S-62 | Listening stats | `B-S62-ListeningStats` | Tap a day to see its total |
| S-63 | New playlist (full editor) | `B-S63-NewPlaylist` | Editable fields |
| S-75 | Select mode | `B-S75-SelectMode` | Link |

## What Studio adds, screen by screen

| Shared screen | Added in Studio |
|---|---|
| Home | Mood chips, "Daily mixes" and "New for you" shelves, a weekly listening line, History shortcut |
| Search | Voice button; results get filter chips |
| Library | Sort, grid toggle, select mode, Folders and Downloads chips, "downloaded" marks |
| Album | Quality badge, download, credits link, track menus on every row |
| Playlist | Collaborators, sort, find-in-playlist, select mode, download |
| Artist | Follow, About, "Fans also like" |
| Track options | Download, Track info, Edit tags |
| Sleep timer | Custom time, fade-out |
| Settings | Grouped sections that open detail screens |
| Widgets | Small, wide and large |

## Design decisions

| Decision | Why | Principle |
|---|---|---|
| Transport row at the same height as Acoustic | Muscle memory survives a switch between variants | P7 |
| Tools grouped in one row at the bottom of Now Playing | Depth without crowding the transport | P6 |
| A "Studio" tab for sound tools | Listeners who tune sound do it often; one tap instead of three | P3 |
| "You" holds stats, appearance and settings | Keeps Home for music | P11 |
| Rows 52 px instead of 60 px | About one more row per screen | Density |
| Tracklists stay on the neutral surface | Readability, even on album pages with a glow | P2 |

## Deviations recorded during this work item

| # | Deviation | Reason | Follow-up |
|---|---|---|---|
| 1 | The equalizer has **7 bands**, not the 10 named in `screen-inventory.md` | Ten sliders on a 390 px screen are 32 px wide each. Seven keep every slider at the 44 px touch target the design rules require | WI-009 (Proposed): update the inventory wording |
| 2 | Charts use a **data tone** of the accent (same hue, mid lightness, stronger chroma; for example `#C98D4B` for the peach accent) | The chart rules ask for marks inside a lightness band and above a chroma floor; the pale UI accent failed both. All 12 derived tones pass | WI-009 (Proposed): add the rule to `design-direction.md` |
| 3 | The storage figure on Downloads is a single meter, not a three-part bar | A two-colour split failed the palette check; one measure needs no legend | — |
| 4 | Title of the two light Home artboards corrected to "S-76" (includes Variant A's) | Mislabelled as S-10 | — |

## Trade-offs to weigh

- More chrome: the mini-player plus five-tab bar takes about 120 px against Acoustic's 64 px.
- More to build and test: 21 extra screens, an audio effects chain (equalizer, crossfade, speed), tag writing, a download manager, stats storage.
- Several screens only make sense for one music source: Folders and Tag editor need local files; Downloads, Genre, Pick your taste and Sign in need an online catalogue.
- More settings means more states to keep consistent.

## Verification (2026-11-30)

| Check | Result |
|---|---|
| Inventory coverage | All 45 entries covered (S-76 as two artboards): 46 artboards |
| Runtime errors in offline preview | 0 across 46 artboards |
| Touch targets under 44 × 44 px | 0 (46 found and fixed; the equalizer was redesigned from 10 to 7 bands) |
| Content overflowing the artboard | 0 |
| Text below WCAG AA against a solid background | 0 (3 found and fixed in Select mode) |
| Truncated single-line text | 0 (8 found and fixed) |
| Links between artboards (whole canvas) | 794, none dead |
| Colours outside the token, sleeve and data-tone palette | 0 |
| Chart palette | 12 of 12 data tones pass the palette validator on the dark surface |
| Interaction test (offline) | Player (skip, pause, queue sheet), equalizer presets, stats day selection and share-card styles behave as designed |
| Live canvas | Published (version `1795980417-f880`). **Not checked in a browser**: see `design-artifact.md` |
