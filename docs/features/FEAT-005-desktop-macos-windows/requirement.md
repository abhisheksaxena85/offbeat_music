# FEAT-005 — Offbeat on macOS and Windows

**Status:** Ready (planned 2026-12-03; starts once ADR-014 is Accepted) · **Created:** 2026-12-03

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

Offbeat also runs on macOS and Windows, with the same two modes and screens. A desktop has no phone music index, so the library comes from music folders the person chooses. Features that rely on Android-only code (equalizer and effects, widgets, cast, car mode, waveform seek, visualizer, output switcher) are hidden on desktop rather than half-built. No desktop artboards exist, so the phone layouts are used in a resizable window with mouse and keyboard support.

## 3. Goals

- The app installs and runs on macOS 12+ and Windows 10 1809+ (x64).
- Library from chosen folders with tags, artwork, lyrics and ReplayGain; changes picked up; access kept across launches.
- Playback parity: gapless, crossfade, speed, ReplayGain, sleep timer, session restore, system media keys and Now Playing / media flyout.
- Comfortable on a desktop: window, mouse, keyboard, focus, screen readers.
- Release builds with signing steps documented.

## 4. Out of scope

- iOS, Linux, web.
- A desktop-specific design (a later feature if wanted).
- Mac App Store and Microsoft Store submission.

## 5. Assumptions

- The owner builds macOS on their Mac; Windows is built and tested on GitHub Actions, and checked by hand on a Windows PC.
- Desktop hides Android-only features through one capability provider (ADR-014).
- FEAT-004 is done first, so desktop hides its Android-only parts too.

## 6. Open questions

| # | Question | Answer | Date |
|---|---|---|---|
| Q1 | Accept ADR-014? | Open | — |
| Q2 | Is a Windows PC available for the hand checks (audio, media keys, folders)? | Open; without one, they stay on the owner's list | — |

## 7. Impact analysis (vs. current ARCHITECTURE.md)

| Area / file | Change | New / Modified / Removed |
|---|---|---|
| `macos/`, `windows/` | Enabled and configured | Modified |
| `lib/core/platform` | Capability provider | New |
| `lib/features/library` | `FolderMusicSource` | New |
| `lib/features/player` | Desktop backends, SMTC adapter | Modified |
| `.github/workflows/windows.yml` | Windows CI | New |
| ADR-001, ADR-005, ADR-006, ADR-009 | Amended | Modified |

Architecture change needed? Yes → ADR-014

## 8. Work item breakdown

| Order | WI | Title | Depends on | Status |
|---|---|---|---|---|
| 1 | WI-064 | Desktop foundation: platform capabilities and first run on macOS and Windows | WI-063 | Ready |
| 2 | WI-065 | Desktop library: music folders, tags, artwork, changes | WI-064 | Ready |
| 3 | WI-066 | Desktop playback and system media controls | WI-065 | Ready |
| 4 | WI-067 | Desktop window, layout, mouse, keyboard and voice | WI-066 | Ready |
| 5 | WI-068 | macOS release build, signing notes and integration tests | WI-067 | Ready |
| 6 | WI-069 | Windows release package, signing notes and integration tests | WI-068 | Ready |

## 9. Feature-level definition of done

- [ ] All WIs Done
- [ ] ARCHITECTURE.md reflects the feature
- [ ] CHANGELOG entries present
- [ ] Owner device checks listed in BACKLOG
