# FEAT-005 — Offbeat on macOS (Windows withdrawn by the owner, 2026-12-03)

**Status:** Paused by the owner on 2026-12-04 ("Skip the macos implementation for now"); ADR-014 stays accepted for when it resumes · **Created:** 2026-12-03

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

> Amended the same day (verbatim): "Withdraw the windows build, only go with macos app."

## 2. Interpretation

Offbeat also runs as a Mac app, with the same two modes and screens. A Mac has no phone music index, so the library comes from music folders the person chooses. Features that rely on Android-only code (equalizer and effects, widgets, cast, car mode, waveform seek, visualizer, output switcher) are hidden on macOS rather than half-built. No desktop artboards exist, so the phone layouts are used in a resizable window with mouse and keyboard support. Windows was in the first request and was withdrawn the same day; WI-069 (Windows release) is Cancelled.

## 3. Goals

- The app installs and runs on macOS 12+ (Apple Silicon and Intel).
- Library from chosen folders with tags, artwork, lyrics and ReplayGain; changes picked up; access kept across launches.
- Playback parity: gapless, crossfade, speed, ReplayGain, sleep timer, session restore, media keys, Now Playing and Control Center.
- Comfortable on a Mac: window, mouse, keyboard, focus, VoiceOver.
- A release build with signing and notarization steps documented.

## 4. Out of scope

- Windows (withdrawn by the owner, 2026-12-03), iOS, Linux, web.
- A desktop-specific design (a later feature if wanted).
- Mac App Store submission.

## 5. Assumptions

- The owner builds and checks the Mac app on their own Mac.
- macOS hides Android-only features through one capability provider (ADR-014).
- FEAT-004 is done first, so macOS hides its Android-only parts too.

## 6. Open questions

| # | Question | Answer | Date |
|---|---|---|---|
| Q1 | Accept ADR-014? | Yes, accepted (macOS only) | 2026-12-03 |
| Q2 | Windows too? | No: withdrawn by the owner ("Withdraw the windows build, only go with macos app.") | 2026-12-03 |

## 7. Impact analysis (vs. current ARCHITECTURE.md)

| Area / file | Change | New / Modified / Removed |
|---|---|---|
| `macos/` | Enabled and configured | Modified |
| `lib/core/platform` | Capability provider | New |
| `lib/features/library` | `FolderMusicSource` | New |
| `lib/features/player` | macOS backend checks, system controls | Modified |
| ADR-001, ADR-005, ADR-006, ADR-009 | Amended | Modified |

Architecture change needed? Yes → ADR-014

## 8. Work item breakdown

| Order | WI | Title | Depends on | Status |
|---|---|---|---|---|
| 1 | WI-064 | macOS foundation: platform capabilities and first run | WI-063 | Ready |
| 2 | WI-065 | macOS library: music folders, tags, artwork, changes | WI-064 | Ready |
| 3 | WI-066 | macOS playback and system media controls | WI-065 | Ready |
| 4 | WI-067 | macOS window, layout, mouse and keyboard | WI-066 | Ready |
| 5 | WI-068 | macOS release build, signing notes and integration tests | WI-067 | Ready |

## 9. Feature-level definition of done

- [ ] All WIs Done
- [ ] ARCHITECTURE.md reflects the feature
- [ ] CHANGELOG entries present
- [ ] Owner device checks listed in BACKLOG
