# ADR-008 — Design elements deferred or reduced in v1

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-11-30 |
| Related | FEAT-002, WI-026…WI-050 |
| Approved by user | Yes (2026-11-30, "ADR-001 to ADR-008 accepted") |

> **Amended by ADR-009 (2026-11-30): Offbeat is Android only.** Where this record mentions iOS, iPhone or the iOS simulator, ADR-009 takes precedence.

> **Proposed amendments (2026-12-03):** ADR-011 (S-39 Visualizer, Bass boost, Wider stereo, mono), ADR-012 (voice search) and ADR-013 (cast targets) would build those rows in FEAT-004. Until they are Accepted and their WIs Done, this record stands.

## Context

The canvas shows every screen a listener might want, for a product whose music source and account model were not yet decided. With the assumptions in FEAT-002 (local files, Android and iOS, no accounts) and the limits in ADR-006, some elements cannot be built as drawn. This record lists every one, so the owner approves the cuts instead of discovering them.

## Decision

**Deferred** (not built in FEAT-002; each is a parked request in BACKLOG):

| Screen / element | Reason | What the app does instead |
|---|---|---|
| S-04 Pick your taste | Needs a catalogue | Not shown |
| S-05 Sign in; "I already have an account" (Welcome); Account row (Studio Settings) | No accounts (Q2) | Hidden |
| S-25 Downloads; "Downloads and storage" row; download buttons on Album, Playlist, Track options | Nothing to download from local files | Hidden. Studio Settings shows "Storage" (library size and artwork cache, with "Clear cache") in that row instead |
| S-74 Offline | A local player works offline | Not shown |
| S-39 Visualizer | No released audio-analysis API in just_audio | Hidden from the Studio tab and Now Playing tools |
| Bass boost, Wider stereo (S-50), mono (S-51) | Not offered by the engine (ADR-006) | Switches hidden |
| Lyric translation (S-33), artist "About" (S-22), voice search (S-11), collaborative playlists (S-63), cast targets (S-37) | No local data source / no service | Hidden |

**Reduced:**

| Element | v1 |
|---|---|
| Equalizer on iPhone | "Not available on iPhone" state (ADR-006) |
| Equalizer bands | The device's bands in the 7-band layout (ADR-006) |
| Output device (S-37) | Current route + system picker (ADR-006) |
| Lock screen (S-70) | System media controls, system look |
| Genre (S-23) | From local genre tags: albums and top tracks in that genre; no editorial playlists |
| Studio Home mixes, new releases, mood chips | Generated from the local library (FEAT-002 A6) |
| Similar artists (S-22) | Artists sharing genres in the library |
| Tag editor (S-53) | Edits stored in the app, files not rewritten (ADR-005) |
| Waveform seek (S-30 Studio) | Computed in the background per track; the plain seek bar shows until it is ready |

## Consequences

- Every screen WI lists the elements it hides and why, and links here.
- If Q1 is answered "streaming" or "both", a new feature reopens the deferred items.
