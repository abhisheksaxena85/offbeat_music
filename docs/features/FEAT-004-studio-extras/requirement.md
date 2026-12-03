# FEAT-004 — Studio extras on Android: visualizer, audio effects, WAV tags, icon package, voice search, cast

**Status:** Ready (planned 2026-12-03; starts once ADR-011, ADR-012, ADR-013 are Accepted) · **Created:** 2026-12-03

## 1. Original request (verbatim)

> Let's not go with the bugs first.
> Prepare the work-items for these ones which were left earlier.
>
> * The visualizer
> * The audio Effects
> * WAV Tag
> * The icon Upgrade
> * Voice Search
> * Cast
> * Platform - MacOS, Windows (Only other than Android)

## 2. Interpretation

The Studio-mode elements that ADR-008 hid because the engine or data was missing are now built on Android: the visualizer (S-39), the Bass boost and Wider stereo switches (S-50), Mono (S-51), voice search (S-11) and cast targets (S-37). Two maintenance items come with them: reading tags from WAV files (a BACKLOG item since WI-022) and the outdated `cupertino_icons` template dependency. The owner asked for these before the bug-fix phase, so the bugs wait until FEAT-004 and FEAT-005 are done.

## 3. Goals

- Visualizer that follows the music in the artwork's colours, with no microphone permission.
- Bass boost and Wider stereo where the phone supports them, remembered per output; Mono through the system setting.
- Voice search in Studio with on-device recognition only.
- Cast the queue to Google Cast devices on the same Wi-Fi and take it back.
- Tagged WAV files show their tags.
- `cupertino_icons` no longer outdated.

## 4. Out of scope

- Lyric translation, artist "About", collaborative playlists (need internet services; not requested).
- Simple mode versions of these Studio-only elements (Variant A does not draw them).
- Desktop versions (FEAT-005 hides what desktops cannot do).

## 5. Assumptions

- Studio-only elements stay Studio-only, as on the canvas.
- The app stays free of internet calls; casting uses the local network only (ADR-013).
- Real-device checks (sound, Cast device, voice) are the owner's, listed in BACKLOG.

## 6. Open questions

| # | Question | Answer | Date |
|---|---|---|---|
| Q1 | Accept ADR-011, ADR-012, ADR-013? | Yes, all accepted | 2026-12-03 |

## 7. Impact analysis (vs. current ARCHITECTURE.md)

| Area / file | Change | New / Modified / Removed |
|---|---|---|
| Android Kotlin plugins | Effects, spectrum decoder, WAV chunk reader, cast file server | Modified / New |
| `lib/features/player` | Effects service, spectrum, cast hand-over | Modified |
| `lib/features/search` | Voice | Modified |
| Manifest | RECORD_AUDIO (voice, on tap), INTERNET + network state (cast) | Modified |
| ADR-006, ADR-008 | Amended | Modified |

Architecture change needed? Yes → ADR-011, ADR-012, ADR-013

## 8. Work item breakdown

| Order | WI | Title | Depends on | Status |
|---|---|---|---|---|
| 1 | WI-056 | Icon package: upgrade or remove cupertino_icons | WI-053 | Ready |
| 2 | WI-057 | WAV tags: read RIFF INFO and ID3 chunks | WI-056 | Ready |
| 3 | WI-058 | Audio effects: Bass boost, Wider stereo, Mono | WI-057 | Ready |
| 4 | WI-059 | Visualizer data: spectrum frames from the file | WI-058 | Ready |
| 5 | WI-060 | Visualizer screen (S-39) | WI-059 | Ready |
| 6 | WI-061 | Voice search (Studio) | WI-060 | Paused (owner, 2026-12-03) |
| 7 | WI-062 | Cast engine: Google Cast session and local file server | WI-060 | Ready |
| 8 | WI-063 | Cast UI: devices in Output, casting state | WI-062 | Ready |

## 9. Feature-level definition of done

- [ ] All WIs Done
- [ ] ARCHITECTURE.md reflects the feature
- [ ] CHANGELOG entries present
- [ ] Owner device checks listed in BACKLOG
